# Updating the PoE2 build from Kvan7

The branch `poe2-tessel` is Kvan7's Exiled Exchange 2 plus our Tessel changes.
Release names look like `poe2-v1.0-0.3`: PoE2 game version, then our release number.

## Option 1: one script (on your PC)

```
cd ~/poe-trade-tessel-wayland
bash scripts/poe2-ship.sh
```

It merges Kvan7's newest release, builds the AppImage and offers to start it. After
you test it, it asks before it pushes `poe2-tessel`, starts the release and updates the
README line. Options: `--tag vX.Y.Z`, `--skip-build`, `--release-only`,
`--game-version 1.0`, `--release 0.4`.

## Option 2: GitHub does the work

1. **Actions > PoE2: check for Kvan7 update** runs every 6 hours (or run it by hand,
   branch `main`). On a new Kvan7 release it opens a pull request and builds a test AppImage.
2. Download the test AppImage (run page > Artifacts) and test it on Tessel: hotkeys,
   overlay, click-through, a price check.
3. Merge the pull request with **Create a merge commit** (never squash or rebase).
4. **Actions > PoE2: release > Run workflow** (branch `main`, boxes empty).
5. Set `(current: ...)` in the README to the new tag.

## If the merge stops

The workflow opens an issue, and the script prints the same list. Fix the files it names
on your PC with `bash scripts/update-poe2.sh vX.Y.Z`, then `git add` and `git commit`.
Keep our Tessel lines and Kvan7's new code. Never keep the "force X11" AppRun patch.

## If something is wrong after a release

`poe2-tessel` has a backup branch from before each update (`backup/poe2-before-<tag>`).
The release names stay as published; fix forward with a new release (`--release 0.4`).
