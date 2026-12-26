# MixShell Dependencies

This file documents the vendored source dependencies integrated into `plugin/3rdparty/` and the remaining system build/runtime dependencies.

## Vendored Source Dependencies (Included in `plugin/3rdparty/`)

- **`plugin/3rdparty/caelestia-lib`** (`caelestia-dots/lib`, 13 MB) — provides `caelestia` CMake package (`config`, `ipc`, `media`, `packages`, `record`, `scheme`, `screenshot`, `theme`, `utils`, `wallpaper`). Requires `qt6-base`, `ffmpeg`, `wayland`, `wayland-protocols >= 1.37` (and optional `libalpm`).
- **`plugin/3rdparty/m3colours`** (`soramanew/m3colours`, 1.2 MB) — C++ Material 3 colour quantisation and scheme generation used by `caelestia-lib`.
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

- **Quickshell** (`qs` / `quickshell-git`)
- **Hyprland** compositor
- **NetworkManager** (`nmcli`)
- **UPower** / **power-profiles-daemon**
- **brightnessctl** / **ddcutil**
- **Fonts**: `GoogleSansFlex` (bundled in `assets/google-sans-flex/`), Material Symbols Rounded, Rubik, CaskaydiaCove Nerd Font

## Shell-Only Build (No C++ Plugin Dependencies)

```sh
ENABLE_MODULES=shell ./build.sh
```
