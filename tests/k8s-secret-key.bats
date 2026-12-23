#!/usr/bin/env bats
#
# chart/files/k8s-secret-key.py, with which the chart's credentials resolver
# reads the databases' Secrets, against a fake Kubernetes API: the value byte
# for byte, the ServiceAccount's token sent, never on to a redirect's target,
# and rc 1 with the reason for a Secret that cannot be read. The rendered
# resolver runs the same code.

setup() {
  load helpers/common
  load e2e/helpers/k8s-volumes
  common_setup
  fake_api_start "$TMP/api"
  SECRETS="$FAKE_DIR/objects/api/v1/namespaces/db/secrets"
  mkdir -p "$SECRETS"
  CMD="$BATS_TEST_DIRNAME/../chart/files/k8s-secret-key.py"
}

teardown() {
  [ -z "${TLS_PID:-}" ] || kill "$TLS_PID" 2>/dev/null
  fake_api_stop
  common_teardown
}

# secret NAME KEY VALUE — a Secret of the namespace db, VALUE a printf format.
secret() {
  # shellcheck disable=SC2059
  printf '{"kind":"Secret","data":{"%s":"%s"}}' "$2" "$(printf "$3" | base64 | tr -d '\n')" >"$SECRETS/$1.json"
}

@test "a key is printed byte for byte, trailing line breaks included" {
  secret pg password 'p"w\\ \303\244$(x)\n\n'
  "$CMD" db pg password >"$TMP/got" || fail "rc $?"
  printf 'p"w\\ \303\244$(x)\n\n' >"$TMP/want"
  cmp "$TMP/got" "$TMP/want" || fail "$(od -c "$TMP/got")"
}

@test "a key with a dot is taken by its name" {
  secret mongo connectionString.standard 'mongodb://h/'
  [ "$("$CMD" db mongo connectionString.standard)" = 'mongodb://h/' ]
}

@test "a key the Secret does not have, and a Secret without data, are rc 1 and named" {
  secret pg password pw
  printf '{"kind":"Secret"}' >"$SECRETS/empty.json"
  run "$CMD" db pg username
  [ "$status" -eq 1 ] && [ "$output" = "k8s-secret-key: cannot read secret db/pg: it has no key username" ] || fail "rc $status: $output"
  run "$CMD" db empty username
  [ "$status" -eq 1 ] && [[ "$output" == *"db/empty: it has no key username" ]] || fail "rc $status: $output"
}

@test "a key with an empty value prints nothing, rc 0" {
  secret pg password ''
  run "$CMD" db pg password
  [ "$status" -eq 0 ] && [ -z "$output" ] || fail "rc $status: $output"
}

@test "a Secret that does not exist is rc 1 and named" {
  run "$CMD" db none password
  [ "$status" -eq 1 ] || fail "rc $status: $output"
  [[ "$output" == "k8s-secret-key: cannot read secret db/none: HTTP 404"* ]] || fail "$output"
}

@test "a wrong token, no token and no API server are rc 1, with a reason and no traceback" {
  secret pg password pw
  printf wrong >"$K8S_SA_DIR/token"
  run "$CMD" db pg password
  [ "$status" -eq 1 ] && [[ "$output" == *"db/pg: HTTP 40"* ]] || fail "rc $status: $output"
  rm "$K8S_SA_DIR/token"
  run "$CMD" db pg password
  [ "$status" -eq 1 ] && [[ "$output" == *"db/pg: "*token* ]] || fail "rc $status: $output"
  printf sa-token >"$K8S_SA_DIR/token"
  fake_api_stop
  K8S_API=http://127.0.0.1:1 run "$CMD" db pg password
  [ "$status" -eq 1 ] && [[ "$output" != *Traceback* ]] || fail "rc $status: $output"
}

@test "a redirect is refused, the token does not follow it" {
  python3 -c '
import http.server, sys
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(302); self.send_header("Location", sys.argv[1] + self.path); self.end_headers()
    def log_message(self, *a): pass
s = http.server.HTTPServer(("127.0.0.1", 0), H)
print(s.server_address[1], flush=True)
s.handle_request()' "$K8S_API" >"$TMP/redirect-port" 3>&- &
  local _
  for _ in $(seq 1 50); do [ -s "$TMP/redirect-port" ] && break; sleep 0.1; done
  secret pg password pw
  K8S_API="http://127.0.0.1:$(cat "$TMP/redirect-port")" run "$CMD" db pg password
  [ "$status" -eq 1 ] && [[ "$output" == *"HTTP 302"* ]] || fail "rc $status: $output"
  [ ! -e "$FAKE_DIR/requests" ] || fail "the redirect was followed: $(cat "$FAKE_DIR/requests")"
}

@test "without K8S_API it asks the address of the pod's environment, checked against the ServiceAccount's CA" {
  command -v openssl >/dev/null || fail "openssl is required for this test"
  local name _
  for name in api other; do
    openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=$name" -addext "subjectAltName=IP:127.0.0.1" \
      -keyout "$TMP/$name.key" -out "$TMP/$name.crt" 2>/dev/null || fail "no certificate"
  done
  python3 -c '
import http.server, ssl, sys
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200); self.end_headers(); self.wfile.write(b"{\"data\":{\"password\":\"cHc=\"}}")
    def log_message(self, *a): pass
s = http.server.HTTPServer(("127.0.0.1", 0), H)
c = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain(sys.argv[1], sys.argv[2])
s.socket = c.wrap_socket(s.socket, server_side=True)
print(s.server_address[1], flush=True)
s.serve_forever()' "$TMP/api.crt" "$TMP/api.key" >"$TMP/tls-port" 2>/dev/null 3>&- &
  TLS_PID=$!
  for _ in $(seq 1 50); do [ -s "$TMP/tls-port" ] && break; sleep 0.1; done
  unset K8S_API
  export KUBERNETES_SERVICE_HOST=127.0.0.1 KUBERNETES_SERVICE_PORT="$(cat "$TMP/tls-port")"
  cp "$TMP/api.crt" "$K8S_SA_DIR/ca.crt"
  run "$CMD" db pg password
  [ "$status" -eq 0 ] && [ "$output" = pw ] || fail "rc $status: $output"
  cp "$TMP/other.crt" "$K8S_SA_DIR/ca.crt"
  run "$CMD" db pg password
  [ "$status" -eq 1 ] && [[ "$output" == *CERTIFICATE_VERIFY_FAILED* ]] || fail "rc $status: $output"
}

@test "the rendered resolver reads the Secret with this code, and stops on one it may not read" {
  command -v helm >/dev/null || fail "helm is required for the chart tests"
  command -v yq >/dev/null || fail "yq is required for the chart tests"
  cat >"$TMP/values.yaml" <<'YAML'
borg: { passphrase: { value: x }, repoBase: { value: "ssh://b@h/./r" } }
ssh: { privateKey: x, publicKey: x, knownHosts: x }
databases:
  postgres:
    enabled: true
    instances:
      - name: pg
        host: pg.db.svc
        user: bob
        secretRef: { namespace: db, name: pg, passwordKey: password }
YAML
  helm template rel "$BATS_TEST_DIRNAME/../chart" -n backup -f "$TMP/values.yaml" \
    | yq 'select(.kind == "StatefulSet") | .spec.template.spec.initContainers[] | select(.name == "resolve-db-credentials") | .command[2]' \
    | sed -e "s|/out/|$TMP/out/|g" -e "s|/static/|$TMP/static/|g" >"$TMP/resolve.sh"
  mkdir -p "$TMP/out/postgres"
  run sh "$TMP/resolve.sh"
  [ "$status" -ne 0 ] && [[ "$output" == *"db/pg: HTTP 404"* ]] || fail "rc $status: $output"
  [ ! -e "$TMP/out/postgres/pg.conf" ] || fail "a file without a password: $(cat "$TMP/out/postgres/pg.conf")"
  secret pg password "p'w"
  run sh "$TMP/resolve.sh"
  [ "$status" -eq 0 ] || fail "$output"
  [ "$(cat "$TMP/out/postgres/pg.conf")" = "pg.db.svc:5432:*:bob:p'w" ] || fail "$(cat "$TMP/out/postgres/pg.conf")"
}

@test "anything but three arguments is refused" {
  run "$CMD" db pg
  [ "$status" -eq 1 ] && [[ "$output" == usage:* ]] || fail "rc $status: $output"
}
