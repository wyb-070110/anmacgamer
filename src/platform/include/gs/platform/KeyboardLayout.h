#pragma once

#include <cstdint>
#include <optional>

namespace gs::platform {

[[nodiscard]] std::optional<char32_t> layoutCharacter(std::uint16_t scanCode) noexcept;

// The PC scan code (0xE000 | make code for extended keys) of a key event's native key: on macOS the virtual key code
// (kVK_*, QKeyEvent::nativeVirtualKey), where Qt has no scan code; on Windows the native scan code itself.
[[nodiscard]] std::optional<std::uint16_t> scanCodeOfNativeKey(std::uint32_t nativeKey) noexcept;

}
