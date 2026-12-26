# shellcheck shell=bash
#
# borgui-common.sh — shared helpers for the Borg UI agent-side commands.
# Sourced (never executed) by run-agent.sh and the /usr/local/bin provisioning
# commands (register-repo, set-check-schedule, set-restore-check-schedule,
# register-backup-plan). Keeps the
# critical, security-relevant code — admin authentication and the repository
# lookup — in ONE place instead of copy-pasted per script.
#
# Contract: the sourcing script has already set `set -euo pipefail` and provides
# BORG_UI_SERVER (validated via borgui_require_server). Functions echo results on
# stdout and diagnostics on stderr.

# die MSG… — print a FATAL line and exit 1
borgui_die() { echo "FATAL: $*" >&2; exit 1; }

# require BORG_UI_SERVER to be set
borgui_require_server() {
  [ -n "${BORG_UI_SERVER:-}" ] \
    || borgui_die "set BORG_UI_SERVER, e.g. http://k8s-borg-ui.borg.svc.cluster.local:8081"
}

# --- authentication: resolve an admin bearer token, PAT-FIRST -----------------
# borgui_bearer echoes a usable admin bearer token on stdout. Order:
#   1. $BORG_UI_JWT if already set  (a token shared by a parent, e.g. run-agent.sh)
#   2. $BORG_UI_ADMIN_PAT if it authenticates (GET /api/auth/me == 200)
#   3. user/password login (BORG_UI_ADMIN_USER/PASS) as a FALLBACK
# Retried up to BORG_UI_LOGIN_RETRIES (5) × BORG_UI_LOGIN_RETRY_SLEEP (30s) while
# the server (and its bootstrap Job) settle. Returns non-zero if nothing worked.
# The resolved token may be a PAT or a JWT — both are `Authorization: Bearer`.
borgui_pat_ok() {  # 0 if the PAT authenticates as a user
  [ -n "${BORG_UI_ADMIN_PAT:-}" ] || return 1
  local code
  code=$(curl -sS -o /dev/null -w '%{http_code}' \
           -H "Authorization: Bearer ${BORG_UI_ADMIN_PAT}" \
           "${BORG_UI_SERVER}/api/auth/me" 2>/dev/null) || return 1
  [ "$code" = "200" ]
}

borgui_login_as() {  # $1=password → echoes an access_token for BORG_UI_ADMIN_USER
  curl -fsS -X POST "${BORG_UI_SERVER}/api/auth/login" \
    --data-urlencode "username=${BORG_UI_ADMIN_USER}" \
    --data-urlencode "password=$1" 2>/dev/null \
    | python3 -c 'import sys,json; print(json.load(sys.stdin)["access_token"])' 2>/dev/null
}

# The password as it is, then without its surrounding whitespace (Python's
# strip): Borg UI 2.3.0 on creates the first admin from INITIAL_ADMIN_PASSWORD
# stripped, and a value read with --set-file or --from-file keeps its final
# newline. reconcile-borgui logs in the same way.
borgui_jwt_login() {  # echoes an access_token (admin user/password fallback)
  [ -n "${BORG_UI_ADMIN_USER:-}" ] && [ -n "${BORG_UI_ADMIN_PASS:-}" ] || return 1
  borgui_login_as "$BORG_UI_ADMIN_PASS" && return 0
  local stripped
  stripped=$(BORG_UI_ADMIN_PASS="$BORG_UI_ADMIN_PASS" python3 -c '
import os, sys
sys.stdout.buffer.write(os.fsencode(os.environ["BORG_UI_ADMIN_PASS"].strip()))') || return 1
  [ -n "$stripped" ] && [ "$stripped" != "$BORG_UI_ADMIN_PASS" ] || return 1
  borgui_login_as "$stripped"
}

borgui_bearer() {
  if [ -n "${BORG_UI_JWT:-}" ]; then printf '%s' "${BORG_UI_JWT}"; return 0; fi
  local tries=0 jwt
  while :; do
    if borgui_pat_ok; then
      echo "Authenticated with admin PAT." >&2
      printf '%s' "${BORG_UI_ADMIN_PAT}"; return 0
    fi
    if jwt=$(borgui_jwt_login) && [ -n "$jwt" ]; then
      echo "Authenticated with admin login (no working PAT)." >&2
      printf '%s' "$jwt"; return 0
    fi
    tries=$((tries + 1))
    if [ "$tries" -ge "${BORG_UI_LOGIN_RETRIES:-5}" ]; then
      echo "auth: no working PAT and admin login failed (set BORG_UI_ADMIN_PAT, or BORG_UI_ADMIN_USER/PASS)" >&2
      return 1
    fi
    echo "  Borg UI auth not ready yet — retrying (${tries}/${BORG_UI_LOGIN_RETRIES:-5}) …" >&2
    sleep "${BORG_UI_LOGIN_RETRY_SLEEP:-30}"
  done
}

# --- HTTP helper: curl against the server with the Bearer header --------------
# borgui_api TOKEN METHOD PATH [extra curl args…]
borgui_api() {
  local token="$1" method="$2" path="$3"; shift 3
  curl -fsS -X "$method" "${BORG_UI_SERVER}${path}" \
    -H "Authorization: Bearer ${token}" "$@"
}

# --- repository lookup (match by name OR path) -------------------------------
# borgui_repo_row TOKEN → echoes "<repo_id>\t<agent_machine_id>" (empty line if
# not found; agent_machine_id empty for non-agent repos). Uses REPO_NAME + BORG_REPO.
# BORGUI_REPO_MATCH=path matches by path only, for callers that act on the
# repository they just wrote to rather than on this node's record.
borgui_repo_row() {
  local token="$1"
  borgui_api "$token" GET /api/repositories/ \
    | REPO_NAME="${REPO_NAME}" BORG_REPO="${BORG_REPO}" \
      BORGUI_REPO_MATCH="${BORGUI_REPO_MATCH:-}" python3 -c '
import sys, json, os
data = json.load(sys.stdin)
repos = data.get("repositories", data if isinstance(data, list) else [])
name, path = os.environ["REPO_NAME"], os.environ["BORG_REPO"]
by_name = os.environ.get("BORGUI_REPO_MATCH") != "path"
m = [r for r in repos if (by_name and r.get("name") == name) or r.get("path") == path]
if m:
    aid = m[0].get("agent_machine_id")
    print(str(m[0]["id"]) + "\t" + (str(aid) if aid not in (None, "") else ""))'
}

# --- agent lookup: newest queueable agent id for a name ----------------------
# borgui_agent_id TOKEN NAME → echoes the id of the newest queueable AgentMachine
# named NAME (empty if none). Duplicate records with the same name can linger from
# earlier rollouts, so pick the newest that is NOT revoked/disabled/deleted. Warns
# on the edge cases (all non-queueable / multiple queueable).
borgui_agent_id() {
  local token="$1" name="$2"
  borgui_api "$token" GET /api/managed-machines/agents \
    | AGENT_NAME="$name" python3 -c '
import sys, json, os
agents = json.load(sys.stdin)
name = os.environ["AGENT_NAME"]
BAD = {"disabled", "revoked", "deleted"}
named = [a for a in agents if a.get("name") == name]
ok = [a for a in named if a.get("status") not in BAD]
if named and not ok:
    sys.stderr.write("all agents named %r are non-queueable (revoked/disabled)\n" % name)
elif len(ok) > 1:
    sys.stderr.write("multiple queueable agents named %r; using newest\n" % name)
print(max(ok, key=lambda a: a["id"])["id"] if ok else "")'
}

# --- cron resolution from a projected-ConfigMap directory --------------------
# borgui_resolve_cron OVERRIDE DIR SUFFIX → echoes the trimmed cron (may be empty).
# First match wins: OVERRIDE, then <REPO_NAME><SUFFIX>, then default<SUFFIX>.
borgui_resolve_cron() {
  local cron="$1" dir="$2" suffix="$3"
  [ -z "$cron" ] && [ -f "${dir}/${REPO_NAME}${suffix}" ] && cron=$(cat "${dir}/${REPO_NAME}${suffix}")
  [ -z "$cron" ] && [ -f "${dir}/default${suffix}" ] && cron=$(cat "${dir}/default${suffix}")
  printf '%s' "$cron" | tr -d '\r' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'
}
