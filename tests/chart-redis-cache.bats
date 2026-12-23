#!/usr/bin/env bats
#
# borgUI.redis.mode=internal: the release's own Valkey is a pure cache, in
# memory and without a volume, also for values that once asked for one.

setup() {
  load helpers/common
  common_setup
  command -v helm >/dev/null || fail "helm is required for the chart tests"
  command -v yq >/dev/null || fail "yq is required for the chart tests"
  CHART="$(cd "$BATS_TEST_DIRNAME/.." && pwd)/chart"
  helm template rel "$CHART" -n backup \
    --set borg.passphrase.value=x --set borg.repoBase.value=ssh://b@h/./r \
    --set ssh.privateKey=x --set ssh.publicKey=x --set ssh.knownHosts=x \
    --set borgUI.enabled=true --set borgUI.adminPassword.value=x --set borgUI.secretKey.value=x \
    --set borgUI.redis.mode=internal --set borgUI.redis.auth.value=pw \
    --set borgUI.redis.internal.persistence.enabled=true >"$TMP/all.yaml" || fail "helm template failed"
  yq 'select(.kind == "Deployment" and .metadata.name == "*-redis")' "$TMP/all.yaml" >"$TMP/redis.yaml"
}

teardown() { common_teardown; }

@test "the internal cache runs Valkey" {
  [ "$(yq '.spec.template.spec.containers[0].image' "$TMP/redis.yaml")" \
    = "docker.io/valkey/valkey:$(yq '.borgUI.redis.internal.image.tag' "$CHART/values.yaml")" ] || fail "$(cat "$TMP/redis.yaml")"
}

@test "it writes nothing down and has no volume, whatever persistence an old values file asks for" {
  [ "$(yq '.spec.template.spec | has("volumes")' "$TMP/redis.yaml")" = false ] || fail "$(cat "$TMP/redis.yaml")"
  [ "$(yq '.spec.template.spec.containers[0] | has("volumeMounts")' "$TMP/redis.yaml")" = false ]
  [ "$(yq -o=json -I0 '.spec.template.spec.containers[0].command[-2:]' "$TMP/redis.yaml")" = '["--save",""]' ]
  ! grep -q appendonly "$TMP/redis.yaml"
  [ -z "$(yq 'select(.kind == "PersistentVolumeClaim" and .metadata.name == "*redis*") | .metadata.name' "$TMP/all.yaml")" ] \
    || fail "a claim for the cache is rendered"
}
