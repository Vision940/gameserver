#!/usr/bin/env bash

[[ -f release/notes.sh ]] || {
  echo Please run from repo top level
  exit 1
}

version=${1#v}

awk -v version="$version" '
  /^## / {
    if (found)
      exit

    if ($2 == "[" version "]") {
      found = 1
      next
    }
  }

  found {
    print
  }

  END {
    if (!found)
      exit 1
  }
' CHANGELOG.md

