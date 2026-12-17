# Kubernetes + Argo CD lab

A local GitOps lab: a 3-node kind cluster where **Git is the only way things
get deployed**. You bootstrap Argo CD once; after that Argo CD manages
itself, the cluster add-ons, and a demo app in dev and prod.

## Layout

```
cluster/kind-config.yaml     kind cluster: 1 control plane + 2 workers, ports mapped to localhost
argocd/                      Argo CD install (v3.6.4 upstream manifests + small patches)
apps/root.yaml               the app of apps; the only thing applied by hand
clusters/lab/
  projects.yaml              AppProjects: platform (cluster-wide), workloads (demo-* only)
  argocd.yaml                Argo CD manages itself
  platform.yaml              ApplicationSet: one app per folder in platform/
  workloads.yaml             ApplicationSet: demo-dev (auto-sync), demo-prod (manual sync)
platform/metrics-server/     first add-on; add more folders here
workloads/demo/              Kustomize base + dev/prod overlays
scripts/                     set-repo-url, bootstrap, teardown
```

## Requirements

Docker (or Docker Desktop / OrbStack / Colima), `kind`, `kubectl`, and
optionally the `argocd` CLI. About 4 CPUs and 8 GB RAM free for Docker.

## Quick start

1. Create an empty Git repo (GitHub, GitLab, or a local Gitea) and push this folder to it.
   A public repo works with no extra setup; for a private one, see "Private repos" below.
2. `scripts/set-repo-url.sh https://github.com/<you>/k8s-argocd-lab.git`
3. Commit and push.
4. `scripts/bootstrap.sh`
5. Open http://localhost:8080 and log in as `admin` with the printed password.
6. In the UI, sync `demo-prod` by hand. Dev is at http://localhost:8081, prod at http://localhost:8082.

Tear down with `scripts/teardown.sh`.

## Private repos

Add the repo to Argo CD once (it is stored as a Secret in the `argocd` namespace):

```
argocd login localhost:8080 --plaintext --username admin
argocd repo add https://github.com/<you>/k8s-argocd-lab.git --username <you> --password <token>
```

## Exercises

1. **Drift and self-heal.** `kubectl -n demo-dev scale deploy/demo --replicas=5`. Watch Argo CD put it back to 1.
2. **Change by commit.** Edit `workloads/demo/overlays/dev/index.html`, push, and reload :8081.
   The ConfigMap name gets a hash, so the pods roll.
3. **Promotion.** Make the same change in `overlays/prod`, open a PR, merge it. Prod shows
   *OutOfSync* until you press Sync. That's your release gate.
4. **Rollback.** `git revert` the commit, or use History and Rollback in the UI (this pauses auto-sync).
5. **Add a platform add-on.** Create `platform/<name>/kustomization.yaml` (for example cert-manager,
   or a Gateway API controller such as Envoy Gateway or Traefik). The ApplicationSet picks it up.
6. **Sync waves and hooks.** Add a `PreSync` Job (for example a database migration) to the demo app.
7. **Secrets the GitOps way.** Add Sealed Secrets or External Secrets as a platform add-on and
   store an encrypted secret in Git.
8. **Upgrade Argo CD.** Bump the tag in `argocd/kustomization.yaml` and push.
9. **Multi-cluster.** Create a second kind cluster, `argocd cluster add kind-<name>`, and add a
   `clusters` generator to an ApplicationSet.

## Notes

* The UI runs over plain HTTP on a NodePort (`server.insecure`). That's fine on a laptop. Put it behind a
  Gateway with TLS before exposing it anywhere else.
* No ingress controller is installed on day one. ingress-nginx is retired, so if you add one,
  use a Gateway API implementation (exercise 5).
* `prune` is off for the `argocd` app, so a bad commit can't delete Argo CD itself.
