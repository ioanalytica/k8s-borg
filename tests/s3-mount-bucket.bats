#!/usr/bin/env bats
#
# `s3-mount-bucket`: the s3fs options (region or not), and that a bucket which
# does not answer fails, with neither a mount that blocks its first reader nor
# an empty directory left behind (s3-mount-buckets decides whether that stops
# the start). s3fs, ls, mountpoint, umount and pkill are stubs here; the behaviour of
# the real s3fs against a server that checks the region is described in the
# script's header.

bats_require_minimum_version 1.5.0

setup() {
  load helpers/common
  common_setup
  mkdir -p "$TMP/stubs"
  PATH="$TMP/stubs:$BIN:$PATH"
  export S3_ENDPOINT=http://s3.example:3900 S3_MOUNTPOINT="$TMP/s3" \
         S3FS_PASSWD_FILE="$TMP/passwd" S3_PROBE_TIMEOUT=1
  unset S3_REGION
  make_stubs ok
}

teardown() {
  # A hanging listing that the script failed to end would keep bats waiting.
  [ -f "$TMP/ls.pid" ] && kill -KILL "$(cat "$TMP/ls.pid")" 2>/dev/null
  common_teardown
}

# make_stubs LISTING — s3fs records its argv; ls answers "ok", fails with
# "fail", or blocks with "hang"; mountpoint answers FAKE_MOUNTED (default 0);
# umount and pkill record their arguments.
make_stubs() {
  cat >"$TMP/stubs/s3fs" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$@" > "$TMP/s3fs.argv"
exit \${FAKE_S3FS_RC:-0}
EOF
  case "$1" in
    ok)   body='exit 0' ;;
    fail) body='echo "ls: $2: Input/output error" >&2; exit 1' ;;
    hang) body="echo \$\$ > '$TMP/ls.pid'; exec sleep 20" ;;
  esac
  printf '#!/usr/bin/env bash\necho ls >> "%s/calls"\n%s\n' "$TMP" "$body" >"$TMP/stubs/ls"
  printf '#!/usr/bin/env bash\nexit ${FAKE_MOUNTED:-0}\n' >"$TMP/stubs/mountpoint"
  for cmd in umount pkill; do
    printf '#!/usr/bin/env bash\necho "%s $*" >> "%s/calls"\n' "$cmd" "$TMP" >"$TMP/stubs/$cmd"
  done
  chmod +x "$TMP/stubs/"*
}

s3fs_options() { sed -n 4p "$TMP/s3fs.argv"; }
called() { grep -qxF -- "$1" "$TMP/calls" 2>/dev/null; }

@test "without a region the options are the ones s3fs got before" {
  run "$BIN/s3-mount-bucket" pg-backups
  [ "$status" -eq 0 ] || fail "status $status: $output"
  [ "$(sed -n 1,3p "$TMP/s3fs.argv" | tr '\n' ' ')" = "pg-backups $TMP/s3/pg-backups -o " ] \
    || fail "$(cat "$TMP/s3fs.argv")"
  [ "$(s3fs_options)" = "passwd_file=$TMP/passwd,use_path_request_style,listobjectsv2,url=http://s3.example:3900" ] \
    || fail "$(s3fs_options)"
  [ -d "$TMP/s3/pg-backups" ] || fail "mountpoint not created"
}

@test "an empty region is the same as none" {
  S3_REGION= run "$BIN/s3-mount-bucket" pg-backups
  [ "$status" -eq 0 ] || fail "status $status: $output"
  [[ "$(s3fs_options)" != *endpoint=* ]] || fail "$(s3fs_options)"
}

@test "a region goes to s3fs as endpoint=" {
  S3_REGION=eu-central-1 run "$BIN/s3-mount-bucket" pg-backups
  [ "$status" -eq 0 ] || fail "status $status: $output"
  [[ "$(s3fs_options)" == *",url=http://s3.example:3900,endpoint=eu-central-1" ]] || fail "$(s3fs_options)"
  [[ "$(s3fs_options)" != *region=* ]] || fail "s3fs has no region= option: $(s3fs_options)"
}

@test "a bucket that answers is left mounted" {
  run "$BIN/s3-mount-bucket" pg-backups
  [ "$status" -eq 0 ] || fail "status $status: $output"
  called ls || fail "no listing"
  ! grep -qE '^(umount|pkill)' "$TMP/calls" || fail "cleaned up a good mount: $(cat "$TMP/calls")"
}

@test "a listing that succeeds on a directory s3fs no longer mounts fails and leaves no directory" {
  FAKE_MOUNTED=1 run --separate-stderr "$BIN/s3-mount-bucket" pg-backups
  [ "$status" -ne 0 ] || fail "status $status: $output"
  [[ $stderr == *"S3 bucket 'pg-backups'"*"s3fs gave the mount up right after it started"* ]] || fail "$stderr"
  [ ! -e "$TMP/s3/pg-backups" ] || fail "the empty directory is left behind"
}

@test "a listing that fails names the bucket and quotes the error" {
  make_stubs fail
  S3_REGION=eu-central-1 run --separate-stderr "$BIN/s3-mount-bucket" pg-backups
  [ "$status" -eq 1 ] || fail "status $status"
  [[ "$stderr" == "ERROR: S3 bucket 'pg-backups' at http://s3.example:3900, region eu-central-1 cannot be listed: "*"Input/output error"* ]] \
    || fail "$stderr"
}

@test "a listing that does not come back fails within the time limit" {
  make_stubs hang
  SECONDS=0
  run --separate-stderr "$BIN/s3-mount-bucket" pg-backups
  [ "$status" -eq 1 ] || fail "status $status"
  [ "$SECONDS" -le 5 ] || fail "took ${SECONDS}s"
  [[ "$stderr" == *"'pg-backups'"*"did not answer within 1s"* ]] || fail "$stderr"
  [[ "$stderr" == *"region us-east-1 (s3fs default, s3.region empty)"* ]] || fail "$stderr"
  ! kill -0 "$(cat "$TMP/ls.pid")" 2>/dev/null || fail "the listing is still running"
}

# kills CMDLINE — the recorded `pkill -KILL -f` pattern matches CMDLINE.
kills() { grep -qE -- "$(sed -n 's/^pkill -KILL -f //p' "$TMP/calls")" <<<"$1"; }

@test "a failed mount is aborted, s3fs ended and the mount detached, in that order" {
  make_stubs hang
  run "$BIN/s3-mount-bucket" pg-backups
  [ "$status" -eq 1 ] || fail "status $status"
  expected="ls
umount -f $TMP/s3/pg-backups
pkill
umount -l $TMP/s3/pg-backups"
  [ "$(sed 's/^pkill -KILL -f .*/pkill/' "$TMP/calls")" = "$expected" ] || fail "$(cat "$TMP/calls")"
  kills "s3fs pg-backups $TMP/s3/pg-backups -o url=x" || fail "the pattern misses the bucket's s3fs: $(cat "$TMP/calls")"
  ! kills "s3fs pg-backups2 $TMP/s3/pg-backups2 -o url=x" || fail "the pattern hits another bucket: $(cat "$TMP/calls")"
  [ ! -e "$TMP/s3/pg-backups" ] || fail "the empty mount directory is left behind"
}

@test "a failed mount of a bucket with a dot in its name ends only its own s3fs" {
  make_stubs hang
  run "$BIN/s3-mount-bucket" pg.backups
  [ "$status" -eq 1 ] || fail "status $status"
  kills "s3fs pg.backups $TMP/s3/pg.backups -o url=x" || fail "the pattern misses the bucket's s3fs: $(cat "$TMP/calls")"
  ! kills "s3fs pgXbackups $TMP/s3/pgXbackups -o url=x" || fail "the dot matches any character: $(cat "$TMP/calls")"
}

@test "an s3fs that refuses to mount fails before any listing" {
  FAKE_S3FS_RC=1 run --separate-stderr "$BIN/s3-mount-bucket" pg-backups
  [ "$status" -eq 1 ] || fail "status $status"
  [[ "$stderr" == "ERROR: s3fs refused to mount S3 bucket 'pg-backups'" ]] || fail "$stderr"
  ! called ls || fail "listed a mount that s3fs refused"
  [ ! -e "$TMP/s3/pg-backups" ] || fail "the empty mount directory is left behind"
}

@test "a time limit that is not a positive number is refused before s3fs runs" {
  for value in 0 -1 abc 1.5; do
    S3_PROBE_TIMEOUT=$value run --separate-stderr "$BIN/s3-mount-bucket" pg-backups
    [ "$status" -eq 1 ] || fail "$value: status $status"
    [[ "$stderr" == *"S3_PROBE_TIMEOUT"* ]] || fail "$value: $stderr"
    [ ! -f "$TMP/s3fs.argv" ] || fail "$value: s3fs ran"
  done
}
