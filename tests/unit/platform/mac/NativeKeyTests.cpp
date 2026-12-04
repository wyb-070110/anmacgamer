#include <gs/platform/KeyboardLayout.h>

#include <doctest/doctest.h>

using gs::platform::scanCodeOfNativeKey;

TEST_CASE("a Mac key code names the same key as the PC scan code profiles use")
{
    CHECK(scanCodeOfNativeKey(0x00) == std::optional<std::uint16_t>(0x1E)); // A
    CHECK(scanCodeOfNativeKey(0x12) == std::optional<std::uint16_t>(0x02)); // 1
    CHECK(scanCodeOfNativeKey(0x7B) == std::optional<std::uint16_t>(0xE04B)); // left arrow
    CHECK(scanCodeOfNativeKey(0x37) == std::optional<std::uint16_t>(0xE05B)); // left Command (Windows/Meta key)
    CHECK(scanCodeOfNativeKey(0x3A) == std::optional<std::uint16_t>(0x38)); // left Option (Alt)
    CHECK(scanCodeOfNativeKey(0x60) == std::optional<std::uint16_t>(0x3F)); // F5
    CHECK_FALSE(scanCodeOfNativeKey(0x3F).has_value()); // fn: no PC key
    CHECK_FALSE(scanCodeOfNativeKey(0x10000).has_value());
}
