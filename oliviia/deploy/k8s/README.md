# Manifests k8s — namespace `ajuda` (https://ajuda.oliviia.com.br)

Aplicados **pelo GitHub Actions** (`.github/workflows/deploy.yml`) a cada push na `main`. Não aplicar na mão.

- `redis.yaml`: Redis 7 dedicado (não usa `redis.prod`), senha em `ajuda-secrets/REDIS_PASSWORD`.
- `discourse.yaml`: PVC 10 GiB em `/shared`, Deployment (1 worker, 250m/1,5 GiB → 1 CPU/2 GiB, `Recreate`), initContainer `migrate` (`rake db:migrate` a cada deploy, banco Neon dedicado `discourse`), Service.
- `ingress.yaml`: Certificate (ClusterIssuer `letsencrypt-prod-dns`, Secret `oliviia-wildcard-tls` no próprio namespace), Ingress Traefik **priority 100** em `websecure`, e IngressRoute de redirect HTTP→HTTPS.

A tag `release-2026.11` da imagem é trocada pelo SHA do commit no deploy; a imagem é importada no containerd do k3s (`oliviia-ctr-import`), sem pull do GHCR.

Bootstrap único (root na VPS, já feito): `../bootstrap/` — cópia em `/opt/oliviia-k8s/ajuda/` (namespace, RBAC do usuário de deploy no namespace `ajuda`, `create-ajuda-secrets.sh`).
