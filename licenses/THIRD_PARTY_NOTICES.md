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
| `m3colours` | Vendored library built into `caelestia-lib` | Unverified | Clean-room Apache-2.0 (`mizen-m3colours.Apache-2.0.txt`) |

## Distribution Reminders

- **GPL-3.0 (`mixshell`, `caelestia-lib`, `mix` launcher):** When redistributing binaries or bundles, provide the Corresponding Source (or a valid written offer) under GPL-3.0 §6.
- **Apache-2.0 (`openskydive`, `m3shapes`, `bc7e.ispc`):** Preserve copyright/attribution notices and state any modifications made to Apache-2.0 files.
- **LGPL-3.0 (`Qt6`, `LayerShellQt`):** Keep dynamic linking intact so users can replace/relink the LGPL libraries.
- **Do not redistribute `m3colours`** without confirming its upstream license and adding `m3colours/LICENSE`.
