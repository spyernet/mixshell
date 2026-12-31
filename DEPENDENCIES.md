# MixShell Dependencies

This file documents the vendored source dependencies integrated into `plugin/3rdparty/` and the remaining system build/runtime dependencies.

## Vendored Source Dependencies (Included in `plugin/3rdparty/`)

- **`plugin/3rdparty/caelestia-lib`** (`caelestia-dots/lib`, 13 MB) — provides `caelestia` CMake package (`config`, `ipc`, `media`, `packages`, `record`, `scheme`, `screenshot`, `theme`, `utils`, `wallpaper`). Requires `qt6-base`, `ffmpeg`, `wayland`, `wayland-protocols >= 1.37` (and optional `libalpm`).
- **`plugin/3rdparty/mizen-m3colours`** (Apache-2.0, clean-room) — header-only C++20 Material 3 colour quantisation and scheme generation used by `caelestia-lib` (replaces the unverified `soramanew/m3colours` snapshot).
- **`plugin/3rdparty/m3shapes`** (`soramanew/m3shapes`, 596 KB) — Qt6/QML Material 3 shapes module (`M3Shapes`).
- **`plugin/3rdparty/libcava`** (`LukashonakV/cava`, MIT) — `cavacore` FFT audio visualiser library used as an automatic fallback when system `libcava`/`cava` is not installed (requires system `fftw3`).
- **`plugin/3rdparty/rgbcx`** — BC3 texture encoder used by the multimedia KTX image cache.

## System Build & Plugin Dependencies (`plugin/CMakeLists.txt`)

- **Qt6** (`>= 6.10`): `ShaderTools`, `Core`, `Qml`, `Gui`, `Quick`, `QuickControls2`, `Concurrent`, `Sql`, `Network`, `DBus`, `Multimedia`
- **CMake** (`>= 3.19`) and **Ninja** (recommended)
- **libqalculate** (`libqalculate/qalculate.h`) — used by `plugin/src/Caelestia/qalculator.cpp`
- **libpipewire-0.3** — audio graph integration
- **aubio** (`aubio/aubio.h`) — beat tracking in `plugin/src/Caelestia/Services/beattracker.{hpp,cpp}`
- **fftw3** — required by the vendored `libcava` fallback (not needed if system `libcava`/`cava` is installed)
- **lm_sensors** — optional hardware temperature sensors via `plugin/cmake/sensorslib.cmake`

## Runtime Dependencies

- **mizencore** + **mizenhost** (clean-room Qt6/QML Wayland layer-shell host)
- **Hyprland** compositor
- **NetworkManager** (`nmcli`)
- **UPower** / **power-profiles-daemon**
- **brightnessctl** / **ddcutil**
- **Fonts**: `GoogleSansFlex` (bundled in `assets/google-sans-flex/`), Material Symbols Rounded, Rubik, CaskaydiaCove Nerd Font

## Shell-Only Build (No C++ Plugin Dependencies)

```sh
ENABLE_MODULES=shell ./build.sh
```

## License Collection & Compliance Gate

- `scripts/collect-licenses.sh [OUT_DIR]` collects license texts for `mixshell`, vendored dependencies, `mizencore`/`mizenhost` (plus dynamically linked Qt6/LayerShellQt LGPL-3.0 notices and `hyprland-focus-grab-v1` BSD-3-Clause), and `openskydive`, and generates `THIRD_PARTY_NOTICES.md`. Called automatically by `build.sh`.
- `scripts/check-licenses.sh` verifies `mizen-m3colours/LICENSE`, checks `mizencore/Cargo.toml` for unexpected crates, checks `mizencore/ui/*.qml` headers and zero `Caelestia`/`qs.*` imports, and refreshes `licenses/`.
