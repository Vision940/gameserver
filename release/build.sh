#!/usr/bin/env bash

CONTAINER_RUNTIME="${CONTAINER_RUNTIME:-docker}"
echo "Using \"$CONTAINER_RUNTIME\" for build"

[[ -f release/build.sh ]] || {
  echo Please run from repo top level
  exit 1
}

ln -s .containerignore .dockerignore

version=${1:?Need version argument}
version=${version#v}
app="localhost/gameserver:${version}"
postgres="docker.io/library/postgres:18.3"

name="gameserver-${version}"
archive="${name}-linux-amd64.tar.gz"

[[ ${BASH_VERSINFO[0]}.${BASH_VERSINFO[1]} == 5.3 ]] || {
  echo "ERROR: Bash 5.3 is required" 1>&2
  exit 1
}

[[ $(zig version) == 0.17.1 ]] || {
  echo "ERROR: Zig 0.17.1 is required" 1>&2
  exit 1
}

# Initialize dependencies
git submodule update --init --recursive || exit 1

# Generate runtime assets
make SHELL="$(command -v bash)" sprites  || exit 1
make SHELL="$(command -v bash)" builtins || exit 1

# Run tests
make SHELL="$(command -v bash)" test || exit 1

# Make temporary staging dir
stage=$(mktemp -d) || exit 1
trap 'rm -rf "$stage"' EXIT

bundle="$stage/$name"
mkdir -p "$bundle" dist || exit 1

# Build/pull container images
$CONTAINER_RUNTIME build --platform linux/amd64 -f release/container/Containerfile -t "$app" . || exit 1
$CONTAINER_RUNTIME pull --platform linux/amd64 "$postgres" || exit 1

saveArgs=()
if [[ "$CONTAINER_RUNTIME" == podman ]]; then
  saveArgs+=(--multi-image-archive --format docker-archive)
fi

# Export images to releasable archive
$CONTAINER_RUNTIME save "${saveArgs[@]}" -o "$bundle/images.tar" "$app" "$postgres" || exit 1

# Copy/create release files
cp release/{install,backup,restore}.sh "$bundle/" || exit 1
cp release/config.json-template "$bundle/" || exit 1
cp CHANGELOG.md "$bundle/" || exit 1
sed "s/<VERSION>/$version/g" release/compose.yaml.in > "$bundle/compose.yaml" || exit 1
printf '%s\n' "$version" > "$bundle/VERSION" || exit 1

# Generate checksums
(
  cd "$bundle"
  sha256sum * > SHA256SUMS
) || exit 1

# Tar up release and generate checksum for tarball
tar -C "$stage" -czf "dist/$archive" "$name" || exit 1
(
  cd dist
  sha256sum "$archive" > "$archive.sha256"
) || exit 1

echo "Created dist/$archive"

