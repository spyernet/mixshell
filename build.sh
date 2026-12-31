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
MIX_PREFIX="$BUILD_DIR/mix-prefix"
DIST_OUT="${DIST_OUT:-$ROOT_DIR/dist/mix}"
DIST_STAGE="$BUILD_DIR/dist-stage"
PORTABLE_FLAGS="-O3 -mtune=generic -pipe -DNDEBUG"

if ! command -v cmake >/dev/null 2>&1; then
    echo "Error: cmake is not installed." >&2
    exit 1
fi

GENERATOR=()
if command -v ninja >/dev/null 2>&1; then
    GENERATOR=(-G Ninja)
fi

mkdir -p "$MIX_PREFIX" "$DEPS_PREFIX"

if [[ "${MIX_PACKAGE_ONLY:-0}" != "1" ]]; then

# 1. Build vendored Wayland (portable, high-performance flags, no docs/tests)
if [[ -d "$ROOT_DIR/third_party/wayland" ]] && command -v meson >/dev/null 2>&1; then
    echo "==> Building vendored Wayland (portable -O3 -mtune=generic)"
    if [[ ! -f "$BUILD_DIR/wayland/build.ninja" ]]; then
        meson setup "$BUILD_DIR/wayland" "$ROOT_DIR/third_party/wayland" \
            --prefix="$MIX_PREFIX" \
            --buildtype=release \
            -Ddocumentation=false \
            -Dtests=false \
            -Ddtd_validation=false \
            -Dc_args="$PORTABLE_FLAGS -fno-semantic-interposition" \
            -Dcpp_args="$PORTABLE_FLAGS -fno-semantic-interposition"
    fi
    meson compile -C "$BUILD_DIR/wayland"
    meson install -C "$BUILD_DIR/wayland"
fi

# 2. Build vendored muparser & hyprwire helpers (for Hyprland) if present
if [[ -d "$ROOT_DIR/third_party/muparser" ]]; then
    echo "==> Building vendored muparser"
    cmake -S "$ROOT_DIR/third_party/muparser" -B "$BUILD_DIR/muparser" \
        "${GENERATOR[@]}" \
        -DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
        -DCMAKE_INSTALL_PREFIX="$MIX_PREFIX" \
        -DENABLE_SAMPLES=OFF \
        -DCMAKE_CXX_FLAGS_RELEASE="$PORTABLE_FLAGS"
    cmake --build "$BUILD_DIR/muparser" --parallel 4
    cmake --install "$BUILD_DIR/muparser"
fi

if [[ -d "$ROOT_DIR/third_party/hyprwire" ]]; then
    echo "==> Building vendored hyprwire"
    PKG_CONFIG_PATH="$MIX_PREFIX/lib/pkgconfig:${PKG_CONFIG_PATH:-}" cmake -S "$ROOT_DIR/third_party/hyprwire" -B "$BUILD_DIR/hyprwire" \
        "${GENERATOR[@]}" \
        -DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
        -DCMAKE_INSTALL_PREFIX="$MIX_PREFIX" \
        -DCMAKE_PREFIX_PATH="$MIX_PREFIX" \
        -DCMAKE_CXX_FLAGS_RELEASE="$PORTABLE_FLAGS"
    cmake --build "$BUILD_DIR/hyprwire" --parallel 4
    cmake --install "$BUILD_DIR/hyprwire"
fi

# 3. Build vendored Hyprland when its system build deps are available
if [[ -d "$ROOT_DIR/third_party/hyprland" ]] && command -v pkg-config >/dev/null 2>&1; then
    hypr_missing=()
    for pkg in aquamarine hyprcursor hyprutils hyprgraphics hyprtoolkit hyprland-protocols muparser hyprwire; do
        PKG_CONFIG_PATH="$MIX_PREFIX/lib/pkgconfig:${PKG_CONFIG_PATH:-}" pkg-config --exists "$pkg" || hypr_missing+=("$pkg")
    done
    if [[ ${#hypr_missing[@]} -eq 0 ]]; then
        echo "==> Building vendored Hyprland (portable -O3 -mtune=generic)"
        PATH="$MIX_PREFIX/bin:$PATH" PKG_CONFIG_PATH="$MIX_PREFIX/lib/pkgconfig:${PKG_CONFIG_PATH:-}" cmake -S "$ROOT_DIR/third_party/hyprland" -B "$BUILD_DIR/hyprland" \
            "${GENERATOR[@]}" \
            -DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
            -DCMAKE_INSTALL_PREFIX="$MIX_PREFIX" \
            -DCMAKE_PREFIX_PATH="$MIX_PREFIX" \
            -DCMAKE_C_FLAGS_RELEASE="$PORTABLE_FLAGS" \
            -DCMAKE_CXX_FLAGS_RELEASE="$PORTABLE_FLAGS" \
            -DNO_UWSM=ON -DNO_HYPRPM=ON -DNO_XWAYLAND=OFF
        PATH="$MIX_PREFIX/bin:$PATH" cmake --build "$BUILD_DIR/hyprland" --parallel 4
        PATH="$MIX_PREFIX/bin:$PATH" cmake --install "$BUILD_DIR/hyprland"
    else
        echo "==> Skipping vendored Hyprland build (missing pkg-config deps: ${hypr_missing[*]})"
    fi
fi

CMAKE_PREFIX_ARGS=()
if [[ ";${ENABLE_MODULES};" == *";plugin;"* ]]; then
    # 3. Build vendored m3shapes
    if [[ -d "$ROOT_DIR/plugin/3rdparty/m3shapes" ]]; then
        echo "==> Building vendored m3shapes"
        cmake -S "$ROOT_DIR/plugin/3rdparty/m3shapes" -B "$BUILD_DIR/m3shapes" \
            "${GENERATOR[@]}" \
            -DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
            -DCMAKE_INSTALL_PREFIX="$DEPS_PREFIX" \
            -DCMAKE_CXX_FLAGS_RELEASE="$PORTABLE_FLAGS"
        cmake --build "$BUILD_DIR/m3shapes" --parallel
        cmake --install "$BUILD_DIR/m3shapes"
    fi

    # 4. Build vendored caelestia-lib (using vendored m3colours)
    if [[ -d "$ROOT_DIR/plugin/3rdparty/caelestia-lib" ]]; then
        echo "==> Building vendored caelestia-lib"
        cmake -S "$ROOT_DIR/plugin/3rdparty/caelestia-lib" -B "$BUILD_DIR/caelestia-lib" \
            "${GENERATOR[@]}" \
            -DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
            -DCMAKE_INSTALL_PREFIX="$DEPS_PREFIX" \
            -DVERSION="$VERSION" \
            -DINSTALL_SUDOERS=OFF \
            -DCMAKE_CXX_FLAGS_RELEASE="$PORTABLE_FLAGS" \
            -DFETCHCONTENT_SOURCE_DIR_M3COLOURS="$ROOT_DIR/plugin/3rdparty/mizen-m3colours"
        cmake --build "$BUILD_DIR/caelestia-lib" --parallel
        cmake --install "$BUILD_DIR/caelestia-lib"
    fi

    CMAKE_PREFIX_ARGS=(-DCMAKE_PREFIX_PATH="$DEPS_PREFIX;$MIX_PREFIX")
fi

# 5. Configure & build MixShell
echo "==> Configuring MixShell ($BUILD_TYPE, v$VERSION) in $BUILD_DIR"
cmake -S "$ROOT_DIR" -B "$BUILD_DIR" \
    "${GENERATOR[@]}" \
    "${CMAKE_PREFIX_ARGS[@]}" \
    -DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
    -DCMAKE_INSTALL_PREFIX="$INSTALL_PREFIX" \
    -DENABLE_MODULES="$ENABLE_MODULES" \
    -DVERSION="$VERSION" \
    -DCMAKE_CXX_FLAGS_RELEASE="$PORTABLE_FLAGS"

echo "==> Building MixShell"
cmake --build "$BUILD_DIR" --parallel

fi # MIX_PACKAGE_ONLY

# 6. Build portable 'mix' launcher binary and pack single standalone dist/mix
if [[ -f "$ROOT_DIR/launcher/mix.cpp" ]]; then
    echo "==> Building portable mix launcher binary"
    c++ -std=c++20 $PORTABLE_FLAGS -Wall -Wextra -o "$BUILD_DIR/mix" "$ROOT_DIR/launcher/mix.cpp"

    echo "==> Staging portable bundle in $DIST_STAGE"
    rm -rf "$DIST_STAGE"
    mkdir -p "$DIST_STAGE/bin" "$DIST_STAGE/lib" "$DIST_STAGE/qml" "$DIST_STAGE/config" "$DIST_STAGE/share/mixshell"

    cp -f "$BUILD_DIR/mix" "$DIST_STAGE/mix"
    chmod +x "$DIST_STAGE/mix"

    # Bundle Wayland/Hyprland binaries & libs
    [[ -d "$MIX_PREFIX/bin" ]] && cp -a "$MIX_PREFIX/bin/." "$DIST_STAGE/bin/"
    [[ -d "$MIX_PREFIX/lib" ]] && cp -a "$MIX_PREFIX/lib/"*.so* "$DIST_STAGE/lib/" 2>/dev/null || true
    [[ -d "$DEPS_PREFIX/lib" ]] && cp -a "$DEPS_PREFIX/lib/"*.so* "$DIST_STAGE/lib/" 2>/dev/null || true

    # Bundle mizenhost & mizencore (replaces qs/quickshell completely)
    MIZEN_HOST_SRC="${MIZEN_HOST_BIN:-$HOME/.local/bin/mizenhost}"
    [[ -x "$ROOT_DIR/../mizencore/mizenhost/build/mizenhost" ]] && MIZEN_HOST_SRC="$ROOT_DIR/../mizencore/mizenhost/build/mizenhost"
    [[ -x "$MIZEN_HOST_SRC" ]] && cp -f "$MIZEN_HOST_SRC" "$DIST_STAGE/bin/mizenhost" && chmod +x "$DIST_STAGE/bin/mizenhost"
    MIZEN_CORE_SRC="${MIZEN_CORE_BIN:-$HOME/.local/bin/mizencore}"
    [[ -x "$MIZEN_CORE_SRC" ]] && cp -f "$MIZEN_CORE_SRC" "$DIST_STAGE/bin/mizencore" && chmod +x "$DIST_STAGE/bin/mizencore"

    # Bundle MixShell QML modules & backing libraries (including deps-prefix QML plugins like M3Shapes & Caelestia.Ipc)
    [[ -d "$BUILD_DIR/qml" ]] && cp -a "$BUILD_DIR/qml/." "$DIST_STAGE/qml/"
    [[ -d "$DEPS_PREFIX/lib/qt6/qml" ]] && cp -a "$DEPS_PREFIX/lib/qt6/qml/." "$DIST_STAGE/qml/"
    find "$BUILD_DIR/plugin/src" -name "*.so" -exec cp -a {} "$DIST_STAGE/lib/" \; 2>/dev/null || true

    # Bundle optimized default Hyprland config
    [[ -f "$ROOT_DIR/config/mix-hyprland.conf" ]] && cp -f "$ROOT_DIR/config/mix-hyprland.conf" "$DIST_STAGE/config/mix-hyprland.conf"

    # Bundle QML shell sources
    for item in shell.qml components config daemons modules services utils assets i18n; do
        [[ -e "$ROOT_DIR/$item" ]] && cp -a "$ROOT_DIR/$item" "$DIST_STAGE/share/mixshell/"
    done

    # Collect license texts and generate THIRD_PARTY_NOTICES.md
    if [[ -x "$ROOT_DIR/scripts/collect-licenses.sh" ]]; then
        echo "==> Collecting licenses & THIRD_PARTY_NOTICES.md"
        "$ROOT_DIR/scripts/collect-licenses.sh" "$DIST_STAGE/licenses"
    elif [[ -f "$ROOT_DIR/scripts/collect-licenses.sh" ]]; then
        echo "==> Collecting licenses & THIRD_PARTY_NOTICES.md"
        bash "$ROOT_DIR/scripts/collect-licenses.sh" "$DIST_STAGE/licenses"
    fi

    # Compress staged bundle into a single self-extracting executable
    PAYLOAD_TMP="$BUILD_DIR/mix-payload.tar"
    if command -v zstd >/dev/null 2>&1; then
        COMPRESSOR="zstd"
        PAYLOAD_ARCHIVE="$PAYLOAD_TMP.zst"
        echo "==> Compressing bundle with zstd"
        tar -C "$DIST_STAGE" -cf - . | zstd -T0 -6 -f -q -o "$PAYLOAD_ARCHIVE"
    elif command -v gzip >/dev/null 2>&1; then
        COMPRESSOR="gzip"
        PAYLOAD_ARCHIVE="$PAYLOAD_TMP.gz"
        echo "==> Compressing bundle with gzip"
        tar -C "$DIST_STAGE" -cf - . | gzip -9 -c > "$PAYLOAD_ARCHIVE"
    else
        echo "Error: neither zstd nor gzip is installed." >&2
        exit 1
    fi

    PAYLOAD_HASH="$(sha256sum "$PAYLOAD_ARCHIVE" | cut -c1-16)"
    mkdir -p "$(dirname "$DIST_OUT")"
    rm -rf "$DIST_OUT"

    echo "==> Packing standalone executable $DIST_OUT (hash=$PAYLOAD_HASH, codec=$COMPRESSOR)"
    cat > "$DIST_OUT" <<EOF
#!/usr/bin/env bash
set -euo pipefail

MIX_BUNDLE_HASH="$PAYLOAD_HASH"
MIX_PAYLOAD_CODEC="$COMPRESSOR"
MIX_CACHE_ROOT="\${XDG_CACHE_HOME:-\$HOME/.cache}/mix"
MIX_CACHE_DIR="\$MIX_CACHE_ROOT/bundle-\$MIX_BUNDLE_HASH"

if [[ ! -f "\$MIX_CACHE_DIR/.mix-ready" ]]; then
    mkdir -p "\$MIX_CACHE_ROOT"
    TMP_DIR="\$(mktemp -d "\$MIX_CACHE_ROOT/.extract.XXXXXX")"
    trap 'rm -rf "\$TMP_DIR"' EXIT
    MARKER_LINE="\$(awk '/^__MIX_PAYLOAD_BEGIN__\$/{print NR + 1; exit}' "\$0")"
    if [[ -z "\$MARKER_LINE" ]]; then
        echo "mix: corrupted standalone binary (payload marker missing)." >&2
        exit 1
    fi
    if [[ "\$MIX_PAYLOAD_CODEC" == "zstd" ]]; then
        if ! command -v zstd >/dev/null 2>&1; then
            echo "mix: zstd is required to unpack this standalone binary." >&2
            exit 1
        fi
        tail -n +"\$MARKER_LINE" "\$0" | zstd -dc | tar -C "\$TMP_DIR" -xf -
    else
        tail -n +"\$MARKER_LINE" "\$0" | gzip -dc | tar -C "\$TMP_DIR" -xf -
    fi
    touch "\$TMP_DIR/.mix-ready"
    if [[ ! -d "\$MIX_CACHE_DIR" ]]; then
        mv "\$TMP_DIR" "\$MIX_CACHE_DIR"
    fi
    trap - EXIT
fi

exec "\$MIX_CACHE_DIR/mix" "\$@"
__MIX_PAYLOAD_BEGIN__
EOF
    cat "$PAYLOAD_ARCHIVE" >> "$DIST_OUT"
    chmod +x "$DIST_OUT"
    rm -f "$PAYLOAD_ARCHIVE"
fi

echo "==> Build complete"
echo "    Standalone binary: $DIST_OUT"
echo "    Run with:          $DIST_OUT"
echo "    Install shell:     sudo cmake --install \"$BUILD_DIR\""
