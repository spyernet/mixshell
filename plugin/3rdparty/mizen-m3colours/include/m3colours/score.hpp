// SPDX-License-Identifier: Apache-2.0
// Copyright (c) 2026 Mizen. Clean-room hue-population & diversity colour scorer.
#pragma once

#include "common.hpp"
#include "hct.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <unordered_map>
#include <vector>

namespace m3colours::score {

inline std::vector<Argb> scoreByCutoff(const std::unordered_map<Argb, std::uint32_t>& colourToCount,
    std::size_t desired = 4, Argb fallback = Argb{ 0xFF4285F4u }) {
    std::array<double, 360> huePop{};
    std::vector<std::pair<Hct, std::uint32_t>> hcts;
    hcts.reserve(colourToCount.size());

    double totalPop = 0.0;
    for (const auto& [argb, count] : colourToCount) {
        const Hct hct(argb);
        const auto hueIdx = static_cast<std::size_t>(std::floor(detail::normaliseAngle(hct.hue()))) % 360u;
        huePop[hueIdx] += static_cast<double>(count);
        totalPop += static_cast<double>(count);
        hcts.emplace_back(hct, count);
    }
    if (totalPop <= 0.0)
        return { fallback };

    std::array<double, 360> excited{};
    for (std::size_t h = 0; h < 360u; ++h) {
        const double prop = huePop[h] / totalPop;
        for (int off = -14; off <= 15; ++off) {
            const auto idx = static_cast<std::size_t>((static_cast<int>(h) + off + 360) % 360);
            excited[idx] += prop;
        }
    }

    struct Scored {
        Hct hct;
        double score;
    };
    std::vector<Scored> candidates;
    candidates.reserve(hcts.size());
    for (const auto& [hct, _] : hcts) {
        const auto idx = static_cast<std::size_t>(std::lround(detail::normaliseAngle(hct.hue()))) % 360u;
        const double prop = excited[idx];
        if (hct.chroma() < 5.0 || prop <= 0.01)
            continue;
        const double propScore = prop * 70.0;
        const double chromaWeight = hct.chroma() < 48.0 ? 0.1 : 0.3;
        const double chromaScore = (hct.chroma() - 48.0) * chromaWeight;
        candidates.push_back({ hct, propScore + chromaScore });
    }

    std::sort(candidates.begin(), candidates.end(),
        [](const Scored& a, const Scored& b) { return a.score > b.score; });

    std::vector<Hct> chosen;
    for (int minDiff = 90; minDiff >= 15 && chosen.size() < desired; minDiff -= 15) {
        for (const auto& c : candidates) {
            bool farEnough = true;
            for (const auto& existing : chosen) {
                double d = std::abs(detail::normaliseAngle(c.hct.hue() - existing.hue()));
                if (d > 180.0) d = 360.0 - d;
                if (d < static_cast<double>(minDiff)) {
                    farEnough = false;
                    break;
                }
            }
            if (farEnough) {
                chosen.push_back(c.hct);
                if (chosen.size() >= desired)
                    break;
            }
        }
    }

    if (chosen.empty())
        return { fallback };

    std::vector<Argb> result;
    result.reserve(chosen.size());
    for (const auto& h : chosen)
        result.push_back(h.toArgb());
    return result;
}

} // namespace m3colours::score
