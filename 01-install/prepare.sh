#!/usr/bin/env bash
# Run on an RKE2 server node: kubectl access + Helm.
set -euo pipefail
export PATH=$PATH:/var/lib/rancher/rke2/bin
mkdir -p "$HOME/.kube"
sudo cp /etc/rancher/rke2/rke2.yaml "$HOME/.kube/config"
sudo chown "$(id -u):$(id -g)" "$HOME/.kube/config"
grep -q 'rke2/bin' "$HOME/.bashrc" || echo 'export PATH=$PATH:/var/lib/rancher/rke2/bin' >> "$HOME/.bashrc"
if ! command -v helm >/dev/null 2>&1; then
  curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
fi
kubectl get nodes
helm version --short
