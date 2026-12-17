#!/usr/bin/env bash
# Usage: scripts/set-repo-url.sh https://github.com/<you>/k8s-argocd-lab.git
set -euo pipefail
url="${1:?usage: $0 <git repo url>}"
cd "$(dirname "$0")/.."
files=$(grep -rl 'REPLACE_ME_REPO_URL' apps clusters || true)
[ -z "$files" ] && { echo "Repo URL already set."; exit 0; }
# perl instead of sed -i so this works on both macOS and Linux
perl -pi -e "s#REPLACE_ME_REPO_URL#${url}#g" $files
echo "Set repo URL in:"; echo "$files"
echo "Now commit and push, then run scripts/bootstrap.sh"
