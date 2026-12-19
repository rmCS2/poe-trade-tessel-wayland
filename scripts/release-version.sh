#!/usr/bin/env bash
# Work out the next PoE2 release name. Run on a checkout of poe2-tessel.
#   release-version.sh [game_version] [release]
# Prints:  GAME_VERSION=1.0  RELEASE=0.3  TAG=poe2-v1.0-0.3  UPSTREAM=1.0.101
# Game version: argument, else the first two parts of the upstream version
# (v1.0.101 -> 1.0), else the one used by the last poe2-v tag.
# Release: argument, else the last release number plus 0.1 (0.2 -> 0.3).
set -euo pipefail
GV=${1:-}
REL=${2:-}
UP=$(node -p "require('./main/package.json').version")
LAST=$(git tag -l 'poe2-v*' --sort=-creatordate | head -1 || true)   # e.g. poe2-v1.0-0.2

if [ -z "$GV" ]; then
  if [[ "$UP" =~ ^([1-9][0-9]*\.[0-9]+)\. ]]; then GV=${BASH_REMATCH[1]}
  elif [[ "$LAST" =~ ^poe2-v(.+)-[0-9.]+$ ]]; then GV=${BASH_REMATCH[1]}
  else echo "Cannot work out the game version: pass it in." >&2; exit 1; fi
fi
if [ -z "$REL" ]; then
  if [[ "$LAST" =~ -0\.([0-9]+)$ ]]; then REL="0.$((BASH_REMATCH[1] + 1))"
  else echo "Cannot work out the release number: pass it in." >&2; exit 1; fi
fi
TAG="poe2-v${GV}-${REL}"
if git rev-parse -q --verify "refs/tags/$TAG" >/dev/null; then
  echo "Tag $TAG already exists." >&2; exit 1
fi
echo "GAME_VERSION=$GV"; echo "RELEASE=$REL"; echo "TAG=$TAG"; echo "UPSTREAM=$UP"
