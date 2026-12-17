#!/usr/bin/env bash

set -o pipefail
umask 077

[[ -f .env && -f .runtime ]] || {
  echo "ERROR: Gameserver files not found" 1>&2
  exit 1
}

runtime=$(cat .runtime) || exit 1
case "$runtime" in
  docker|podman) compose=("$runtime" compose -p gameserver) ;;
  *) exit 1 ;;
esac

backupDir=${BACKUP_DIR:-"./backups"}
mkdir -p "$backupDir" || exit 1

out="$backupDir/gameserver-$(date +%Y%m%d-%H%M%S).sql.gz"

"${compose[@]}" exec -T db \
  sh -c 'pg_dump -U "$POSTGRES_USER" "$POSTGRES_DB"' |
  gzip > "$out.tmp" || {
    rm -f "$out.tmp"
    echo "ERROR: Database backup failed" 1>&2
    exit 1
  }

mv "$out.tmp" "$out" || exit 1
echo "Wrote $out"

