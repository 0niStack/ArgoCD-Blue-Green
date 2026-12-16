#!/usr/bin/env bash
set -euo pipefail
export PATH=$PATH:/var/lib/rancher/rke2/bin

helm repo add argo https://argoproj.github.io/argo-helm
helm repo update

# Argo CD
helm upgrade --install argocd argo/argo-cd \
  --namespace argocd --create-namespace \
  -f "$(dirname "$0")/argocd-values.yaml"

# Argo Rollouts (+ dashboard)
helm upgrade --install argo-rollouts argo/argo-rollouts \
  --namespace argo-rollouts --create-namespace \
  --set dashboard.enabled=true

kubectl -n argocd rollout status deploy/argocd-server --timeout=300s
kubectl -n argo-rollouts rollout status deploy/argo-rollouts --timeout=180s

# kubectl plugin: kubectl argo rollouts ...
if ! command -v kubectl-argo-rollouts >/dev/null 2>&1; then
  OS=$(uname -s | tr '[:upper:]' '[:lower:]')
  ARCH=$(uname -m); [ "$ARCH" = "x86_64" ] && ARCH=amd64; [ "$ARCH" = "aarch64" ] && ARCH=arm64
  curl -fsSLo kubectl-argo-rollouts \
    "https://github.com/argoproj/argo-rollouts/releases/latest/download/kubectl-argo-rollouts-${OS}-${ARCH}"
  chmod +x kubectl-argo-rollouts
  sudo mv kubectl-argo-rollouts /usr/local/bin/
fi
echo "Argo CD + Argo Rollouts installed."
