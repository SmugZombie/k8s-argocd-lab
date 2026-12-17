#!/usr/bin/env bash
# Creates the kind cluster, installs Argo CD, and hands control to Git.
set -euo pipefail
CLUSTER=argolab
cd "$(dirname "$0")/.."

die() { echo "error: $*" >&2; exit 1; }
for bin in docker kind kubectl; do
  command -v "$bin" >/dev/null || die "$bin is not installed"
done
if grep -rq 'REPLACE_ME_REPO_URL' apps clusters; then
  die "run scripts/set-repo-url.sh <your repo url> and push first"
fi

if ! kind get clusters | grep -qx "$CLUSTER"; then
  kind create cluster --config cluster/kind-config.yaml
fi
kubectl config use-context "kind-$CLUSTER"

echo ">> Installing Argo CD"
# Server-side apply: the Argo CD CRDs are too big for client-side apply.
kubectl apply -k argocd --server-side --force-conflicts
kubectl -n argocd rollout status deploy/argocd-server --timeout=300s
kubectl -n argocd rollout status deploy/argocd-repo-server --timeout=300s
kubectl -n argocd rollout status statefulset/argocd-application-controller --timeout=300s

echo ">> Handing over to Git (app of apps)"
kubectl apply -f apps/root.yaml

pw=$(kubectl -n argocd get secret argocd-initial-admin-secret \
      -o jsonpath='{.data.password}' | base64 -d)
cat <<MSG

Argo CD UI : http://localhost:8080   (user: admin  password: $pw)
Demo dev   : http://localhost:8081   (auto-sync)
Demo prod  : http://localhost:8082   (sync it by hand in the UI first)

Change the admin password, then delete the argocd-initial-admin-secret.
MSG
