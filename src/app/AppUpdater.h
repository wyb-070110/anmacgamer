#pragma once

#include <QDateTime>
#include <QObject>
#include <QString>
#include <QtQml/qqmlregistration.h>

#include <memory>

class QJSEngine;
class QQmlEngine;

namespace gs::app {

// Updates of anmacgamer.app itself through Sparkle (https://sparkle-project.org): it reads the appcast, shows its own
// windows for the release notes and the download, puts the new version in place and starts it. QML sees whether this
// build can update itself, the two automatic settings Sparkle keeps, and when it last looked.
class AppUpdater : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(bool available READ available CONSTANT FINAL)
    Q_PROPERTY(bool canCheck READ canCheck NOTIFY canCheckChanged FINAL)
    Q_PROPERTY(bool automaticChecks READ automaticChecks WRITE setAutomaticChecks NOTIFY settingsChanged FINAL)
    Q_PROPERTY(bool automaticDownloads READ automaticDownloads WRITE setAutomaticDownloads NOTIFY settingsChanged FINAL)
    Q_PROPERTY(QDateTime lastCheck READ lastCheck NOTIFY lastCheckChanged FINAL)
    Q_PROPERTY(QString buildNumber READ buildNumber CONSTANT FINAL)

public:
    // enabled false (smoke tests, the gallery) keeps Sparkle from starting, so nothing reaches the network.
    explicit AppUpdater(bool enabled, QObject* parent = nullptr);
    ~AppUpdater() override;

    AppUpdater(const AppUpdater&) = delete;
    AppUpdater& operator=(const AppUpdater&) = delete;

    static AppUpdater* create(QQmlEngine* qmlEngine, QJSEngine* jsEngine);

    // Starts Sparkle: call once the event loop runs. Its scheduled check follows from here.
    void start();

    [[nodiscard]] bool available() const noexcept { return m_available; }
    [[nodiscard]] bool canCheck() const;
    [[nodiscard]] bool automaticChecks() const;
    void setAutomaticChecks(bool on);
    [[nodiscard]] bool automaticDownloads() const;
    void setAutomaticDownloads(bool on);
    [[nodiscard]] QDateTime lastCheck() const;
    [[nodiscard]] static QString buildNumber();

    Q_INVOKABLE void checkForUpdates();

signals:
    void canCheckChanged();
    void settingsChanged();
    void lastCheckChanged();

private:
    struct Sparkle;

    bool m_enabled = false;
    bool m_available = false;
    std::unique_ptr<Sparkle> m_sparkle;
};

}
