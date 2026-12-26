#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 MixShell contributors (https://github.com/spyernet/mixshell)
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${BUILD_DIR:-$ROOT_DIR/build}"
BUILD_TYPE="${BUILD_TYPE:-Release}"
INSTALL_PREFIX="${INSTALL_PREFIX:-/}"
ENABLE_MODULES="${ENABLE_MODULES:-plugin;shell}"
VERSION="${VERSION:-1.0.0}"
DEPS_PREFIX="$BUILD_DIR/deps-prefix"

if ! command -v cmake >/dev/null 2>&1; then
    echo "Error: cmake is not installed." >&2
    exit 1
fi

GENERATOR=()
if command -v ninja >/dev/null 2>&1; then
    GENERATOR=(-G Ninja)
fi

CMAKE_PREFIX_ARGS=()
if [[ ";${ENABLE_MODULES};" == *";plugin;"* ]]; then
    # Build vendored m3shapes if present
    if [[ -d "$ROOT_DIR/plugin/3rdparty/m3shapes" ]]; then
        echo "==> Building vendored m3shapes"
        cmake -S "$ROOT_DIR/plugin/3rdparty/m3shapes" -B "$BUILD_DIR/m3shapes" \
            "${GENERATOR[@]}" \
            -DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
            -DCMAKE_INSTALL_PREFIX="$DEPS_PREFIX"
        cmake --build "$BUILD_DIR/m3shapes" --parallel
        cmake --install "$BUILD_DIR/m3shapes"
    fi

    # Build vendored caelestia-lib (using vendored m3colours) if present
    if [[ -d "$ROOT_DIR/plugin/3rdparty/caelestia-lib" ]]; then
        echo "==> Building vendored caelestia-lib"
        cmake -S "$ROOT_DIR/plugin/3rdparty/caelestia-lib" -B "$BUILD_DIR/caelestia-lib" \
            "${GENERATOR[@]}" \
            -DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
            -DCMAKE_INSTALL_PREFIX="$DEPS_PREFIX" \
            -DVERSION=1.0.0 \
            -DINSTALL_SUDOERS=OFF \
            -DFETCHCONTENT_SOURCE_DIR_M3COLOURS="$ROOT_DIR/plugin/3rdparty/m3colours"
        cmake --build "$BUILD_DIR/caelestia-lib" --parallel
        cmake --install "$BUILD_DIR/caelestia-lib"
    fi

    CMAKE_PREFIX_ARGS=(-DCMAKE_PREFIX_PATH="$DEPS_PREFIX")

    missing=()
    if command -v pkg-config >/dev/null 2>&1; then
        for pkg in libqalculate libpipewire-0.3 aubio; do
            pkg-config --exists "$pkg" || missing+=("$pkg")
        done
        if ! pkg-config --exists libcava && ! pkg-config --exists cava; then
            if [[ -f "$ROOT_DIR/plugin/3rdparty/libcava/cavacore.c" ]]; then
                pkg-config --exists fftw3 || missing+=("fftw3")
            else
                missing+=("libcava/cava")
            fi
        fi
    else
        missing+=("pkg-config")
    fi

    if [[ ${#missing[@]} -gt 0 ]]; then
        echo "Warning: missing pkg-config dependencies for plugin module: ${missing[*]}" >&2
    fi
fi

echo "==> Configuring MixShell ($BUILD_TYPE, v$VERSION) in $BUILD_DIR"
cmake -S "$ROOT_DIR" -B "$BUILD_DIR" \
    "${GENERATOR[@]}" \
    "${CMAKE_PREFIX_ARGS[@]}" \
    -DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
    -DCMAKE_INSTALL_PREFIX="$INSTALL_PREFIX" \
    -DENABLE_MODULES="$ENABLE_MODULES" \
    -DVERSION="$VERSION"

echo "==> Building MixShell"
cmake --build "$BUILD_DIR" --parallel

echo "==> Build complete"
echo "    Install with: sudo cmake --install \"$BUILD_DIR\""
