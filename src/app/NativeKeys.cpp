// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Yubo Wu and the anmacgamer contributors
#include "NativeKeys.h"

#include <gs/platform/KeyboardLayout.h>

#include <QEvent>
#include <QKeyEvent>

namespace gs::app {
namespace {

constexpr qint64 kFreshMillis = 1000;

NativeKeys* g_instance = nullptr;
std::optional<std::uint16_t> g_scanCode;
QElapsedTimer g_since;

}

NativeKeys::NativeKeys(QObject* parent) : QObject(parent)
{
    g_instance = this;
}

NativeKeys::~NativeKeys()
{
    if (g_instance == this) {
        g_instance = nullptr;
    }
}

std::optional<std::uint16_t> NativeKeys::lastScanCode()
{
    if (g_instance == nullptr || !g_since.isValid() || g_since.elapsed() > kFreshMillis) {
        return std::nullopt;
    }
    return g_scanCode;
}

bool NativeKeys::eventFilter(QObject* watched, QEvent* event)
{
    if (event->type() == QEvent::KeyPress || event->type() == QEvent::ShortcutOverride) {
        const auto* key = static_cast<const QKeyEvent*>(event);
        if (!key->isAutoRepeat()) {
#ifdef Q_OS_MACOS
            g_scanCode = platform::scanCodeOfNativeKey(key->nativeVirtualKey());
#else
            g_scanCode = platform::scanCodeOfNativeKey(key->nativeScanCode());
#endif
            g_since.start();
        }
    }
    return QObject::eventFilter(watched, event);
}

}
