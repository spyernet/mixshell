// SPDX-License-Identifier: Apache-2.0
// Copyright (c) 2026 Mizen. Clean-room perceptual colour harmonisation.
#pragma once

#include "common.hpp"
#include "hct.hpp"

#include <algorithm>
#include <cmath>

namespace m3colours::blend {

inline Argb harmonise(Argb designColour, Argb sourceColour, double amountPercent = 100.0) noexcept {
    const Hct from(designColour);
    const Hct to(sourceColour);

    double diff = detail::normaliseAngle(to.hue() - from.hue());
    if (diff > 180.0)
        diff -= 360.0;

    const double maxRotation = 15.0 * (std::clamp(amountPercent, 0.0, 100.0) / 100.0);
    const double rotation = std::clamp(diff * 0.5, -maxRotation, maxRotation);
    return Hct(from.hue() + rotation, from.chroma(), from.tone()).toArgb();
}

} // namespace m3colours::blend
