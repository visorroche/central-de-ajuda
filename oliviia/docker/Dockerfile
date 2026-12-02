# syntax=docker/dockerfile:1
# Imagem da central de ajuda: toolchain oficial discourse/base + código deste fork.
# Mesmo espírito do discourse_docker (web-only: Postgres e Redis são externos).
# Publicar em ghcr.io/visorroche/central-de-ajuda
#
#   docker build -f oliviia/docker/Dockerfile -t ghcr.io/visorroche/central-de-ajuda:release-2026.11 .

ARG DISCOURSE_BASE=discourse/base:2.0.20261201-0023-web-only-stable
FROM ${DISCOURSE_BASE}

ENV RAILS_ENV=production \
    UNICORN_WORKERS=1 \
    UNICORN_SIDEKIQS=1 \
    UNICORN_PORT=3000 \
    DISCOURSE_DEFAULT_LOCALE=pt_BR \
    LANG=en_US.UTF-8 \
    LC_ALL=en_US.UTF-8 \
    LANGUAGE=en_US.UTF-8

USER root
# A variante web-only já traz um clone oficial; trocamos pelo fork.
RUN rm -rf /var/www/discourse \
    && mkdir -p /var/www/discourse /shared \
    && chown -R discourse:discourse /var/www/discourse /shared

WORKDIR /var/www/discourse
COPY --chown=discourse:discourse . /var/www/discourse
COPY oliviia/docker/entrypoint.sh /usr/local/bin/oliviia-discourse-entrypoint
RUN chmod 0755 /usr/local/bin/oliviia-discourse-entrypoint

USER discourse
RUN bundle config --local deployment true \
    && bundle config --local path ./vendor/bundle \
    && bundle config --local without test development \
    && bundle install --jobs "$(nproc --ignore=1)" \
    && pnpm install --frozen-lockfile

# Assets JS pré-compilados no build (sem banco/Redis), para o pod subir rápido
# e sem estourar o limite de 2 GiB no boot. O CSS é compilado sob demanda e
# fica em cache em public/ (ver assets:precompile:css). O entrypoint só
# recompila se public/assets não existir (ou DISCOURSE_PRECOMPILE=1).
# O script/assemble_ember_build.rb consulta o git (o .git não entra no
# contexto), então criamos um repo descartável só com os fontes JS e o
# removemos no fim. Sem download de assets pré-buildados (o HEAD do fork não
# existe no CDN do Discourse): build completo do Ember.
RUN git init -q \
    && git add frontend package.json pnpm-lock.yaml \
    && git -c user.name=oliviia-build -c user.email=build@oliviia.com.br commit -qm build \
    && DISCOURSE_DOWNLOAD_PRE_BUILT_ASSETS=0 SKIP_DB_AND_REDIS=1 RAILS_ENV=production \
       bundle exec rake assets:precompile \
    && rm -rf .git tmp/cache node_modules/.cache

EXPOSE 80
USER root
ENTRYPOINT ["/usr/local/bin/oliviia-discourse-entrypoint"]
