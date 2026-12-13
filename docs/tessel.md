# Exiled Exchange 2 on Tessel DE

This branch (`poe2-tessel`) runs [Exiled Exchange 2](https://github.com/Kvan7/Exiled-Exchange-2)
(EE2) on [Tessel DE](https://github.com/GloriousEggroll/tessel-desktop) (compositor
`tessel-wc`, a labwc fork) with Path of Exile 2 under Steam/Proton.

It is based on the stable EE2 release (v0.16.3) and follows Kvan7's `master`
branch. It is Tessel only: KDE Wayland support lives on the `poe2-kde-wayland`
branch.

Tested on Nobara 44 with Tessel, PoE2 through XWayland, a 2560x1440 monitor plus
a second one.

## What works

- Price check hotkey (hold to show, closes when the hold key is released)
- Locked price check and the Shift+Space overlay (clickable); Esc or Shift+Space closes it
- Overlay aligned on top of the game, click-through while idle, game refocused when it closes
- Tray only (no taskbar entry); settings and hotkeys persist (AppImage)

## Requirements

- `wlrctl` (finds the game window and its focus)
- `wl-clipboard` (`wl-paste`, `wl-copy`)
- `ydotool` with `ydotoold` running, for example as a user service (sends Ctrl+C to the game)
- your user in the `input` group; global hotkeys are read from `/dev/input`
  (`sudo usermod -aG input $USER`, then log out and back in)

## Install

1. Get the AppImage from the [Releases](https://github.com/rmCS2/poe-trade-tessel-wayland/releases)
   page (`poe2-v0.5.5-0.1` or newer). Builds of the latest commit are also on the GitHub
   **Actions** tab (latest "Build AppImage" run, under Artifacts).
2. `chmod +x "Exiled-Exchange-2-Tessel-*.AppImage"` and run it. If it complains about
   `libfuse`, run it with `--appimage-extract-and-run`.
3. Add the window rule below, then start PoE2.

Settings are saved in `~/.config/exiled-exchange-2/apt-data/config.json`.

### Build from source

```
cd renderer && npm install && npm run build
cd ../main && npm install && npm run build
npx electron-builder build --linux AppImage --publish never
```

For development, run `npm run dev` in `renderer/` and in `main/`. Dev mode does
not save settings.

## Window rule (required)

Wayland apps cannot place or stack their own windows, so tessel-wc has to do it.
Add this inside `<labwc_config>` in `~/.config/tessel-wc/rc.xml`, then run
`tessel-wc --reconfigure`:

```xml
<windowRules>
  <windowRule identifier="exiled-exchange-2" matchOnce="true"
              serverDecoration="no" skipTaskbar="yes"
              skipWindowSwitcher="yes" fixedPosition="yes">
    <action name="MoveTo" x="0" y="0"/>
    <action name="ResizeTo" width="2560" height="1440"/>
    <action name="ToggleAlwaysOnTop"/>
  </windowRule>
</windowRules>
```

Change `x`, `y`, `width` and `height` to the monitor PoE2 runs on. Merge the
`<windowRule>` into an existing `<windowRules>` block if you have one. The
overlay's app-id is `exiled-exchange-2`. `skipTaskbar` also hides it from
`wlrctl toplevel list`; EE2 only looks for the game window, so that is fine.

## Keep hotkeys out of the game (optional)

EE2 reads hotkeys from `/dev/input`, so the game gets them too. If a hotkey uses a
key the game acts on (`D` when you move with WASD), the game reacts as well: the
character steps and an open stash or merchant tab closes.

Let tessel-wc swallow the chord. EE2 still sees it, because it reads the devices
directly, but the game does not. Inside `<keyboard>` in
`~/.config/tessel-wc/rc.xml`, add one `<keybind>` per hotkey that contains a key
the game uses:

```xml
<keyboard>
  <default />
  <keybind key="C-d">
    <action name="Execute" command="true"/>
  </keybind>
  <keybind key="C-A-d">
    <action name="Execute" command="true"/>
  </keybind>
</keyboard>
```

Then run `tessel-wc --reconfigure`. Key names: `S` = Shift, `C` = Ctrl, `A` = Alt,
`W` = Super, then the key in lowercase, so `Ctrl + D` is `C-d` and
`Ctrl + Alt + D` is `C-A-d`. Keep `<default />` in the block, or labwc drops all
of its default keybinds. The bound chord must match the hotkey in the EE2
settings.

- **Keybinds are global.** `C-d` stops working in every other app too (terminal
  end-of-file, browser bookmark). To avoid that, give the hotkey in EE2 a chord
  you do not use elsewhere, such as `Ctrl + Alt + G`, and bind that one instead.
- **Check it without the game:** run `wev`, focus its window and press the chord.
  It should show Control being pressed but no `d`.
- The modifier keys themselves (Ctrl, Alt) still reach the game. Only the final
  key of the chord is swallowed.

## Known limitations

- **Hotkeys are not blocked.** They are read passively, so the game also receives
  them. Pick hotkeys that are not bound in PoE2 (with WASD movement, the default
  Ctrl+D moves the character), or have tessel-wc swallow them, see
  [Keep hotkeys out of the game](#keep-hotkeys-out-of-the-game-optional).
- **Popup position.** The price check docks beside the inventory (right) or stash
  (left) panel, chosen by which half of the screen the cursor is in. Tessel gives
  no way to read the cursor, so EE2 assumes the inventory side
  (`EE2_POPUP_SIDE=left` for the stash side). Turn off the price check setting
  "show cursor", because its circle marks that assumed spot.
- The overlay covers the primary display; the game's own position is not read.
- OCR/screenshots are not supported on Wayland.
- Releasing the hold key closes the popup. Moving the mouse into it with the hold
  key held (stock behaviour) is not available.
- The UI is about 9% smaller than it was before the scale fix (see below); raise
  the font size in the settings (about 17 instead of 16) if you want it bigger.

## Troubleshooting

| Problem | Check |
| --- | --- |
| Hotkeys do nothing | In the terminal, look for `[EvdevHotkeys] reading /dev/input/...`. A "no permission" message means you are not in the `input` group. |
| Price check shows nothing, or the item text is wrong | `ydotoold` must be running and `wl-paste` installed. Run with `EE2_DEBUG=1` and look for `copy-item: clipboard N chars`. |
| EE2 in the taskbar, overlay misplaced | The window rule is missing or not loaded (`tessel-wc --reconfigure`). |
| Can't click the game | The overlay is capturing the mouse. Press Shift+Space twice. Electron below 43 does not support click-through on Wayland. |
| Overlay never appears | `wlrctl` is missing, or the game's app-id is not `steam_app_2694490` (set `EE2_POE_APP_ID`). |

## Environment variables

- `EE2_DEBUG=1` prints verbose hotkey, focus and overlay logs.
- `EE2_POPUP_SIDE=left|right` side the price check docks to (default right).
- `EE2_POE_APP_ID` overrides the game's app-id (default `steam_app_2694490`).
- `EE2_WAYLAND_BACKEND=labwc|none` overrides desktop detection.
- `EE2_SEPARATE_PROCESSES=1` runs the GPU and network services as separate
  processes again (EE2 merges them into the main process to save memory).
- `EE2_GPU=1` (experimental) turns hardware rendering on; check for flicker or a
  missing overlay first.

## Updating from upstream

Merge Kvan7's stable branch, not `dev`:

```
git remote -v | grep upstream || git remote add upstream https://github.com/Kvan7/Exiled-Exchange-2.git
git fetch upstream --tags
git log --oneline HEAD..upstream/master    # empty = nothing new
git merge upstream/master
```

Where conflicts can appear:

- `main/package.json`, `main/package-lock.json`, `renderer/package-lock.json`: keep our
  `electron` (43.x) and its `allowScripts` entry, take upstream's for the rest, then
  run `npm install` in `main/` to rebuild the lockfile.
- `main/electron-builder.yml`: keep our `appImage` block.
- `main/src/` files we edit (`Shortcuts.ts`, `GameWindow.ts` and `OverlayWindow.ts`
  most likely; also `main.ts`, `AppUpdater.ts`, `HostClipboard.ts`, `text-box.ts`,
  `WidgetAreaTracker.ts`): keep both sides' changes.

## Notes for developers

- `main/src/windowing/LabwcTracker.ts`: game focus/presence by polling `wlrctl`,
  hotkeys via `shortcuts/EvdevHotkeys.ts`, `focusGame()` via `wlrctl toplevel focus`.
- `main/src/windowing/CompositorTracker.ts`: backend interface and factory.
- Electron is pinned to 43.x: `setIgnoreMouseEvents` (click-through) does nothing on
  Wayland in Electron 40.
- Chromium otherwise takes the session's font DPI (1.09375 here) as its scale factor
  and draws the overlay about 9% too large, so EE2 forces a scale factor of 1.
- The AppImage is not forced to X11 (`--ozone-platform=x11` was removed).
