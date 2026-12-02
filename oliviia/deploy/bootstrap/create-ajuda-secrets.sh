#!/bin/bash
# Bootstrap único (rodar como root na VPS): cria/atualiza o Secret ajuda-secrets
# no namespace ajuda. Nunca imprime valores.
#
# Entrada: arquivo env com a conexão do banco Neon dedicado (role/database
# "discourse", endpoint SEM pooler), passado como $1 ou via stdin:
#   DISCOURSE_DB_HOST=ep-xxx.<regiao>.aws.neon.tech
#   DISCOURSE_DB_PORT=5432
#   DISCOURSE_DB_NAME=discourse
#   DISCOURSE_DB_USERNAME=discourse
#   DISCOURSE_DB_PASSWORD=...
#
# REDIS_PASSWORD e DISCOURSE_SECRET_KEY_BASE são gerados na primeira vez e
# preservados nas execuções seguintes (não rotaciona).
# SMTP fica no Secret ajuda-smtp (já existente), consumido via envFrom.
set -euo pipefail
set +x
export KUBECONFIG="${KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}"
NS=ajuda
NAME=ajuda-secrets
umask 077
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

if [ "${1:-}" != "" ]; then cp "$1" "$TMP/db.env"; else cat > "$TMP/db.env"; fi
for k in DISCOURSE_DB_HOST DISCOURSE_DB_NAME DISCOURSE_DB_USERNAME DISCOURSE_DB_PASSWORD; do
  grep -q "^${k}=." "$TMP/db.env" || { echo "Faltando $k na entrada" >&2; exit 1; }
done

existing() {
  kubectl -n "$NS" get secret "$NAME" -o "jsonpath={.data.$1}" 2>/dev/null | base64 -d 2>/dev/null || true
}
REDIS_PASSWORD="$(existing REDIS_PASSWORD)"
[ -n "$REDIS_PASSWORD" ] || REDIS_PASSWORD="$(openssl rand -hex 24)"
SKB="$(existing DISCOURSE_SECRET_KEY_BASE)"
[ -n "$SKB" ] || SKB="$(openssl rand -hex 64)"

{
  grep -E '^DISCOURSE_DB_(HOST|PORT|NAME|USERNAME|PASSWORD)=' "$TMP/db.env"
  grep -q '^DISCOURSE_DB_PORT=' "$TMP/db.env" || echo "DISCOURSE_DB_PORT=5432"
  echo "PGSSLMODE=require"
  echo "REDIS_PASSWORD=$REDIS_PASSWORD"
  echo "DISCOURSE_REDIS_PASSWORD=$REDIS_PASSWORD"
  echo "DISCOURSE_SECRET_KEY_BASE=$SKB"
} > "$TMP/secret.env"
unset REDIS_PASSWORD SKB

kubectl -n "$NS" create secret generic "$NAME" --from-env-file="$TMP/secret.env" \
  --dry-run=client -o yaml | kubectl apply -f - >/dev/null
echo "Secret $NAME aplicado no namespace $NS. Chaves:"
kubectl -n "$NS" get secret "$NAME" -o go-template='{{range $k, $v := .data}}{{printf "  %s\n" $k}}{{end}}'
