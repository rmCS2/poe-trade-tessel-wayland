#!/usr/bin/env bash
# Merge a Kvan7/Exiled-Exchange-2 release into poe2-tessel on a throwaway branch,
# keeping the Tessel changes. Nothing is pushed and poe2-tessel is not touched.
#
#   scripts/update-poe2.sh v0.16.5
#
# Needs remotes: origin (your fork) and kvan7 (Kvan7/Exiled-Exchange-2).
set -euo pipefail

TARGET=${1:?usage: update-poe2.sh <kvan7 tag or branch, e.g. v0.16.5>}
BRANCH=poe2-tessel
NEW="sync/poe2-$TARGET"
BACKUP="backup/poe2-before-$TARGET"
HOOKS='IS_LABWC_WAYLAND\|IS_WAYLAND_HOST\|createCompositorTracker\|tapKey'

if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "Uncommitted changes: commit or stash first." >&2; exit 1
fi

git fetch -q origin
git fetch -q kvan7 --tags
git rev-parse -q --verify "$TARGET^{commit}" >/dev/null || { echo "Unknown tag/branch: $TARGET" >&2; exit 1; }

git branch -f "$BACKUP" "origin/$BRANCH"
git checkout -q -B "$NEW" "origin/$BRANCH"
echo "Backup of your branch: $BACKUP"

if git merge --no-commit --no-ff "$TARGET" >/tmp/merge.log 2>&1; then
  echo "Merge had no conflicts."
else
  echo "Conflicts in: $(git diff --name-only --diff-filter=U | tr '\n' ' ')"
fi
conflicted() { git diff --name-only --diff-filter=U | grep -qx "$1"; }

# README: keep ours (Tessel README); upstream's is the Windows/badge page.
if conflicted README.md; then git checkout --ours README.md; git add README.md; fi

# electron-builder.yml: keep both sides, but drop the AppRun test that insists on x11.
if conflicted main/electron-builder.yml; then
  python3 - <<'PY'
import re
p='main/electron-builder.yml'; s=open(p).read()
def fix(m):
    ours, theirs = m.group(1), m.group(2)
    return ours + theirs
s=re.sub(r'<<<<<<< [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n', fix, s, flags=re.S)
open(p,'w').write(s)
PY
  git add main/electron-builder.yml
fi
sed -i '/^artifactBuildCompleted:.*apprun-patch/d' main/electron-builder.yml
git add main/electron-builder.yml

# package.json: take upstream's, then re-apply the Tessel differences.
if conflicted main/package.json; then
  git show "$TARGET:main/package.json" > main/package.json
  node - <<'JS'
const fs = require('fs'); const p = 'main/package.json';
const pkg = JSON.parse(fs.readFileSync(p, 'utf8'));
const ELECTRON = '43.9.1';
pkg.devDependencies = pkg.devDependencies || {};
// lint/tool packages live in devDependencies here (upstream lists some as optional)
Object.assign(pkg.devDependencies, pkg.optionalDependencies || {});
delete pkg.optionalDependencies;
pkg.devDependencies.electron = '^' + ELECTRON;
pkg.devDependencies = Object.fromEntries(Object.entries(pkg.devDependencies).sort(([a],[b]) => a.localeCompare(b)));
if (pkg.allowScripts) {
  for (const k of Object.keys(pkg.allowScripts)) if (/^electron@\d/.test(k)) delete pkg.allowScripts[k];
  pkg.allowScripts['electron@' + ELECTRON] = true;
}
fs.writeFileSync(p, JSON.stringify(pkg, null, 2) + '\n');
JS
  git checkout --theirs main/package-lock.json   # upstream's lock; regenerated below
  (cd main && npm install --package-lock-only --ignore-scripts --no-audit --no-fund --silent)
  git add main/package.json main/package-lock.json
fi
if conflicted main/package-lock.json; then
  git checkout --theirs main/package-lock.json
  (cd main && npm install --package-lock-only --ignore-scripts --no-audit --no-fund --silent)
  git add main/package-lock.json
fi

# Never ship upstream's "force X11" AppRun patch: this fork runs native Wayland.
git rm -q -f --ignore-unmatch main/build/app-builder-lib+*.patch main/build/apprun-patch.test.mjs

left=$(git diff --name-only --diff-filter=U || true)
if [ -n "$left" ]; then
  echo; echo "Conflicts I do not know how to resolve (fix, git add, git commit):"; echo "$left"; exit 2
fi

git commit -q -m "Merge $TARGET into $BRANCH"
echo; echo "Merged $TARGET on branch $NEW."

echo; echo "== Checks"
before=$(git grep -c "$HOOKS" "$BACKUP" -- main/src | sed "s#^$BACKUP:##" | sort)
after=$(git grep -c "$HOOKS" HEAD -- main/src | sed 's#^HEAD:##' | sort)
if [ "$before" = "$after" ]; then echo "Wayland hooks: same counts as before ($(echo "$after" | wc -l) files)"; else
  echo "Wayland hooks DIFFER:"; diff <(echo "$before") <(echo "$after") || true; fi
if git grep -n "ozone-platform" -- main/build main/electron-builder.yml main/package.json main/src >/tmp/ozone.txt; then
  echo "WARNING: 'ozone-platform' still referenced (check it is not forcing x11 for the AppImage):"; cat /tmp/ozone.txt; fi
echo "== Typecheck (main)"
TSC_OK=1
(cd main && npm ci --ignore-scripts --no-audit --no-fund --silent && npx tsc --noEmit && echo "tsc: OK") || { TSC_OK=0; echo "tsc FAILED: see output above"; }

echo; echo "Next: build the AppImage, test on Tessel. If good:"
echo "  git checkout $BRANCH && git merge --ff-only $NEW && git push origin $BRANCH"
# exit codes: 0 ok, 2 unresolved conflicts, 3 merged but typecheck failed
[ "$TSC_OK" = 1 ] || exit 3
