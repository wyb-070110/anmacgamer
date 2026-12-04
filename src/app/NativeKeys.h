// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Yubo Wu and the anmacgamer contributors
#pragma once

// The scan code of the last key pressed in the app's windows. QML's KeyEvent has no native virtual key, and on macOS
// QKeyEvent::nativeScanCode() is not a scan code (Qt returns 1 there), so key fields that listen for a key ask this
// instead: an application event filter keeps the PC scan code of each key press as it passes.

#include <QElapsedTimer>
#include <QObject>

#include <cstdint>
#include <optional>

namespace gs::app {

class NativeKeys final : public QObject
{
public:
    explicit NativeKeys(QObject* parent = nullptr);
    ~NativeKeys() override;

    // The scan code of the key press handled right now (within a second), if the platform could name it.
    [[nodiscard]] static std::optional<std::uint16_t> lastScanCode();

protected:
    bool eventFilter(QObject* watched, QEvent* event) override;
};

}
