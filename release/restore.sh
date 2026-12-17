#!/usr/bin/env bash

set -o pipefail

[[ -f .env ]] || {
  echo "ERROR: .env not found" 1>&2
  exit 1
}

backup="${1:-}"
[[ -n "$backup" && -f "$backup" ]] || {
  echo "Usage: $0 BACKUP.sql.gz" 1>&2
  exit 2
}

runtime=$(cat .runtime) || exit 1
case "$runtime" in
  docker|podman) compose=("$runtime" compose -p gameserver) ;;
  *) exit 1 ;;
esac

echo "Restoring $backup"
echo "WARNING: this may overwrite existing database objects."
read -r -p "Continue? [Y/n] " ans
[[ "  y yes " =~ " ${ans,,} " ]] || exit 0

gunzip -c "$backup" | "${compose[@]}" exec -T db psql -X \
  --set=ON_ERROR_STOP=1 --single-transaction \
  -U "${POSTGRES_USER:-gameserver_app}" "${POSTGRES_DB:-gameserver}" || exit 1

