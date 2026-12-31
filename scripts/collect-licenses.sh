#!/usr/bin/env bash
# Collects license texts and generates THIRD_PARTY_NOTICES.md into a target licenses/ directory.
# Usage: collect-licenses.sh [OUT_DIR]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
APPS_DIR="$(cd "$ROOT_DIR/.." && pwd)"
OUT_DIR="${1:-$ROOT_DIR/licenses}"

mkdir -p "$OUT_DIR"

copy_lic() {
    local src="$1"
    local dst_name="$2"
    if [[ -f "$src" ]]; then
        cp -f "$src" "$OUT_DIR/$dst_name"
        return 0
    fi
    return 1
}

# First-party & MixShell components
copy_lic "$ROOT_DIR/LICENSE" "mixshell.GPL-3.0.txt" || true
copy_lic "$ROOT_DIR/NOTICE.md" "mixshell.NOTICE.md" || true

# Vendored third-party libraries inside mixshell
copy_lic "$ROOT_DIR/plugin/3rdparty/caelestia-lib/LICENSE" "caelestia-lib.GPL-3.0.txt" || true
copy_lic "$ROOT_DIR/plugin/3rdparty/m3shapes/LICENSE" "m3shapes.Apache-2.0.txt" || true
copy_lic "$ROOT_DIR/plugin/3rdparty/libcava/LICENSE" "libcava.MIT.txt" || true
copy_lic "$ROOT_DIR/plugin/3rdparty/rgbcx/LICENSE" "rgbcx.LICENSE.txt" || true
copy_lic "$ROOT_DIR/assets/google-sans-flex/LICENSE" "google-sans-flex.OFL-1.1.txt" || true

# Separate-process companion apps (when present alongside mixshell)
copy_lic "$APPS_DIR/mizencore/LICENSE" "mizencore.Proprietary.txt" || true
copy_lic "$APPS_DIR/openskydive/LICENSE" "openskydive.Apache-2.0.txt" || true

# System LGPL-3.0 / GPL-3.0 texts for dynamically linked Qt6 / LayerShellQt (if present)
copy_lic "/usr/share/licenses/qt6-base/LGPL-3.0-only.txt" "Qt6-LayerShellQt.LGPL-3.0-only.txt" || true
copy_lic "/usr/share/licenses/qt6-base/GPL-3.0-only.txt" "Qt6-LayerShellQt.GPL-3.0-only.txt" || true

# Extract BSD-3-Clause notice from hyprland-focus-grab-v1.xml if present
PROTO_XML="/usr/share/hyprland-protocols/protocols/hyprland-focus-grab-v1.xml"
if [[ -f "$PROTO_XML" ]]; then
    awk '/<copyright>/{flag=1; next} /<\/copyright>/{flag=0} flag{print}' "$PROTO_XML" \
        > "$OUT_DIR/hyprland-focus-grab-v1.BSD-3-Clause.txt"
fi

# Clean-room Apache-2.0 mizen-m3colours replacement
if [[ -f "$ROOT_DIR/plugin/3rdparty/mizen-m3colours/LICENSE" ]]; then
    cp -f "$ROOT_DIR/plugin/3rdparty/mizen-m3colours/LICENSE" "$OUT_DIR/mizen-m3colours.Apache-2.0.txt"
    M3C_STATUS="Clean-room Apache-2.0 (\`mizen-m3colours.Apache-2.0.txt\`)"
elif [[ -f "$ROOT_DIR/plugin/3rdparty/m3colours/LICENSE" ]]; then
    cp -f "$ROOT_DIR/plugin/3rdparty/m3colours/LICENSE" "$OUT_DIR/m3colours.LICENSE.txt"
    M3C_STATUS="Included (\`m3colours.LICENSE.txt\`)"
else
    M3C_STATUS="MISSING in snapshot — verify upstream \`soramanew/m3colours\` license before redistribution"
fi

# Generate consolidated THIRD_PARTY_NOTICES.md
{
    cat <<'EOF'
# Third-Party Notices & License Inventory

This directory collects license texts for components included in or invoked by the `mix` bundle.
Component separation is preserved across OS process boundaries (`mixshell` GPL-3.0, `mizencore`/`mizenhost` Proprietary, `openskydive` Apache-2.0).

## Inventory

| Component | Role / Boundary | License | File in `licenses/` |
| --- | --- | --- | --- |
| `mixshell` | Desktop shell (`caelestia-dots/shell` fork) | GPL-3.0 | `mixshell.GPL-3.0.txt`, `mixshell.NOTICE.md` |
| `caelestia-lib` | Vendored library linked by `mixshell` plugin | GPL-3.0 | `caelestia-lib.GPL-3.0.txt` |
| `m3shapes` | Vendored library linked by `mixshell` plugin | Apache-2.0 | `m3shapes.Apache-2.0.txt` |
| `libcava` | Vendored audio visualizer library | MIT | `libcava.MIT.txt` |
| `rgbcx` | Vendored BC3/BC7/LodePNG helper | Permissive / Apache-2.0 (`bc7e.ispc`) / LodePNG | `rgbcx.LICENSE.txt` |
| `google-sans-flex` | Bundled UI font | SIL OFL-1.1 | `google-sans-flex.OFL-1.1.txt` |
| `mizencore` | Separate Rust IPC daemon | LicenseRef-Proprietary | `mizencore.Proprietary.txt` |
| `mizenhost` | Separate Qt6/LayerShellQt QML host | Proprietary (dynamic-links LGPL-3.0 Qt6/LayerShellQt) | `Qt6-LayerShellQt.LGPL-3.0-only.txt`, `Qt6-LayerShellQt.GPL-3.0-only.txt` |
| `hyprland-focus-grab-v1` | Protocol XML compiled into `mizenhost` | BSD-3-Clause | `hyprland-focus-grab-v1.BSD-3-Clause.txt` |
| `openskydive` (`Mizen Autopilot` bridge) | Separate Python subprocess | Apache-2.0 | `openskydive.Apache-2.0.txt` |
EOF
    echo "| \`m3colours\` | Vendored library built into \`caelestia-lib\` | Unverified | $M3C_STATUS |"
    cat <<'EOF'

## Distribution Reminders

- **GPL-3.0 (`mixshell`, `caelestia-lib`, `mix` launcher):** When redistributing binaries or bundles, provide the Corresponding Source (or a valid written offer) under GPL-3.0 §6.
- **Apache-2.0 (`openskydive`, `m3shapes`, `bc7e.ispc`):** Preserve copyright/attribution notices and state any modifications made to Apache-2.0 files.
- **LGPL-3.0 (`Qt6`, `LayerShellQt`):** Keep dynamic linking intact so users can replace/relink the LGPL libraries.
- **Do not redistribute `m3colours`** without confirming its upstream license and adding `m3colours/LICENSE`.
EOF
} > "$OUT_DIR/THIRD_PARTY_NOTICES.md"

echo "Collected $(find "$OUT_DIR" -maxdepth 1 -type f | wc -l) license/notice files in $OUT_DIR"
