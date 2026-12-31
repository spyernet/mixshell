// SPDX-License-Identifier: Apache-2.0
// Copyright (c) 2026 Mizen. Clean-room pixel deduplication & k-means colour quantiser.
#pragma once

#include "common.hpp"
#include "hct.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <limits>
#include <span>
#include <unordered_map>
#include <vector>

namespace m3colours::quantise {

struct UniquePixels {
    std::vector<Argb> pixels;
    std::vector<std::uint32_t> counts;
};

struct QuantiserResult {
    std::unordered_map<Argb, std::uint32_t> colourToCount;
};

inline UniquePixels uniquePixels(std::span<const Argb> pixels, bool ignoreAlpha = true) {
    constexpr std::size_t k_binThreshold = (std::size_t{ 1 } << 20u);
    const bool useBinning = pixels.size() > k_binThreshold;

    std::unordered_map<std::uint32_t, std::uint32_t> map;
    map.reserve(std::min<std::size_t>(pixels.size(), 65536u));

    for (const auto px : pixels) {
        if (ignoreAlpha && px.alpha() < 255u)
            continue;
        std::uint32_t key = px.value() | 0xFF000000u;
        if (useBinning) {
            const auto r = static_cast<std::uint32_t>(px.red() & 0xF8u);
            const auto g = static_cast<std::uint32_t>(px.green() & 0xF8u);
            const auto b = static_cast<std::uint32_t>(px.blue() & 0xF8u);
            key = 0xFF000000u | (r << 16u) | (g << 8u) | b;
        }
        ++map[key];
    }

    UniquePixels out;
    out.pixels.reserve(map.size());
    out.counts.reserve(map.size());
    for (const auto& [argb, count] : map) {
        out.pixels.emplace_back(argb);
        out.counts.push_back(count);
    }
    return out;
}

inline QuantiserResult celebi(const UniquePixels& unique, std::size_t maxColours = 128) {
    QuantiserResult result;
    if (unique.pixels.empty() || maxColours == 0)
        return result;

    if (unique.pixels.size() <= maxColours) {
        result.colourToCount.reserve(unique.pixels.size());
        for (std::size_t i = 0; i < unique.pixels.size(); ++i)
            result.colourToCount[unique.pixels[i]] += unique.counts[i];
        return result;
    }

    // Seed centroids by descending population (fast deterministic init)
    std::vector<std::size_t> order(unique.pixels.size());
    for (std::size_t i = 0; i < order.size(); ++i)
        order[i] = i;
    std::partial_sort(order.begin(), order.begin() + static_cast<std::ptrdiff_t>(maxColours), order.end(),
        [&](std::size_t a, std::size_t b) { return unique.counts[a] > unique.counts[b]; });

    struct Center {
        double r, g, b;
    };
    std::vector<Center> centers(maxColours);
    for (std::size_t k = 0; k < maxColours; ++k) {
        const auto px = unique.pixels[order[k]];
        centers[k] = { static_cast<double>(px.red()), static_cast<double>(px.green()), static_cast<double>(px.blue()) };
    }

    std::vector<std::size_t> assign(unique.pixels.size(), 0);
    std::vector<double> sumR(maxColours), sumG(maxColours), sumB(maxColours), sumW(maxColours);

    // 4 fast weighted k-means refinement iterations
    for (int iter = 0; iter < 4; ++iter) {
        std::fill(sumR.begin(), sumR.end(), 0.0);
        std::fill(sumG.begin(), sumG.end(), 0.0);
        std::fill(sumB.begin(), sumB.end(), 0.0);
        std::fill(sumW.begin(), sumW.end(), 0.0);

        for (std::size_t i = 0; i < unique.pixels.size(); ++i) {
            const double r = unique.pixels[i].red();
            const double g = unique.pixels[i].green();
            const double b = unique.pixels[i].blue();
            const double w = unique.counts[i];

            std::size_t bestK = 0;
            double bestDist = std::numeric_limits<double>::max();
            for (std::size_t k = 0; k < maxColours; ++k) {
                const double dr = r - centers[k].r;
                const double dg = g - centers[k].g;
                const double db = b - centers[k].b;
                const double d = dr * dr + dg * dg + db * db;
                if (d < bestDist) {
                    bestDist = d;
                    bestK = k;
                }
            }
            assign[i] = bestK;
            sumR[bestK] += r * w;
            sumG[bestK] += g * w;
            sumB[bestK] += b * w;
            sumW[bestK] += w;
        }

        for (std::size_t k = 0; k < maxColours; ++k) {
            if (sumW[k] > 0.0) {
                centers[k].r = sumR[k] / sumW[k];
                centers[k].g = sumG[k] / sumW[k];
                centers[k].b = sumB[k] / sumW[k];
            }
        }
    }

    for (std::size_t k = 0; k < maxColours; ++k) {
        if (sumW[k] <= 0.0)
            continue;
        const Argb c(
            static_cast<std::uint8_t>(std::lround(std::clamp(centers[k].r, 0.0, 255.0))),
            static_cast<std::uint8_t>(std::lround(std::clamp(centers[k].g, 0.0, 255.0))),
            static_cast<std::uint8_t>(std::lround(std::clamp(centers[k].b, 0.0, 255.0))));
        result.colourToCount[c] += static_cast<std::uint32_t>(std::lround(sumW[k]));
    }
    return result;
}

} // namespace m3colours::quantise
