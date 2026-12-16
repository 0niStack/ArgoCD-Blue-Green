# argocd-rollouts-bluegreen

Blue/Green deployment of nginx with **Argo CD** (GitOps) + **Argo Rollouts** (release strategy),
driven by changes in a **public GitHub repo**.

| Tool | Job |
|---|---|
| Git (GitHub) | Source of truth: the page content / image |
| Argo CD | Syncs `app/` from GitHub to the cluster |
| Argo Rollouts | Runs blue/green: new version goes to *preview*, then you promote |

```
you edit app/index.html -> git push -> Argo CD syncs -> Rollout creates GREEN
   -> preview shows GREEN, active still BLUE -> analysis check (HTTP 200)
   -> you promote -> active switches to GREEN -> BLUE scales down after 60s
```

## Layout

```
01-install/     prepare (kubectl + Helm on RKE2), install Argo CD + Argo Rollouts via Helm
app/            what Argo CD syncs: Rollout, 2 Services, AnalysisTemplate, index.html (kustomize)
argocd/         Argo CD Application (repo URL filled by make)
test.sh         shows BLUE/GREEN on active and preview
Makefile        shortcuts
```

## Step 1 - Put this project on public GitHub

1. Create a **public** repo, e.g. `argocd-rollouts-bluegreen` (no README).
2. Push this folder:
```bash
git init -b main
git add .
git commit -m "initial: blue v1"
git remote add origin https://github.com/<you>/argocd-rollouts-bluegreen.git
git push -u origin main
```
Public repo = Argo CD needs no credentials.

## Step 2 - Install (RKE2 node)

```bash
make prepare
make install
```

## Step 3 - Create the Argo CD app

```bash
make app REPO=https://github.com/<you>/argocd-rollouts-bluegreen.git
make watch        # live rollout view (Ctrl+C to exit)
make test         # active: v1 - BLUE | preview: v1 - BLUE
```

Argo CD UI (optional):
```bash
make argocd-password     # user: admin
make argocd-ui           # http://<node-ip>:8080
```

## Step 4 - Release GREEN through Git

Edit `app/index.html`:
```html
<h1>v2 - GREEN</h1>
```
and change `background: #1e66f5;` to `background: #40a02b;`. Then:
```bash
git commit -am "v2 green"
git push
make refresh      # or wait ~3 min for Argo CD polling
```

Now:
```bash
make test         # active: v1 - BLUE | preview: v2 - GREEN
```
Users still see BLUE. Test GREEN on the preview Service. In Argo CD the app shows
**Suspended** (rollout waiting for promotion): that is normal.

The `prePromotionAnalysis` job also runs `curl -f` against the preview Service.
Check it with `make watch` (an AnalysisRun appears and goes Successful).

## Step 5 - Promote

```bash
make promote
make test         # active: v2 - GREEN
```
After 60 seconds the BLUE pods scale down.

## Rollback

Before BLUE scales down:
```bash
make undo
```
Proper GitOps rollback: `git revert <commit> && git push`.

## Test a failing gate

Make the new version unhealthy, e.g. add a bad readiness path in `app/rollout.yaml`
(`path: /nope`) and push: green never becomes ready, active stays BLUE.
Or change the analysis URL in `app/analysis.yaml` to `/nope` and push a new `index.html`:
the AnalysisRun fails, the rollout is aborted, and active stays BLUE.

## Notes

- `selfHeal: true`: manual `kubectl edit` changes get reverted to Git. Always change Git.
- Why the page change triggers a rollout: kustomize `configMapGenerator` adds a content hash
  to the ConfigMap name, so a new `index.html` changes the pod template.
- You can also release by changing `image: nginx:1.27` in `app/rollout.yaml`.
- Rollouts UI: `make rollouts-ui` then `http://<node-ip>:3100`.

## Cleanup

```bash
make clean
```
