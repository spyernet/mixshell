// SPDX-License-Identifier: Apache-2.0
// Copyright (c) 2026 Mizen. Clean-room ARGB colour value type.
#pragma once

#include <cstdint>
#include <functional>

namespace m3colours {

class Argb {
public:
    constexpr Argb() noexcept = default;
    constexpr explicit Argb(std::uint32_t value) noexcept : m_value(value) {}
    constexpr Argb(std::uint8_t r, std::uint8_t g, std::uint8_t b, std::uint8_t a = 0xFF) noexcept
        : m_value((static_cast<std::uint32_t>(a) << 24u) |
                  (static_cast<std::uint32_t>(r) << 16u) |
                  (static_cast<std::uint32_t>(g) << 8u) |
                  static_cast<std::uint32_t>(b)) {}

    [[nodiscard]] constexpr std::uint32_t value() const noexcept { return m_value; }
    [[nodiscard]] constexpr std::uint8_t alpha() const noexcept { return static_cast<std::uint8_t>((m_value >> 24u) & 0xFFu); }
    [[nodiscard]] constexpr std::uint8_t red() const noexcept { return static_cast<std::uint8_t>((m_value >> 16u) & 0xFFu); }
    [[nodiscard]] constexpr std::uint8_t green() const noexcept { return static_cast<std::uint8_t>((m_value >> 8u) & 0xFFu); }
    [[nodiscard]] constexpr std::uint8_t blue() const noexcept { return static_cast<std::uint8_t>(m_value & 0xFFu); }

    constexpr bool operator==(const Argb& other) const noexcept = default;

private:
    std::uint32_t m_value = 0xFF000000u;
};

static_assert(sizeof(Argb) == sizeof(std::uint32_t));

} // namespace m3colours

namespace std {
template <>
struct hash<m3colours::Argb> {
    std::size_t operator()(const m3colours::Argb& c) const noexcept {
        return std::hash<std::uint32_t>{}(c.value());
    }
};
} // namespace std
