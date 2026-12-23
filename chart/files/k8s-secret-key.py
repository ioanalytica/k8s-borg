#!/usr/bin/env python3
#
# Print one key of a Kubernetes Secret, decoded, byte for byte and without a
# line break added. The init container resolve-db-credentials reads the
# databases' secretRef Secrets with it, as the pod's ServiceAccount. The chart
# renders this file into the container's script (k8s-borg.dbResolverInitContainer)
# instead of the image shipping it: so it works with an agent image older than
# the chart as well.
#
# Usage: k8s-secret-key.py NAMESPACE SECRET KEY
#
# Exit: 0 when the key was read, also an empty one; 1 when it was not (the
# Secret or the key does not exist, the ServiceAccount may not read it, no API
# server), with the reason on stderr.
#
# Environment:
#   K8S_API     the API server (default: the address Kubernetes gives every pod
#               in KUBERNETES_SERVICE_HOST and KUBERNETES_SERVICE_PORT, so that
#               no cluster DNS is needed, as for kubectl)
#   K8S_SA_DIR  the ServiceAccount's token and CA
#               (default /var/run/secrets/kubernetes.io/serviceaccount)

import base64
import json
import os
import ssl
import sys
import urllib.error
import urllib.parse
import urllib.request



def service_address():
    host = os.environ.get("KUBERNETES_SERVICE_HOST") or "kubernetes.default.svc"
    port = os.environ.get("KUBERNETES_SERVICE_PORT") or "443"
    return "https://%s:%s" % ("[%s]" % host if ":" in host else host, port)


K8S_API = (os.environ.get("K8S_API") or service_address()).rstrip("/")
K8S_SA_DIR = os.environ.get("K8S_SA_DIR") or "/var/run/secrets/kubernetes.io/serviceaccount"


class NoRedirect(urllib.request.HTTPRedirectHandler):
    """A redirect is an error: urllib would send the token along with it."""

    def redirect_request(self, *args):
        return None


def read_key(namespace, secret, key):
    with open(os.path.join(K8S_SA_DIR, "token")) as f:
        headers = {"Accept": "application/json", "Authorization": "Bearer " + f.read().strip()}
    handlers = [NoRedirect()]
    if K8S_API.startswith("https:"):
        context = ssl.create_default_context(cafile=os.path.join(K8S_SA_DIR, "ca.crt"))
        handlers.append(urllib.request.HTTPSHandler(context=context))
    path = "/api/v1/namespaces/%s/secrets/%s" % (
        urllib.parse.quote(namespace, safe=""), urllib.parse.quote(secret, safe=""))
    request = urllib.request.Request(K8S_API + path, headers=headers)
    with urllib.request.build_opener(*handlers).open(request, timeout=30) as response:
        data = json.load(response).get("data") or {}
    if key not in data:
        raise ValueError("it has no key %s" % key)
    return base64.b64decode(data[key] or "")


def main():
    if len(sys.argv) != 4:
        print("usage: k8s-secret-key.py NAMESPACE SECRET KEY", file=sys.stderr)
        return 1
    namespace, secret, key = sys.argv[1:]
    try:
        value = read_key(namespace, secret, key)
    except urllib.error.HTTPError as e:
        reason = "HTTP %d %s" % (e.code, e.reason)
    except (OSError, ValueError) as e:
        reason = str(e)
    else:
        sys.stdout.buffer.write(value)
        return 0
    print("k8s-secret-key: cannot read secret %s/%s: %s" % (namespace, secret, reason), file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
