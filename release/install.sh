#!/usr/bin/env bash
#TODO: run install scripts for games

runtime=${1:-}
installDir=${2:-"$HOME/gameserver"}
volume=gameserver_pgdata

error() {
  echo "ERROR: $*" 1>&2
  exit 1
}

timezone() {
  REPLY="$(timedatectl show -p Timezone --value 2>/dev/null)"

  if [[ -n "$REPLY" ]]; then
    return 0
  fi

  REPLY="$(readlink -f /etc/localtime)"

  if [[ "$REPLY" == */zoneinfo/* ]]; then
    REPLY="${REPLY#*/zoneinfo/}"
    return 0
  fi

  if [[ -s /etc/timezone ]]; then
    REPLY="$(cat /etc/timezone)"
    [[ -n "$REPLY" ]] && return 0
  fi

  return 1
}

releaseDir=$PWD
[[ -f "$releaseDir/install.sh" ]] ||
  error "Please run from release dir"

# Check container runtime
case "$runtime" in
  docker|podman) compose=("$runtime" compose) ;;
  *) error "Usage: $0 {docker|podman} [install-directory]" ;;
esac

echo Installing gameserver to $installDir with $runtime...
read -r -p "Look right? [Y/n] " ans
[[ "  y yes " =~ " ${ans,,} " ]] || exit 0

command -v "$runtime" &>/dev/null ||
  error "$runtime is not installed"

"${compose[@]}" version &>/dev/null ||
  error "Compose support is required"

# Add project label to compose command
compose+=(-p gameserver)

# Check checksums
sha256sum -c SHA256SUMS ||
  error "Checksum mismatch"

# Create install dir
umask 077
mkdir -p "$installDir/backups"
cd "$installDir"

# Initialize or validate persistent state
if [[ -f .runtime ]]; then
  [[ $(cat .runtime) == "$runtime" ]] ||
    error "Cannot change the installed container runtime"

  [[ -f .env ]] ||
    error "Existing installation is missing .env"

  "$runtime" volume inspect "$volume" >/dev/null ||
    error "Existing database volume is missing"
else
  if [[ -f .env ]] ||
     "$runtime" volume inspect "$volume" &>/dev/null; then
    error "Existing database or configuration requires manual adoption"
  fi

  echo "Initializing Gameserver..."

  timezone || error "Could not determine timezone"
  TZ="$REPLY"

  pgPw=$(openssl rand -hex 32) || error "Could not generate database password"
  pgSK=$(openssl rand -hex 32) || error "Could not generate secret key"
  cat > .env <<-EOF
    TZ=$TZ

		POSTGRES_DB=gameserver
		POSTGRES_USER=gameserver_app
		POSTGRES_PASSWORD=$pgPw

		SECRET_KEY=$pgSK

	EOF

  "$runtime" volume create "$volume" >/dev/null ||
    error "Could not create $volume volume"
  printf '%s\n' "$runtime" > .runtime
fi

# Copy over config template if config not present
if [[ ! -f data/config.json ]]; then
  mkdir -p data
  cp "$releaseDir/config.json-template" data/config.json
fi

# Back up existing database before an upgrade
if [[ -f VERSION ]]; then
  echo "Backing up existing database..."

  "${compose[@]}" -f compose.yaml stop app ||
    error "Could not stop existing gameserver"
  "${compose[@]}" -f compose.yaml up -d db ||
    error "Could not bring up db container"

  bash "$releaseDir/backup.sh" ||
    error "Could not back up existing database"
fi

# Load images
"$runtime" load -i "$releaseDir/images.tar" ||
  error "Could not load new container images"

# Stage new deployment
cp "$releaseDir/compose.yaml" .compose.next.yaml
compose+=(-f .compose.next.yaml)

# Start new database container
"${compose[@]}" up -d db ||
  error "Could not start up new database container"

ready=false
for ((i=0; i<60; i++)); do
  if "${compose[@]}" exec -T db \
    sh -c 'pg_isready -h 127.0.0.1 -U "$POSTGRES_USER" -d "$POSTGRES_DB"' &>/dev/null
  then
    ready=true
    break
  fi

  sleep 1
done
$ready || error "Postgres did not become ready"

# Initialize / migrate db
"${compose[@]}" run --rm --no-deps app python3 /opt/gameserver/scripts/migrate.py ||
  error "Could not migrate database"

# Run server install script / game install scripts
"${compose[@]}" run --rm --no-deps app python3 /opt/gameserver/scripts/install.py ||
  error "Could not run gameserver install script"

# Start app
"${compose[@]}" up -d app ||
  error "Could not bring up gameserver"

ready=false
for ((i=0; i<60; i++)); do
  if "${compose[@]}" exec -T app \
    python3 -c '
      import urllib.request
      with urllib.request.urlopen(
          "http://127.0.0.1:9400/ping", timeout=3
      ) as response:
          assert response.read() == b"gs-pong"
      ' &>/dev/null
  then
    ready=true
    break
  fi

  sleep 1
done
$ready || error "Gameserver did not become ready"

# Move over remaining install files
mv .compose.next.yaml compose.yaml || error "Could not move compose.yaml"
cp "$releaseDir/"{backup,restore}.sh . || error "Could not copy backup/restore scripts"
cp "$releaseDir/VERSION" VERSION || error "Could not copy VERSION file"

echo "Gameserver $(cat VERSION) installed successfully."

