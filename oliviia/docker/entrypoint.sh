#!/bin/bash
# Arranque no estilo do templates/web.template.yml do discourse_docker:
# prepara /shared, nginx na porta 80 e o supervisor oficial (unicorn_launcher / Pitchfork).
set -euo pipefail

APP=/var/www/discourse
SHARED=/shared
export RAILS_ENV="${RAILS_ENV:-production}"
export UNICORN_WORKERS="${UNICORN_WORKERS:-1}"
export UNICORN_SIDEKIQS="${UNICORN_SIDEKIQS:-1}"
export UNICORN_PORT="${UNICORN_PORT:-3000}"
export DISCOURSE_HOSTNAME="${DISCOURSE_HOSTNAME:-ajuda.oliviia.com.br}"
export DISCOURSE_DEFAULT_LOCALE="${DISCOURSE_DEFAULT_LOCALE:-pt_BR}"
# chpst -u não troca o HOME: sem isso o libpq tenta ler /root/.postgresql/* e
# falha com "Permission denied" (Neon exige SSL).
DISCOURSE_HOME="$(getent passwd discourse | cut -d: -f6)"
export HOME="${DISCOURSE_HOME:-/home/discourse}"

as_discourse() {
  if command -v chpst >/dev/null 2>&1; then
    chpst -u discourse:www-data -U discourse:www-data "$@"
  elif command -v su-exec >/dev/null 2>&1; then
    su-exec discourse "$@"
  else
    su discourse -s /bin/bash -c 'exec "$@"' -- "$@"
  fi
}

mkdir -p \
  "$SHARED/log/rails" \
  "$SHARED/tmp/backups" \
  "$SHARED/tmp/restores" \
  "$SHARED/uploads" \
  "$SHARED/backups" \
  "$SHARED/state" \
  "$APP/log" \
  "$APP/tmp" \
  /var/nginx/cache \
  /var/log/nginx \
  /etc/nginx/conf.d/outlets/before-server \
  /etc/nginx/conf.d/outlets/server \
  /etc/nginx/conf.d/outlets/discourse

chown -R discourse:discourse "$SHARED" "$APP/log" "$APP/tmp" || true

cd "$APP"
for f in production production_errors unicorn.stdout unicorn.stderr sidekiq; do
  touch "$SHARED/log/rails/${f}.log"
  chown discourse:discourse "$SHARED/log/rails/${f}.log"
  ln -sfn "$SHARED/log/rails/${f}.log" "$APP/log/${f}.log"
done
ln -sfn "$SHARED/uploads" "$APP/public/uploads"
ln -sfn "$SHARED/tmp/backups" "$APP/tmp/backups"
ln -sfn "$SHARED/backups" "$APP/public/backups"

cp "$APP/config/nginx.sample.conf" /etc/nginx/conf.d/discourse.conf
rm -f /etc/nginx/sites-enabled/default
touch /etc/nginx/conf.d/outlets/before-server/20-redirect-http-to-https.conf
touch /etc/nginx/conf.d/outlets/before-server/30-ratelimited.conf
touch /etc/nginx/conf.d/outlets/server/10-http.conf
touch /etc/nginx/conf.d/outlets/server/20-https.conf
touch /etc/nginx/conf.d/outlets/server/30-offline-page.conf
touch /etc/nginx/conf.d/outlets/discourse/20-https.conf
touch /etc/nginx/conf.d/outlets/discourse/30-ratelimited.conf
# TLS fica no Traefik; o container só escuta HTTP na 80.
sed -i 's#listen 80;##g' /etc/nginx/conf.d/discourse.conf || true
printf 'listen 80;\nlisten [::]:80;\n' > /etc/nginx/conf.d/outlets/server/10-http.conf

if [ "${DISCOURSE_MIGRATE_ONLY:-0}" = "1" ]; then
  # Usado pelo initContainer "migrate" do Deployment (k8s): migra e sai.
  echo ">> db:migrate (migrate-only)"
  as_discourse bundle exec rake db:migrate
  echo ">> db:migrate concluído"
  exit 0
fi

if [ "${DISCOURSE_MIGRATE:-1}" = "1" ]; then
  echo ">> db:migrate"
  as_discourse bundle exec rake db:migrate
fi

if [ "${DISCOURSE_PRECOMPILE:-auto}" = "1" ] || { [ "${DISCOURSE_PRECOMPILE:-auto}" = "auto" ] && [ ! -d "$APP/public/assets" ]; }; then
  echo ">> assets:precompile"
  if ! as_discourse env SKIP_DB_AND_REDIS=1 bundle exec rake assets:precompile; then
    as_discourse bundle exec rake assets:precompile
  fi
fi

echo ">> nginx"
/usr/sbin/nginx

echo ">> unicorn_launcher / pitchfork (workers=${UNICORN_WORKERS})"
# O launcher oficial ainda passa -c config/unicorn.conf.rb; o script remapeia para pitchfork.conf.rb.
if command -v chpst >/dev/null 2>&1; then
  exec chpst -u discourse:www-data -U discourse:www-data bundle exec config/unicorn_launcher -E production -c config/unicorn.conf.rb
elif command -v su-exec >/dev/null 2>&1; then
  exec su-exec discourse bundle exec config/unicorn_launcher -E production -c config/unicorn.conf.rb
else
  exec su discourse -s /bin/bash -c 'bundle exec config/unicorn_launcher -E production -c config/unicorn.conf.rb'
fi
