#!/usr/bin/env sh
# Sincroniza o OpenVAS Community Feed (servidor da Greenbone) em /data.
#
# Variáveis (opcionais):
#   SERVERS        feeds a sincronizar, separados por espaço
#   RSYNC_COMMAND  comando rsync; "${SERVER}" é trocado pelo nome de cada feed

set -o pipefail
set -f # sem expansão de glob ao executar RSYNC_COMMAND

LOCK_FILE="/var/run/gvm-feed-sync.lock"
DEFAULT_RSYNC_COMMAND='rsync -rltpv --delete-delay --delay-updates --temp-dir=/data/.tmp --timeout=600 --exclude private/ rsync://feed.community.greenbone.net:/${SERVER} /data/${SERVER}'

: "${SERVERS:=data-objects nvt-feed scap-data cert-data community-legacy community}"
: "${RSYNC_COMMAND:=${DEFAULT_RSYNC_COMMAND}}"

_log() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') - $*"
}

case "${RSYNC_COMMAND}" in
  *'${SERVER}'*) ;;
  *) _log "RSYNC_COMMAND must contain \${SERVER} (use \$\${SERVER} in docker-compose.yml)"; exit 1 ;;
esac

# O servidor da Greenbone bloqueia o IP com sincronizações simultâneas
exec 9>"${LOCK_FILE}"
if ! flock -n 9; then
  _log "Another synchronization is already running, skipping."
  exit 0
fi

# Arquivos em trânsito ficam fora dos módulos servidos (--temp-dir)
mkdir -p /data/.tmp

_sync() {
  server="${1}"
  command="$(printf '%s' "${RSYNC_COMMAND}" | sed "s|[\$]{SERVER}|${server}|g")"

  _log "Starting '${server}' synchronization..."
  # ${command} sem aspas de propósito: precisa ser dividido em argumentos
  if ${command} 2>&1 | sed "s|^|[${server}] |"; then
    _log "Sync '${server}' completed!"
  else
    _log "Sync '${server}' failed!"
    return 1
  fi
}

FAILED=0
for i in ${SERVERS}; do
  _sync "${i}" || FAILED=1
  sleep 10 # aguarda o rsync desconectar
done

# Marca que o mirror já tem uma sincronização completa (usado no entrypoint)
[ "${FAILED}" -eq 0 ] && touch /data/.synced
exit "${FAILED}"
