#!/bin/bash
# Bootstrap único da central de ajuda (root na VPS). O deploy do dia a dia
# (Redis, Discourse, Ingress, Certificate) é feito pelo GitHub Actions
# (.github/workflows/deploy.yml do repo visorroche/central-de-ajuda).
set -euo pipefail
export KUBECONFIG="${KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}"
DIR="$(cd "$(dirname "$0")" && pwd)"
kubectl apply -f "$DIR/namespace.yaml"
kubectl apply -f "$DIR/rbac.yaml"
if ! kubectl -n ajuda get secret ajuda-smtp >/dev/null 2>&1; then
  echo "AVISO: Secret ajuda/ajuda-smtp não existe (SMTP do Discourse)." >&2
fi
if ! kubectl -n ajuda get secret ajuda-secrets >/dev/null 2>&1; then
  echo "Secret ajuda/ajuda-secrets ainda não existe: rode $DIR/create-ajuda-secrets.sh <db.env>" >&2
fi
echo "Bootstrap da central de ajuda aplicado."
