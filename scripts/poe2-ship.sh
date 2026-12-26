#!/usr/bin/env bash
# One script for a PoE2 update: merge Kvan7's newest release, build and test the
# AppImage, push poe2-tessel, publish the release, bump the README.
#
#   bash scripts/poe2-ship.sh                 # newest Kvan7 release
#   bash scripts/poe2-ship.sh --tag v1.0.101  # a specific one
#   bash scripts/poe2-ship.sh --skip-build    # skip the local build (you test another way)
#   bash scripts/poe2-ship.sh --release-only  # poe2-tessel is already updated: just release
#   options: --game-version 1.0   --release 0.4   (override the release name)
#            --notes "Reverted the trade links to the old site"   (added to the release notes)
#
# Run it from your clone of rmCS2/poe-trade-tessel-wayland (any branch, clean tree).
# Needs: git, node 22, npm, python3. Optional: gh (GitHub CLI) to start the release for you.
# It asks before it pushes anything. The helper scripts are read from origin/main, so
# switching branches during the run is safe.
set -euo pipefail

ORIGIN=origin
BRANCH=poe2-tessel

die() { echo "ERROR: $*" >&2; exit 1; }
ask() { local a; read -r -p "$1 [y/N] " a || return 1; [[ "$a" =~ ^[Yy]$ ]]; }

release_step() {
  git checkout -q -B "$BRANCH" "$ORIGIN/$BRANCH"
  local out; out=$(bash "$TMP/release-version.sh" "${GV:-}" "${REL:-}") || die "could not work out the release name (see above)"
  eval "$out"   # GAME_VERSION RELEASE TAG UPSTREAM
  echo; echo "== Release: $TAG (game $GAME_VERSION, Kvan7 $UPSTREAM)"
  ask "Publish $TAG now?" || { echo "Skipped. Later: GitHub > Actions > PoE2: release > Run workflow."; return 0; }

  # Name the repo explicitly (from the origin URL): gh cannot pick one when there are several remotes.
  local repo; repo=$(git remote get-url "$ORIGIN" | sed -E 's#^(git@github\.com:|https://github\.com/)##; s#\.git$##')
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    local before run
    before=$(gh run list -R "$repo" --workflow poe2-release.yml --limit 1 --json databaseId --jq '.[0].databaseId // 0')
    gh workflow run poe2-release.yml -R "$repo" --ref main -f game_version="${GV:-}" -f release="${REL:-}" -f notes="${NOTES:-}"
    for _ in $(seq 1 15); do
      sleep 2
      run=$(gh run list -R "$repo" --workflow poe2-release.yml --limit 1 --json databaseId --jq '.[0].databaseId // 0')
      [ "$run" != "$before" ] && break
    done
    [ "$run" != "$before" ] || die "the release run did not start; start it on GitHub: Actions > PoE2: release"
    echo "Release run $run started, waiting (about 3 minutes)..."
    gh run watch "$run" -R "$repo" --exit-status >/dev/null || die "release run failed: gh run view $run -R $repo --log-failed"
    gh release view "$TAG" -R "$repo" >/dev/null || die "run finished but release $TAG not found"
    echo "Release $TAG is published."
  else
    echo "gh (GitHub CLI) not available or not logged in."
    echo "On GitHub: Actions > PoE2: release > Run workflow (branch main, the two version boxes empty)."
    [ -z "${NOTES:-}" ] || echo "Put this in the 'notes' box: $NOTES"
    ask "Is the release $TAG published now?" || { echo "Stopped before the README step."; return 0; }
  fi

  git fetch -q "$ORIGIN"; git checkout -q -B "$BRANCH" "$ORIGIN/$BRANCH"
  sed -i "s/(current: \`poe2-v[^\`]*\`)/(current: \`$TAG\`)/" README.md
  if git diff --quiet README.md; then
    echo "README already shows $TAG (or has no 'current:' line): nothing to change."
  else
    git commit -q -am "README: current release $TAG"
    git push "$ORIGIN" "$BRANCH"
    echo "README updated and pushed."
  fi
}

main() {
  local TARGET="" SKIP_BUILD=0 RELEASE_ONLY=0
  GV=""; REL=""; NOTES=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --tag) TARGET=${2:?--tag needs a value}; shift 2 ;;
      --skip-build) SKIP_BUILD=1; shift ;;
      --release-only) RELEASE_ONLY=1; shift ;;
      --game-version) GV=${2:?}; shift 2 ;;
      --release) REL=${2:?}; shift 2 ;;
      --notes) NOTES=${2:?--notes needs some text}; shift 2 ;;
      -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
      *) die "unknown option: $1" ;;
    esac
  done

  cd "$(git rev-parse --show-toplevel 2>/dev/null)" || die "run this inside your poe-trade-tessel-wayland clone"
  git diff --quiet && git diff --cached --quiet || die "uncommitted changes: commit or stash first"
  for c in git node npm python3; do command -v "$c" >/dev/null || die "$c is not installed"; done
  git remote get-url kvan7 >/dev/null 2>&1 || git remote add kvan7 https://github.com/Kvan7/Exiled-Exchange-2.git

  echo "== Fetching"
  git fetch -q "$ORIGIN" --tags
  git fetch -q kvan7 --tags
  TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
  for f in update-poe2.sh release-version.sh; do
    git show "$ORIGIN/main:scripts/$f" > "$TMP/$f" 2>/dev/null || die "scripts/$f is missing on $ORIGIN/main"
  done

  if [ "$RELEASE_ONLY" = 1 ]; then release_step; return 0; fi

  [ -n "$TARGET" ] || TARGET=$(git tag -l 'v[0-9]*' --sort=-v:refname | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | head -1)
  [ -n "$TARGET" ] || die "no Kvan7 release tag found"
  echo "Newest Kvan7 release: $TARGET"
  if git merge-base --is-ancestor "$TARGET" "$ORIGIN/$BRANCH"; then
    echo "$BRANCH already contains $TARGET. Nothing to update."
    echo "(To only publish a release: bash scripts/poe2-ship.sh --release-only)"
    return 0
  fi

  local SYNC="sync/poe2-$TARGET"
  echo; echo "== Merging $TARGET"
  if git ls-remote --exit-code --heads "$ORIGIN" "$SYNC" >/dev/null 2>&1; then
    echo "Using $SYNC, which the GitHub workflow already prepared."
    git checkout -q -B "$SYNC" "$ORIGIN/$SYNC"
  else
    bash "$TMP/update-poe2.sh" "$TARGET" || die "the merge stopped: fix what it printed, then run this again"
  fi

  if [ "$SKIP_BUILD" = 0 ]; then
    echo; echo "== Building the AppImage (a few minutes)"
    (cd renderer && npm install --no-audit --no-fund --silent && npm run build)
    (cd main && npm install --no-audit --no-fund --silent && npm run build && npx electron-builder build --linux --publish never)
    git checkout -q -- main/package-lock.json renderer/package-lock.json 2>/dev/null || true
    local APPIMAGE; APPIMAGE=$(ls -t main/dist/*.AppImage 2>/dev/null | head -1)
    [ -n "$APPIMAGE" ] || die "no AppImage found in main/dist"
    chmod +x "$APPIMAGE"
    echo; echo "Built: $APPIMAGE"
    if ask "Start it now to test? (Ctrl+C in this terminal stops it)"; then "$APPIMAGE" || true; fi
  else
    echo "Skipping the build. Test your own build of $SYNC."
  fi

  echo; echo "Check hotkeys, the overlay, click-through and a price check on Tessel."
  ask "Did it all work? Push to $BRANCH and release?" || { echo "Stopped. Nothing was pushed. Your merge is on branch $SYNC."; return 0; }

  git checkout -q -B "$BRANCH" "$ORIGIN/$BRANCH"
  git merge -q --ff-only "$SYNC" || die "$BRANCH has moved since the merge: run this script again"
  git push "$ORIGIN" "$BRANCH"
  git merge-base --is-ancestor "$TARGET" HEAD || die "pushed, but $TARGET is not in $BRANCH: check the history"
  echo "$BRANCH now contains $TARGET."

  release_step
  echo
  if ask "Done. Delete the merged branch $SYNC and its backup (here and on GitHub)?"; then
    git push "$ORIGIN" --delete "$SYNC" >/dev/null 2>&1 || true
    git branch -D "$SYNC" "backup/poe2-before-$TARGET" >/dev/null 2>&1 || true
    echo "Cleaned up."
  fi
}

main "$@"
exit $?
