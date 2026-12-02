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

Em produção desde 2 de dez de 2026. **Todo deploy é via GitHub Actions** (`.github/workflows/deploy.yml`, push na `main` ou `workflow_dispatch`): build da imagem no runner → `docker save | ssh` → `oliviia-ctr-import` na VPS → `kubectl apply -k oliviia/deploy/k8s` (tag = SHA do commit) → `rollout status` → smoke test HTTPS.

- Namespace `ajuda`; Redis 7 dedicado; banco Neon dedicado `discourse` (role `discourse`, projeto `solitary-sky-13048170`, branch `production`, endpoint sem pooler, `PGSSLMODE=require`).
- `db:migrate` roda no initContainer `migrate` a cada deploy. Assets JS são pré-compilados no build da imagem.
- Secrets no cluster (nunca no repo): `ajuda-secrets` (banco, Redis, secret_key_base) e `ajuda-smtp` (SMTP, e-mail do admin).
- Secrets do repo usados pelo workflow: `VPS_SSH_KEY` (chave dedicada deste repo no usuário `oliviia-deploy`), `VPS_KNOWN_HOSTS`, `VPS_USER`, `VPS_HOST`.
- Bootstrap único (já aplicado, root na VPS): `oliviia/deploy/bootstrap/` = `/opt/oliviia-k8s/ajuda/` (`apply.sh`, `rbac.yaml`, `create-ajuda-secrets.sh`).
- `oliviia-image.yml` só publica no GHCR em tags `v*` ou manualmente.
- Os workflows herdados do upstream (tests, linting etc.) estão **desativados** neste fork (via API), para não lotar a fila de Actions da conta.
- Slug `ajuda` deve estar em `APP_RESERVED_SUBDOMAINS` do oliviia-back.
