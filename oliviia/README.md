# Central de Ajuda Oliviia — fork do Discourse

Este repositório é um **fork completo** de [discourse/discourse](https://github.com/discourse/discourse), hospedado em [visorroche/central-de-ajuda](https://github.com/visorroche/central-de-ajuda).

Produção prevista: **https://ajuda.oliviia.com.br**, no k3s da VPS Oliviia (`179.236.93.207`). Os arquivos desta pasta (`oliviia/`) e o workflow `oliviia-image.yml` são da Oliviia e **não alteram o core**.

O README oficial do Discourse permanece em `/README.md`, para o `git merge` com o upstream não conflitar a cada atualização.

## Base escolhida

Não existe mais a branch `stable` no repositório oficial (o canal antigo “stable” virou o ESR).

A branch `main` deste fork aponta para o tip de **`release/2026.11`** (`0be0a92264916e701ca30a24028e3d269f91a1a2`, 30 de nov de 2026), que é o **release mensal suportado** em 1 de dez de 2026 ([releases.discourse.org](https://releases.discourse.org/)):

- A tag **`v2026.11.0`** (24 de nov de 2026) é o corte mensal.
- `release/2026.11` está **à frente** dessa tag com backports de segurança (libheif, DiscourseConnect/IP allowlist, etc.). Por isso `main` não foi pinada só em `v2026.11.0`.
- `v2026.12.0-latest` / branches `latest` e `main` do upstream são canal de desenvolvimento (release mensal de dezembro só está planejada para 22 de dez de 2026) e não foram usadas como base.

A tag `v2026.11.0` também deve ser publicada neste remoto, quando o push estiver liberado.

## Remotes e sincronização com o upstream

```bash
git remote -v
# origin    https://github.com/visorroche/central-de-ajuda.git
# upstream  https://github.com/discourse/discourse.git

# Atualizar o release mensal 2026.11 (patches de segurança):
git fetch upstream --tags
git checkout main
git merge upstream/release/2026.11
# resolver conflitos só em arquivos do core; não misturar com oliviia/
git push origin main

# Quando sair o próximo mensal (ex. v2026.12.0 / release/2026.12):
git fetch upstream --tags
git merge v2026.12.0
# ou: git merge upstream/release/2026.12
```

Prefira `merge` a `rebase` na `main` já publicada (histórico compartilhado). Rebase só em branches de trabalho que ainda não foram enviadas.

Customizações de marca e comportamento devem ir em tema/plugin (`oliviia/` ou plugins), **não no core**, para o merge continuar viável.

## Imagem Docker (GHCR)

A imagem é construída **a partir da toolchain oficial** `discourse/base` (o mesmo family de imagens que o `discourse_docker` usa), substituindo o código em `/var/www/discourse` por este fork.

- Registry sugerido: **`ghcr.io/visorroche/central-de-ajuda`**
- Dockerfile: `oliviia/docker/Dockerfile`
- Base pinada: `discourse/base:2.0.20261201-0023-web-only-stable` (variante web-only, sem Postgres/Redis embutidos — eles ficam no Neon e num Redis dedicado no cluster)
- Entrypoint: `oliviia/docker/entrypoint.sh` (nginx + `config/unicorn_launcher` / Pitchfork, no estilo do `web.template.yml` oficial)
- Build local:

```bash
docker build -f oliviia/docker/Dockerfile -t ghcr.io/visorroche/central-de-ajuda:release-2026.11 .
```

- CI: `.github/workflows/oliviia-image.yml` (push da `main` e tags `v*`, ou `workflow_dispatch`).

O primeiro boot pode pré-compilar assets e rodar `db:migrate` (ver variáveis no entrypoint). Não commitar segredos: o repo é **público**.

## Deploy (k3s)

Rascunhos em `oliviia/deploy/k8s/`. **Ainda não aplicados** na VPS.

Checklist para o agente Infra (`726017a6-1dad-4c54-a014-40ad172d74a4`):

1. **Não instalar até** existirem: banco Neon PostgreSQL **18+** dedicado, credenciais SMTP e e-mail do admin (Victor).
2. Criar namespace `ajuda`.
3. Criar Secret `ajuda-secrets` (SMTP, `DISCOURSE_DB_*`, senha do Redis, hostname). Nada disso no GitHub.
4. Subir Redis 7 dedicado (`oliviia/deploy/k8s/redis.yaml`). **Não** reutilizar `redis.prod.svc`.
5. Publicar/puxar a imagem `ghcr.io/visorroche/central-de-ajuda` (o registry é privado por padrão no GHCR — criar image pull secret se necessário).
6. Deployment do Discourse: request 250m CPU / 1,5 GiB, limit 1000m / 2 GiB, `UNICORN_WORKERS=1`, PVC 10 GiB para `/shared`. Ver `discourse.yaml.example`.
7. Ingress Traefik `ajuda.oliviia.com.br`, **priority 100**, TLS `oliviia-wildcard-tls`. Sem essa prioridade o tráfego cai no catch-all do `oliviia-front`. O secret TLS hoje vive no namespace `prod` — copiar/refletir para `ajuda` ou colocar o Ingress em `prod`.
8. IngressRoute de redirect HTTP→HTTPS (padrão dos outros hosts).
9. DNS: o A `*` já aponta `ajuda.oliviia.com.br` para `179.236.93.207` (Cloudflare DNS-only). Record A explícito é opcional.
10. Reservar o slug `ajuda` no back da Oliviia (nenhum tenant pode usar esse subdomínio).
11. Locale padrão `pt_BR`. Depois do ar: backups nativos + bucket MinIO opcional, SSO via DiscourseConnect.
12. Acompanhar RAM (LiteLLM + Discourse na mesma VPS de 8 GiB).

Não criar o banco e não aplicar manifests nesta etapa de preparação do repo.
