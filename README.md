# ![Perfect Jewelers Orb](./renderer/public/images/jeweler.png) Exiled Exchange 2 (Tessel DE)

Fork of [Exiled Exchange 2](https://github.com/Kvan7/Exiled-Exchange-2) that runs on Linux with the [Tessel DE](https://github.com/GloriousEggroll/tessel-desktop) Wayland desktop. It is a price checking overlay for **Path of Exile 2** running through Steam/Proton.

This branch (`poe2-tessel`) follows the stable `master` releases of Exiled Exchange 2 and only adds Wayland/Tessel support. Tested on Nobara 44 with Tessel.

## Getting started

1. Download the AppImage from the [latest `poe2-v` release](https://github.com/rmCS2/poe-trade-tessel-wayland/releases) (current: `poe2-v1.0-0.3`).
2. Install the requirements and add the window rule to your Tessel config.
3. Start Path of Exile 2 from Steam.

Requirements, the window rule, known limitations and troubleshooting are all in **[docs/tessel.md](./docs/tessel.md)**.

The other branches of this repository:

- `poe1-tessel`: Awakened PoE Trade for Path of Exile 1 on Tessel
- `poe2-kde-wayland`: Exiled Exchange 2 for Path of Exile 2 on KDE Wayland

> The upstream installer and download page (Windows) are not for this fork. Use the AppImage from this repository.

## Using Exiled Exchange 2

The overlay itself works like upstream, so the [upstream FAQ](https://kvan7.github.io/Exiled-Exchange-2/faq) and docs apply. Wayland-specific differences are listed under "Known limitations" in [docs/tessel.md](./docs/tessel.md).

## Rendering

The overlay uses software rendering. On Tessel, the overlay window is now created
at the size of the primary display instead of 800x600, which fixes a dark, shadowed
square that could appear over the game.

The Tessel window rule is still required (see [docs/tessel.md](./docs/tessel.md)).

## Tool showcase

| Gem | Rare | Unique |
| --- | --- | --- |
| ![Gem Check](./docs/reference-images/GemCheck.png) | ![Rare Check](./docs/reference-images/RareCheck.png) | ![Unique Check](./docs/reference-images/UniqueCheck.png) |

## Development

See [DEVELOPING.md](./DEVELOPING.md) and the build steps in [docs/tessel.md](./docs/tessel.md#build-from-source).

## Acknowledgments

- [Kvan7/Exiled-Exchange-2](https://github.com/Kvan7/Exiled-Exchange-2), the app this is forked from
- [SnosMe/awakened-poe-trade](https://github.com/SnosMe/awakened-poe-trade), which Exiled Exchange 2 is forked from
- [GloriousEggroll/tessel-desktop](https://github.com/GloriousEggroll/tessel-desktop)
- [libuiohook](https://github.com/kwhat/libuiohook)
- [RePoE](https://github.com/brather1ng/RePoE)
- [poeprices.info](https://www.poeprices.info/)
- [poe.ninja](https://poe.ninja/)
