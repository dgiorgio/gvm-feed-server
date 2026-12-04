#!/usr/bin/env sh

set -e

: "${CRON:=0 */1 * * *}"

# Cron: a saída vai para o stdout do container (docker logs)
echo "${CRON} /usr/local/bin/sync.sh > /proc/1/fd/1 2>&1" | crontab -
crond

rm -f /var/run/rsyncd.pid

# Com uma sincronização completa no volume, o servidor rsync sobe na hora e a
# sincronização roda em segundo plano. Sem ela, sincroniza antes de servir:
# servir feeds incompletos faz clientes com --delete apagarem os seus
if [ -e /data/.synced ]; then
  ( /usr/local/bin/sync.sh & )
else
  /usr/local/bin/sync.sh || true
fi

echo "Starting rsync server..."
exec "$@"
