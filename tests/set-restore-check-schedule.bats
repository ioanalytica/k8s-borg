#!/usr/bin/env bats
#
# set-restore-check-schedule: the restore-check schedule and paths it sets in
# Borg UI, and the schedule it removes. The rules it shares with
# set-check-schedule (borgui-schedule.sh: the record, "off", an unreadable
# schedule) are tested in set-check-schedule.bats; here is what a restore check
# adds: a changed path list, time zone or "Full Archive" counts as a change
# too, and a schedule whose paths were changed in Borg UI is not its own.
#
# curl is a stub: the repository is id 4, the answer to a GET of its schedule
# is $TMP/schedule. Each PUT payload is a line in $TMP/puts, each request one
# in $TMP/requests.

setup() {
  load helpers/common
  common_setup
  unset BORG_UI_JWT BORG_UI_ADMIN_USER BORG_UI_ADMIN_PASS BORG_CHECK_TIMEZONE
  export BORG_UI_SERVER=http://ui BORG_UI_ADMIN_PAT=borgui_x BORG_UI_AGENT_NAME=console TZ=UTC \
         BORG_REPO="ssh://borg@host/./repos/console" \
         BORG_RESTORE_CHECK_SCHEDULE_DIR="$TMP/schedules" BORG_RESTORE_CHECK_SCHEDULE_OWNED="$TMP/owned"
  mkdir -p "$TMP/schedules" "$TMP/bin"
  cat >"$TMP/bin/curl" <<EOF2
#!/usr/bin/env bash
method=GET url= data=
while [ \$# -gt 0 ]; do
  case "\$1" in
    -X) method="\$2"; shift ;;
    -d) data="\$2"; shift ;;
    -H|-o|-w) shift ;;
    http*) url="\$1" ;;
  esac
  shift
done
echo "\$method \$url" >>"$TMP/requests"
case "\$method \$url" in
  "GET http://ui/api/auth/me")       printf 200 ;;
  "GET http://ui/api/repositories/") printf '{"repositories": [{"id": 4, "name": "console", "path": "%s", "agent_machine_id": 7}]}' "\$BORG_REPO" ;;
  "GET http://ui/api/repositories/4/restore-check-schedule") cat "$TMP/schedule" ;;
  "PUT http://ui/api/repositories/4/restore-check-schedule") printf '%s\n' "\$data" >>"$TMP/puts"; printf '{"success": true}' ;;
  *) echo "unexpected \$method \$url" >&2; exit 22 ;;
esac
EOF2
  chmod +x "$TMP/bin/curl"
  PATH="$TMP/bin:$BIN:$PATH"
  in_borg_ui null '[]'
}

teardown() { common_teardown; }

# in_borg_ui CRON PATHS [ENABLED [TIMEZONE [FULL_ARCHIVE]]] — the repository's
# current restore check; CRON and PATHS as JSON.
in_borg_ui() {
  printf '{"restore_check_cron_expression": %s, "restore_check_paths": %s, "enabled": %s, "timezone": "%s", "restore_check_full_archive": %s}' \
    "$1" "$2" "${3:-true}" "${4:-UTC}" "${5:-false}" >"$TMP/schedule"
}

# configured KEY JSON — a key of the restore-check-schedules ConfigMap.
configured() { printf '%s' "$2" >"$TMP/schedules/$1_restore_check_schedule"; }

puts() { cat "$TMP/puts" 2>/dev/null || true; }

HOSTNAME_CHECK='{"paths":["node/etc/hostname"],"schedule":"5 3 * * *"}'
HOSTNAME_PUT='{"cron_expression": "5 3 * * *", "schedule_enabled": true, "paths": ["node/etc/hostname"], "full_archive": false, "timezone": "UTC"}'
HOSTNAME_STATE='5 3 * * * ["node/etc/hostname"]'

# --- setting -------------------------------------------------------------------

@test "a configured restore check is set and recorded as its own" {
  configured default "$HOSTNAME_CHECK"
  run "$BIN/set-restore-check-schedule"
  [ "$status" -eq 0 ] || fail "$output"
  [ "$(puts)" = "$HOSTNAME_PUT" ] || fail "$(puts)"
  [ "$(cat "$TMP/owned")" = "4 $HOSTNAME_STATE" ] || fail "$(cat "$TMP/owned")"
}

@test "without paths the list is emptied, which is the canary" {
  configured default '{"paths":[],"schedule":"5 3 * * *"}'
  in_borg_ui '"5 3 * * *"' '["node/etc/hostname"]'
  run "$BIN/set-restore-check-schedule"
  [ "$status" -eq 0 ] || fail "$output"
  [[ "$(puts)" == *'"paths": [], "full_archive": false'* ]] || fail "$(puts)"
}

@test "the pod's own entry replaces the default as a whole" {
  configured default "$HOSTNAME_CHECK"
  configured console '{"paths":["mnt/a b","mnt/ü"],"schedule":"20 5 * * 0"}'
  run "$BIN/set-restore-check-schedule"
  [ "$status" -eq 0 ] || fail "$output"
  [ "$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d["cron_expression"], d["paths"] == ["mnt/a b", "mnt/ü"])' "$TMP/puts")" \
    = "20 5 * * 0 True" ] || fail "$(puts)"
}

@test "one already set needs no PUT, and is recorded" {
  configured default "$HOSTNAME_CHECK"
  in_borg_ui '"5 3 * * *"' '["node/etc/hostname"]'
  run "$BIN/set-restore-check-schedule"
  [ "$status" -eq 0 ] || fail "$output"
  [ -z "$(puts)" ] || fail "$(puts)"
  [ "$(cat "$TMP/owned")" = "4 $HOSTNAME_STATE" ] || fail "$(cat "$TMP/owned")"
}

@test "a list with paths that are not ASCII settles: the second start needs no PUT" {
  configured default '{"paths":["mnt/ü"],"schedule":"5 3 * * *"}'
  in_borg_ui '"5 3 * * *"' '["mnt/ü"]'
  run "$BIN/set-restore-check-schedule"
  [ "$status" -eq 0 ] || fail "$output"
  [ -z "$(puts)" ] || fail "$(puts)"
}

@test "a changed cron, path list, time zone, pause or Full Archive is set again" {
  configured default "$HOSTNAME_CHECK"
  while IFS='|' read -r what cron paths enabled tz full; do
    rm -f "$TMP/puts"
    in_borg_ui "$cron" "$paths" "$enabled" "$tz" "$full"
    run "$BIN/set-restore-check-schedule"
    [ "$status" -eq 0 ] || fail "$what: $output"
    [ "$(puts)" = "$HOSTNAME_PUT" ] || fail "$what: $(puts)"
  done <<'CASES'
cron|"6 3 * * *"|["node/etc/hostname"]|true|UTC|false
paths|"5 3 * * *"|["node/etc/hostname", "node/etc/systemd"]|true|UTC|false
timezone|"5 3 * * *"|["node/etc/hostname"]|true|Europe/Paris|false
paused|"5 3 * * *"|["node/etc/hostname"]|false|UTC|false
full archive|"5 3 * * *"|["node/etc/hostname"]|true|UTC|true
CASES
}

@test "a config that is no JSON is refused, Borg UI not asked" {
  configured default '5 3 * * *'
  run "$BIN/set-restore-check-schedule"
  [ "$status" -ne 0 ] || fail "$output"
  [[ "$output" == *"cannot read the restore-check schedule configured for 'console'"* ]] || fail "$output"
  [ ! -e "$TMP/requests" ] || fail "requests: $(cat "$TMP/requests")"
}

# --- removing ------------------------------------------------------------------

@test "removed from the values: its own schedule is removed" {
  in_borg_ui '"5 3 * * *"' '["node/etc/hostname"]'
  echo "4 $HOSTNAME_STATE" >"$TMP/owned"
  run "$BIN/set-restore-check-schedule"
  [ "$status" -eq 0 ] || fail "$output"
  [ "$(puts)" = '{"cron_expression": ""}' ] || fail "$(puts)"
  [ ! -e "$TMP/owned" ] || fail "the record is still there"
}

@test "removed from the values: one given other paths or Full Archive in Borg UI is left alone" {
  for ui in '["node/etc/fstab"] true UTC false' '["node/etc/hostname"] true UTC true'; do
    # shellcheck disable=SC2086
    in_borg_ui '"5 3 * * *"' $ui
    echo "4 $HOSTNAME_STATE" >"$TMP/owned"
    run "$BIN/set-restore-check-schedule"
    [ "$status" -eq 0 ] || fail "$output"
    [ -z "$(puts)" ] || fail "$(puts)"
    [ ! -e "$TMP/owned" ] || fail "the record is still there"
  done
}

@test "with none configured and no record a schedule set by hand is left alone, Borg UI not asked" {
  in_borg_ui '"5 3 * * *"' '["node/etc/hostname"]'
  run "$BIN/set-restore-check-schedule"
  [ "$status" -eq 0 ] || fail "$output"
  [ ! -e "$TMP/requests" ] || fail "requests: $(cat "$TMP/requests")"
}

@test "off removes a schedule set by hand and keeps the pod off the default" {
  configured default "$HOSTNAME_CHECK"
  configured console '{"paths":[],"schedule":"off"}'
  in_borg_ui '"0 5 * * *"' '["node/etc/fstab"]'
  run "$BIN/set-restore-check-schedule"
  [ "$status" -eq 0 ] || fail "$output"
  [ "$(puts)" = '{"cron_expression": ""}' ] || fail "$(puts)"
  [ ! -e "$TMP/owned" ] || fail "a record was written"
}
