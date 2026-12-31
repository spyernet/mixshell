// SPDX-License-Identifier: Apache-2.0
// Copyright (c) 2026 Mizen. Clean-room Material Design 3 DynamicScheme palette generator.
#pragma once

#include "common.hpp"
#include "hct.hpp"

#include <algorithm>

namespace m3colours::scheme {

enum class SpecVersion {
    Spec2021,
    Spec2025,
};

struct PaletteSpec {
    double hue;
    double chroma;

    [[nodiscard]] Argb tone(double t) const noexcept { return Hct(hue, chroma, t).toArgb(); }
};

class DynamicScheme {
public:
    DynamicScheme(PaletteSpec p, PaletteSpec s, PaletteSpec t, PaletteSpec n, PaletteSpec nv, PaletteSpec e,
        bool isDark, double contrastLevel = 0.0) noexcept
        : m_p(p), m_s(s), m_t(t), m_n(n), m_nv(nv), m_e(e), m_dark(isDark),
          m_contrast(std::clamp(contrastLevel, -1.0, 1.0)) {}

    [[nodiscard]] Argb primaryPaletteKeyColour() const noexcept { return m_p.tone(50.0); }
    [[nodiscard]] Argb secondaryPaletteKeyColour() const noexcept { return m_s.tone(50.0); }
    [[nodiscard]] Argb tertiaryPaletteKeyColour() const noexcept { return m_t.tone(50.0); }
    [[nodiscard]] Argb neutralPaletteKeyColour() const noexcept { return m_n.tone(50.0); }
    [[nodiscard]] Argb neutralVariantPaletteKeyColour() const noexcept { return m_nv.tone(50.0); }
    [[nodiscard]] Argb errorPaletteKeyColour() const noexcept { return m_e.tone(50.0); }

    [[nodiscard]] Argb background() const noexcept { return m_n.tone(m_dark ? 6.0 : 98.0); }
    [[nodiscard]] Argb onBackground() const noexcept { return m_n.tone(m_dark ? 90.0 : 10.0); }
    [[nodiscard]] Argb surface() const noexcept { return m_n.tone(m_dark ? 6.0 : 98.0); }
    [[nodiscard]] Argb surfaceDim() const noexcept { return m_n.tone(m_dark ? 6.0 : 87.0); }
    [[nodiscard]] Argb surfaceBright() const noexcept { return m_n.tone(m_dark ? 24.0 : 98.0); }
    [[nodiscard]] Argb surfaceContainerLowest() const noexcept { return m_n.tone(m_dark ? 4.0 : 100.0); }
    [[nodiscard]] Argb surfaceContainerLow() const noexcept { return m_n.tone(m_dark ? 10.0 : 96.0); }
    [[nodiscard]] Argb surfaceContainer() const noexcept { return m_n.tone(m_dark ? 12.0 : 94.0); }
    [[nodiscard]] Argb surfaceContainerHigh() const noexcept { return m_n.tone(m_dark ? 17.0 : 92.0); }
    [[nodiscard]] Argb surfaceContainerHighest() const noexcept { return m_n.tone(m_dark ? 22.0 : 90.0); }
    [[nodiscard]] Argb onSurface() const noexcept { return m_n.tone(m_dark ? 90.0 : 10.0); }
    [[nodiscard]] Argb onSurfaceVariant() const noexcept { return m_nv.tone(m_dark ? 80.0 : 30.0); }
    [[nodiscard]] Argb outline() const noexcept { return m_nv.tone(m_dark ? 60.0 : 50.0); }
    [[nodiscard]] Argb outlineVariant() const noexcept { return m_nv.tone(m_dark ? 30.0 : 80.0); }
    [[nodiscard]] Argb inverseSurface() const noexcept { return m_n.tone(m_dark ? 90.0 : 20.0); }
    [[nodiscard]] Argb inverseOnSurface() const noexcept { return m_n.tone(m_dark ? 20.0 : 95.0); }

    [[nodiscard]] Argb primary() const noexcept { return m_p.tone(m_dark ? 80.0 : 40.0); }
    [[nodiscard]] Argb onPrimary() const noexcept { return m_p.tone(m_dark ? 20.0 : 100.0); }
    [[nodiscard]] Argb primaryContainer() const noexcept { return m_p.tone(m_dark ? 30.0 : 90.0); }
    [[nodiscard]] Argb onPrimaryContainer() const noexcept { return m_p.tone(m_dark ? 90.0 : 10.0); }
    [[nodiscard]] Argb primaryFixed() const noexcept { return m_p.tone(90.0); }
    [[nodiscard]] Argb primaryFixedDim() const noexcept { return m_p.tone(80.0); }
    [[nodiscard]] Argb onPrimaryFixed() const noexcept { return m_p.tone(10.0); }
    [[nodiscard]] Argb onPrimaryFixedVariant() const noexcept { return m_p.tone(30.0); }
    [[nodiscard]] Argb inversePrimary() const noexcept { return m_p.tone(m_dark ? 40.0 : 80.0); }

    [[nodiscard]] Argb secondary() const noexcept { return m_s.tone(m_dark ? 80.0 : 40.0); }
    [[nodiscard]] Argb onSecondary() const noexcept { return m_s.tone(m_dark ? 20.0 : 100.0); }
    [[nodiscard]] Argb secondaryContainer() const noexcept { return m_s.tone(m_dark ? 30.0 : 90.0); }
    [[nodiscard]] Argb onSecondaryContainer() const noexcept { return m_s.tone(m_dark ? 90.0 : 10.0); }
    [[nodiscard]] Argb secondaryFixed() const noexcept { return m_s.tone(90.0); }
    [[nodiscard]] Argb secondaryFixedDim() const noexcept { return m_s.tone(80.0); }
    [[nodiscard]] Argb onSecondaryFixed() const noexcept { return m_s.tone(10.0); }
    [[nodiscard]] Argb onSecondaryFixedVariant() const noexcept { return m_s.tone(30.0); }

    [[nodiscard]] Argb tertiary() const noexcept { return m_t.tone(m_dark ? 80.0 : 40.0); }
    [[nodiscard]] Argb onTertiary() const noexcept { return m_t.tone(m_dark ? 20.0 : 100.0); }
    [[nodiscard]] Argb tertiaryContainer() const noexcept { return m_t.tone(m_dark ? 30.0 : 90.0); }
    [[nodiscard]] Argb onTertiaryContainer() const noexcept { return m_t.tone(m_dark ? 90.0 : 10.0); }
    [[nodiscard]] Argb tertiaryFixed() const noexcept { return m_t.tone(90.0); }
    [[nodiscard]] Argb tertiaryFixedDim() const noexcept { return m_t.tone(80.0); }
    [[nodiscard]] Argb onTertiaryFixed() const noexcept { return m_t.tone(10.0); }
    [[nodiscard]] Argb onTertiaryFixedVariant() const noexcept { return m_t.tone(30.0); }

    [[nodiscard]] Argb error() const noexcept { return m_e.tone(m_dark ? 80.0 : 40.0); }
    [[nodiscard]] Argb onError() const noexcept { return m_e.tone(m_dark ? 20.0 : 100.0); }
    [[nodiscard]] Argb errorContainer() const noexcept { return m_e.tone(m_dark ? 30.0 : 90.0); }
    [[nodiscard]] Argb onErrorContainer() const noexcept { return m_e.tone(m_dark ? 90.0 : 10.0); }

private:
    PaletteSpec m_p, m_s, m_t, m_n, m_nv, m_e;
    bool m_dark = true;
    double m_contrast = 0.0;
};

namespace detail {
inline PaletteSpec errorPalette() noexcept { return { 25.0, 84.0 }; }
} // namespace detail

inline DynamicScheme SchemeMonochrome(Hct s, bool d, double c = 0.0, SpecVersion = SpecVersion::Spec2025) noexcept {
    const double h = s.hue();
    return { { h, 0.0 }, { h, 0.0 }, { h, 0.0 }, { h, 0.0 }, { h, 0.0 }, detail::errorPalette(), d, c };
}

inline DynamicScheme SchemeNeutral(Hct s, bool d, double c = 0.0, SpecVersion = SpecVersion::Spec2025) noexcept {
    const double h = s.hue();
    return { { h, 12.0 }, { h, 8.0 }, { h, 16.0 }, { h, 2.0 }, { h, 2.0 }, detail::errorPalette(), d, c };
}

inline DynamicScheme SchemeTonalSpot(Hct s, bool d, double c = 0.0, SpecVersion = SpecVersion::Spec2025) noexcept {
    const double h = s.hue();
    return { { h, 36.0 }, { h, 16.0 }, { h + 60.0, 24.0 }, { h, 6.0 }, { h, 8.0 }, detail::errorPalette(), d, c };
}

inline DynamicScheme SchemeVibrant(Hct s, bool d, double c = 0.0, SpecVersion = SpecVersion::Spec2025) noexcept {
    const double h = s.hue();
    return { { h, 96.0 }, { h + 18.0, 24.0 }, { h + 35.0, 32.0 }, { h, 10.0 }, { h, 12.0 }, detail::errorPalette(), d, c };
}

inline DynamicScheme SchemeExpressive(Hct s, bool d, double c = 0.0, SpecVersion = SpecVersion::Spec2025) noexcept {
    const double h = s.hue();
    return { { h + 240.0, 40.0 }, { h + 45.0, 24.0 }, { h + 120.0, 32.0 }, { h + 15.0, 8.0 }, { h + 15.0, 12.0 }, detail::errorPalette(), d, c };
}

inline DynamicScheme SchemeFidelity(Hct s, bool d, double c = 0.0, SpecVersion = SpecVersion::Spec2025) noexcept {
    const double h = s.hue();
    const double ch = s.chroma();
    return { { h, ch }, { h, std::max(ch - 32.0, ch * 0.5) }, { h + 40.0, std::max(ch * 0.65, 24.0) },
             { h, ch / 8.0 }, { h, (ch / 8.0) + 4.0 }, detail::errorPalette(), d, c };
}

inline DynamicScheme SchemeContent(Hct s, bool d, double c = 0.0, SpecVersion = SpecVersion::Spec2025) noexcept {
    const double h = s.hue();
    const double ch = s.chroma();
    return { { h, ch }, { h, std::max(ch - 32.0, ch * 0.5) }, { h + 30.0, std::max(ch * 0.65, 20.0) },
             { h, ch / 8.0 }, { h, (ch / 8.0) + 4.0 }, detail::errorPalette(), d, c };
}

inline DynamicScheme SchemeRainbow(Hct s, bool d, double c = 0.0, SpecVersion = SpecVersion::Spec2025) noexcept {
    const double h = s.hue();
    return { { h, 48.0 }, { h, 16.0 }, { h + 60.0, 24.0 }, { h, 0.0 }, { h, 0.0 }, detail::errorPalette(), d, c };
}

inline DynamicScheme SchemeFruitSalad(Hct s, bool d, double c = 0.0, SpecVersion = SpecVersion::Spec2025) noexcept {
    const double h = s.hue();
    return { { h - 50.0, 48.0 }, { h - 50.0, 36.0 }, { h, 36.0 }, { h, 10.0 }, { h, 16.0 }, detail::errorPalette(), d, c };
}

inline DynamicScheme SchemeCmf(Hct s, bool d, double c = 0.0) noexcept {
    const double h = s.hue();
    return { { h, 28.0 }, { h, 12.0 }, { h + 90.0, 22.0 }, { h, 4.0 }, { h, 6.0 }, detail::errorPalette(), d, c };
}

} // namespace m3colours::scheme
