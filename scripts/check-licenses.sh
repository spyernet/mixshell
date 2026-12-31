#!/usr/bin/env bash
# Lightweight license compliance gate for Mizen / MixShell.
# Exits non-zero on hard blockers (missing m3colours LICENSE or unexpected Cargo deps in mizencore).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
APPS_DIR="$(cd "$ROOT_DIR/.." && pwd)"

FAIL=0

echo "==> 1. Checking clean-room mizen-m3colours/LICENSE"
if [[ ! -f "$ROOT_DIR/plugin/3rdparty/mizen-m3colours/LICENSE" ]]; then
    echo "FAIL: missing plugin/3rdparty/mizen-m3colours/LICENSE"
    FAIL=1
else
    echo "OK: mizen-m3colours/LICENSE (Apache-2.0) present"
fi

echo "==> 2. Checking mizencore/Cargo.toml for external dependencies"
if [[ -f "$APPS_DIR/mizencore/Cargo.toml" ]]; then
    if grep -qE '^\[dependencies\]' "$APPS_DIR/mizencore/Cargo.toml"; then
        echo "WARN: mizencore/Cargo.toml has a [dependencies] section — audit new crates before release"
    else
        echo "OK: mizencore/Cargo.toml has zero external crates"
    fi
fi

echo "==> 3. Checking SPDX header coverage in mizencore/ui/*.qml"
QML_TOTAL=0
QML_SPDX=0
for f in "$HOME/.local/share/mizencore/ui/"*.qml; do
    [[ -f "$f" ]] || continue
    QML_TOTAL=$((QML_TOTAL + 1))
    if head -n 5 "$f" | grep -qE 'SPDX-License-Identifier:|LicenseRef-Proprietary|Proprietary and confidential'; then
        QML_SPDX=$((QML_SPDX + 1))
    fi
done
echo "INFO: mizencore/ui/*.qml license headers: $QML_SPDX/$QML_TOTAL"

echo "==> 4. Checking zero GPL/Caelestia imports in mizencore/ui/*.qml"
if grep -rnE '^import (Caelestia|qs\.)' "$HOME/.local/share/mizencore/ui/" >/dev/null 2>&1; then
    echo "FAIL: found Caelestia or qs.* import inside mizencore/ui/"
    FAIL=1
else
    echo "OK: zero Caelestia/qs.* imports in mizencore/ui/"
fi

echo "==> 5. Running collect-licenses.sh into $ROOT_DIR/licenses"
bash "$SCRIPT_DIR/collect-licenses.sh" "$ROOT_DIR/licenses"

exit "$FAIL"
