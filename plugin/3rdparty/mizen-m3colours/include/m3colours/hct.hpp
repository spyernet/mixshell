// SPDX-License-Identifier: Apache-2.0
// Copyright (c) 2026 Mizen. Clean-room perceptual Hue/Chroma/Tone (CIE L*C*h° / D65).
#pragma once

#include "common.hpp"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <numbers>

namespace m3colours {

namespace detail {

inline double srgbToLinear(std::uint8_t c) noexcept {
    const double v = static_cast<double>(c) / 255.0;
    return v <= 0.04045 ? v / 12.92 : std::pow((v + 0.055) / 1.055, 2.4);
}

inline double linearToSrgb(double v) noexcept {
    v = std::clamp(v, 0.0, 1.0);
    return v <= 0.0031308 ? v * 12.92 : 1.055 * std::pow(v, 1.0 / 2.4) - 0.055;
}

inline double labF(double t) noexcept {
    constexpr double delta = 6.0 / 29.0;
    return t > delta * delta * delta ? std::cbrt(t) : t / (3.0 * delta * delta) + 4.0 / 29.0;
}

inline double labFInv(double t) noexcept {
    constexpr double delta = 6.0 / 29.0;
    return t > delta ? t * t * t : 3.0 * delta * delta * (t - 4.0 / 29.0);
}

struct Lch {
    double l;
    double c;
    double h;
};

inline double normaliseAngle(double deg) noexcept {
    double r = std::fmod(deg, 360.0);
    return r < 0.0 ? r + 360.0 : r;
}

inline Lch argbToLch(Argb argb) noexcept {
    const double r = srgbToLinear(argb.red());
    const double g = srgbToLinear(argb.green());
    const double b = srgbToLinear(argb.blue());

    // sRGB D65 -> XYZ
    const double x = (0.4124564 * r + 0.3575761 * g + 0.1804375 * b) / 0.95047;
    const double y = (0.2126729 * r + 0.7151522 * g + 0.0721750 * b);
    const double z = (0.0193339 * r + 0.1191920 * g + 0.9503041 * b) / 1.08883;

    const double fx = labF(x);
    const double fy = labF(y);
    const double fz = labF(z);

    const double L = 116.0 * fy - 16.0;
    const double a = 500.0 * (fx - fy);
    const double bb = 200.0 * (fy - fz);

    const double C = std::hypot(a, bb);
    const double H = normaliseAngle(std::atan2(bb, a) * (180.0 / std::numbers::pi));
    return { L, C, H };
}

inline bool lchToLinearRgb(double L, double C, double H, double& r, double& g, double& b) noexcept {
    const double hRad = H * (std::numbers::pi / 180.0);
    const double a = C * std::cos(hRad);
    const double bb = C * std::sin(hRad);

    const double fy = (L + 16.0) / 116.0;
    const double fx = fy + a / 500.0;
    const double fz = fy - bb / 200.0;

    const double x = 0.95047 * labFInv(fx);
    const double y = labFInv(fy);
    const double z = 1.08883 * labFInv(fz);

    r = 3.2404542 * x - 1.5371385 * y - 0.4985314 * z;
    g = -0.9692660 * x + 1.8760108 * y + 0.0415560 * z;
    b = 0.0556434 * x - 0.2040259 * y + 1.0572252 * z;

    constexpr double eps = -1e-4;
    constexpr double maxV = 1.0 + 1e-4;
    return r >= eps && r <= maxV && g >= eps && g <= maxV && b >= eps && b <= maxV;
}

inline Argb lchToArgb(double L, double C, double H) noexcept {
    L = std::clamp(L, 0.0, 100.0);
    C = std::max(0.0, C);
    H = normaliseAngle(H);

    double r = 0.0, g = 0.0, b = 0.0;
    if (!lchToLinearRgb(L, C, H, r, g, b)) {
        // Binary search maximum in-gamut chroma at exact tone & hue
        double lo = 0.0;
        double hi = C;
        for (int i = 0; i < 16; ++i) {
            const double mid = 0.5 * (lo + hi);
            double tr = 0.0, tg = 0.0, tb = 0.0;
            if (lchToLinearRgb(L, mid, H, tr, tg, tb)) {
                lo = mid;
                r = tr; g = tg; b = tb;
            } else {
                hi = mid;
            }
        }
        lchToLinearRgb(L, lo, H, r, g, b);
    }

    const auto rb = static_cast<std::uint8_t>(std::lround(linearToSrgb(r) * 255.0));
    const auto gb = static_cast<std::uint8_t>(std::lround(linearToSrgb(g) * 255.0));
    const auto bb = static_cast<std::uint8_t>(std::lround(linearToSrgb(b) * 255.0));
    return Argb(rb, gb, bb, 0xFF);
}

} // namespace detail

class Hct {
public:
    constexpr Hct() noexcept = default;
    explicit Hct(Argb argb) noexcept {
        const auto lch = detail::argbToLch(argb);
        m_hue = lch.h;
        m_chroma = lch.c;
        m_tone = std::clamp(lch.l, 0.0, 100.0);
        m_argb = argb;
    }
    Hct(double hue, double chroma, double tone) noexcept
        : m_hue(detail::normaliseAngle(hue)),
          m_chroma(std::max(0.0, chroma)),
          m_tone(std::clamp(tone, 0.0, 100.0)),
          m_argb(detail::lchToArgb(m_tone, m_chroma, m_hue)) {}

    [[nodiscard]] double hue() const noexcept { return m_hue; }
    [[nodiscard]] double chroma() const noexcept { return m_chroma; }
    [[nodiscard]] double tone() const noexcept { return m_tone; }
    [[nodiscard]] Argb toArgb() const noexcept { return m_argb; }

    void setHue(double hue) noexcept {
        m_hue = detail::normaliseAngle(hue);
        m_argb = detail::lchToArgb(m_tone, m_chroma, m_hue);
    }
    void setChroma(double chroma) noexcept {
        m_chroma = std::max(0.0, chroma);
        m_argb = detail::lchToArgb(m_tone, m_chroma, m_hue);
    }
    void setTone(double tone) noexcept {
        m_tone = std::clamp(tone, 0.0, 100.0);
        m_argb = detail::lchToArgb(m_tone, m_chroma, m_hue);
    }

private:
    double m_hue = 0.0;
    double m_chroma = 0.0;
    double m_tone = 0.0;
    Argb m_argb{ 0xFF000000u };
};

} // namespace m3colours
