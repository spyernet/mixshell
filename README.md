<h1 align="center">MixShell</h1>

<p align="center">
  Free, open-source desktop shell for Wayland/Hyprland (GPL-3.0), based on <strong>caelestia-shell</strong>.
</p>

## Licensing Overview (Important)

MixShell is **free and open source**, while several optional companion components in the broader Mizen OS stack are **proprietary**. They run as **separate OS processes** communicating over IPC/subprocesses rather than being linked into MixShell.

### 1. Open-Source Components (Free to Redistribute)
- **MixShell (`this repository`):** Licensed under **GPL-3.0** (`LICENSE`). You may freely use, inspect, modify, and redistribute MixShell under the terms of the GNU General Public License v3.0 (preserving copyright notices and providing Corresponding Source as required by GPL-3.0).
- **Upstream attribution:** Based on [`caelestia-dots/shell`](https://github.com/caelestia-dots/shell) (GPL-3.0). See [`NOTICE.md`](NOTICE.md) for retained compatibility identifiers (`Caelestia.*`, `caelestia::`).
- **Vendored open-source libraries (`plugin/3rdparty/`):**
  - `caelestia-lib` — GPL-3.0 (`caelestia-dots/lib`)
  - `mizen-m3colours` — Apache-2.0 (clean-room C++20 Material 3 colour utilities)
  - `m3shapes` — Apache-2.0 (`soramanew/m3shapes`)
  - `libcava` — MIT (`LukashonakV/cava`)
  - `rgbcx` — Permissive / Apache-2.0 (`bc7e.ispc`) / LodePNG
- **Bundled font:** `assets/google-sans-flex/` — SIL Open Font License 1.1.
- **`Mizen Autopilot` backend (`openskydive/bridge`):** Apache-2.0 (separate Python subprocess).

Full texts and the consolidated inventory are in [`licenses/THIRD_PARTY_NOTICES.md`](licenses/THIRD_PARTY_NOTICES.md).

### 2. Proprietary Mizen Stack & Components (No Redistribution)
The following Mizen OS components are **not** included under MixShell's GPL-3.0 license and remain **proprietary and confidential (`LicenseRef-Proprietary`, All Rights Reserved)**:

- `mizencore` (Rust desktop IPC daemon)
- `mizenhost` (clean-room Qt6/LayerShellQt QML host)
- `MizenGo`, `MizenBar`, `MixLock`, `Mizen Music`, `MizenCenter`, `Mizen Start`
- `MizenAutopilot.qml` (the `Mizen Autopilot` UI; its separate `openskydive/bridge` backend is Apache-2.0)

> **Proprietary Restriction Notice:** Unauthorized copying, modification, reverse engineering (where prohibited by law), public display, or redistribution of any proprietary Mizen component, binary, UI file, or branding asset—whether standalone or bundled—is **strictly prohibited** without prior written permission from Mizen and may result in civil liability and legal action.
>
> **GPL-3.0 Clarification:** These restrictions apply **only** to Mizen's proprietary components and trademarks—**not** to MixShell itself or any GPL-3.0, Apache-2.0, MIT, BSD, or OFL component listed above, all of which remain freely redistributable under their respective open-source licenses.

## Dependencies

See [`DEPENDENCIES.md`](DEPENDENCIES.md) for the full list of vendored libraries, build dependencies, and runtime dependencies.

Key system requirements:
- **Compositor:** Hyprland (Wayland)
- **Build:** `cmake >= 3.19`, `ninja`, `qt6-shadertools`, C++20 compiler
- **Qt6 (`>= 6.10`):** `Core`, `Qml`, `Gui`, `Quick`, `QuickControls2`, `Concurrent`, `Sql`, `Network`, `DBus`, `Multimedia`
- **Plugin libs:** `libqalculate`, `libpipewire-0.3`, `aubio`, `fftw3` (for vendored `libcava`), optional `lm_sensors`
- **Runtime tools:** `NetworkManager` (`nmcli`), `UPower` / `power-profiles-daemon`, `brightnessctl` / `ddcutil`

## Building & Packaging

### Full build + standalone bundle (`dist/mix`)
```sh
./build.sh
```
This builds vendored dependencies (`m3shapes`, `caelestia-lib` with clean-room `mizen-m3colours`), compiles MixShell, collects license notices into `licenses/`, and packs `dist/mix`.

### Shell-only build (no C++ plugin build)
```sh
ENABLE_MODULES=shell ./build.sh
```

### Repackage without rebuilding C++ targets
```sh
MIX_PACKAGE_ONLY=1 ./build.sh
```

### Run MixShell
```sh
~/.local/bin/mix --shell-only
```

## License Verification & Compliance Gate

Run the automated check before releasing or pushing builds:
```sh
./scripts/check-licenses.sh
```
This verifies:
- `plugin/3rdparty/mizen-m3colours/LICENSE` (Apache-2.0) is present
- `mizencore/Cargo.toml` has no unexpected external crates
- `mizencore/ui/*.qml` carry proprietary headers and contain zero `Caelestia` / `qs.*` imports
- Refreshes `licenses/` and `licenses/THIRD_PARTY_NOTICES.md` via `./scripts/collect-licenses.sh`

## Credits

- Upstream shell: [`caelestia-dots/shell`](https://github.com/caelestia-dots/shell) (GPL-3.0)
- Wayland / Hyprland: [`Hyprland`](https://hypr.land)
- Detailed attributions: [`NOTICE.md`](NOTICE.md) and [`licenses/THIRD_PARTY_NOTICES.md`](licenses/THIRD_PARTY_NOTICES.md)
