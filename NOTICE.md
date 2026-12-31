# MixShell Notice & Attribution

MixShell is a modified and rebranded desktop shell based on **caelestia-shell**.

- Original upstream project: `caelestia-dots/shell` (licensed under GPL-3.0)
- Modifications, optimizations, and MixShell rebranding: MixShell contributors (`spyernet/mixshell`)
- Full license text: see the `LICENSE` file in this repository.

## Preserved Compatibility Identifiers

Certain internal module identifiers (`Caelestia.*` QML URIs, `caelestia::` C++ namespaces, and fallback config/IPC hints) are retained for build and configuration compatibility with the upstream `caelestia-lib` C++ library.

## Vendored Third-Party Source Code

| Directory | Upstream Project | License |
| --- | --- | --- |
| `plugin/3rdparty/caelestia-lib/` | `caelestia-dots/lib` | GPL-3.0 (see `plugin/3rdparty/caelestia-lib/LICENSE`) |
| `plugin/3rdparty/mizen-m3colours/` | Clean-room Mizen Material 3 colour utilities | Apache-2.0 (see `plugin/3rdparty/mizen-m3colours/LICENSE`) |
| `plugin/3rdparty/m3shapes/` | `soramanew/m3shapes` | Apache-2.0 (see `plugin/3rdparty/m3shapes/LICENSE`) |
| `plugin/3rdparty/libcava/` | `LukashonakV/cava` (`karlstav/cava` fork) | MIT (see `plugin/3rdparty/libcava/LICENSE`, © 2015 Karl Stavestrand) |
| `plugin/3rdparty/rgbcx/` | `rgbcx` BC3 texture encoder | See `plugin/3rdparty/rgbcx/LICENSE` |

## Other Bundled Assets & Utilities

- `assets/google-sans-flex/` — see `assets/google-sans-flex/LICENSE`
- `utils/scripts/fuzzysort.js`, `utils/scripts/fzf.js` — fuzzy matching utilities
