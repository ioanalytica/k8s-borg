# shellcheck shell=bash
#
# borgui-schedule.sh — set or remove one of the schedules Borg UI keeps with a
# repository. Sourced (never executed) by set-check-schedule and
# set-restore-check-schedule, after borgui-common.sh.
#
# Ownership: a schedule set by hand in Borg UI must survive the starts of a
# release that configures none. So the schedule set here is recorded as
# "<repo id> <state>" on the agent's persistent volume, also when it was
# already set (by an older version). With nothing configured the schedule is
# removed only while Borg UI still has exactly that state for that repository;
# one changed in Borg UI since is left alone and no longer counts as its own.
# run-agent.sh drops the records when the agent enrols anew: they hold for one
# server only.

# borgui_apply_schedule LABEL ENDPOINT KEY_SUFFIX STATE RECORD
#   LABEL       what the messages call it, e.g. "check schedule"
#   ENDPOINT    its path below /api/repositories/<id>/
#   KEY_SUFFIX  suffix of its ConfigMap keys, for the messages
#   STATE       the configured schedule in one line, starting with the cron;
#               empty = none configured, "off" = remove it, whoever set it
#   RECORD      file that holds the record
# The caller defines:
#   schedule_current   reads the endpoint's answer on stdin and prints
#                      "<1 if it runs as configured, else 0>\t<state>", with an
#                      empty state when the repository has no such schedule
#   schedule_payload   prints the PUT body that sets the configured schedule
borgui_apply_schedule() {
  local label="$1" endpoint="$2" suffix="$3" state="$4" record="$5"
  local title owned_id="" owned_state="" jwt repo_row repo_id current cur_state payload
  title="$(printf '%s' "${label:0:1}" | tr '[:lower:]' '[:upper:]')${label:1}"

  if [ -f "$record" ]; then
    read -r owned_id owned_state <"$record" || true
  fi
  if [ -z "$state" ] && [ -z "$owned_id" ]; then
    echo "No ${label} configured for '${REPO_NAME}' (no ${REPO_NAME}${suffix} / default${suffix}) — skipping."
    return 0
  fi
  if [ -z "$state" ]; then
    echo "No ${label} configured for '${REPO_NAME}' any more — removing '${owned_state}', set from the values, unless it was changed in Borg UI."
  else
    echo "${title} for '${REPO_NAME}': '${state}'"
  fi

  # --- admin bearer token (PAT-first; reuses BORG_UI_JWT if a parent set it) --
  jwt=$(borgui_bearer) || borgui_die "could not authenticate to Borg UI"

  # --- repo_id (match by name OR path) ----------------------------------------
  repo_row=$(borgui_repo_row "$jwt") || borgui_die "could not list repositories"
  repo_id="${repo_row%%$'\t'*}"
  [ -n "$repo_id" ] \
    || borgui_die "repository '${REPO_NAME}' (${BORG_REPO}) not found — register it first."

  # --- the current schedule; empty when it cannot be read ---------------------
  current=$(borgui_api "$jwt" GET "/api/repositories/${repo_id}/${endpoint}" | schedule_current) \
    || current=""
  cur_state="${current#*$'\t'}"

  # --- none configured, or "off": remove --------------------------------------
  if [ -z "$state" ] || [ "$state" = "off" ]; then
    # Without the current schedule its owner is unknown: keep the record and
    # try again at the next start.
    [ -n "$current" ] || borgui_die "could not read the current ${label}"
    if [ -z "$cur_state" ]; then
      echo "No ${label} set for '${REPO_NAME}' — nothing to remove."
    elif [ "$state" != "off" ] && { [ "$owned_id" != "$repo_id" ] || [ "$owned_state" != "$cur_state" ]; }; then
      echo "${title} '${cur_state}' of '${REPO_NAME}' was not set from the values, or was changed in Borg UI since — leaving it."
    else
      # An empty cron is Borg UI's "remove schedule": it also turns it off.
      borgui_api "$jwt" PUT "/api/repositories/${repo_id}/${endpoint}" \
        -H "Content-Type: application/json" -d '{"cron_expression": ""}' >/dev/null \
        || borgui_die "failed to remove ${label}"
      echo "${title} '${cur_state}' removed for '${REPO_NAME}' (repo id ${repo_id})."
    fi
    rm -f "$record"
    return 0
  fi

  # --- idempotent: only a schedule that differs is set ------------------------
  [ -n "$current" ] || echo "WARN: could not read the current ${label} — will try to set it." >&2
  if [ "$current" = $'1\t'"$state" ]; then
    echo "${title} already set to '${state}' and enabled — nothing to do."
  else
    payload=$(schedule_payload) || borgui_die "could not build the ${label}"
    borgui_api "$jwt" PUT "/api/repositories/${repo_id}/${endpoint}" \
      -H "Content-Type: application/json" -d "$payload" >/dev/null \
      || borgui_die "failed to set ${label}"
    echo "${title} set for '${REPO_NAME}' (repo id ${repo_id}): '${state}'."
  fi
  # Best effort: the schedule itself is set.
  printf '%s %s\n' "$repo_id" "$state" >"$record" 2>/dev/null \
    || echo "WARN: could not write ${record} — removing '${state}' from the values will leave it in Borg UI." >&2
}
