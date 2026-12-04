#include "AppUpdater.h"

#include <QJSEngine>
#include <QtGlobal>

#import <Foundation/Foundation.h>

#if defined(GS_HAVE_SPARKLE)
#import <Sparkle/Sparkle.h>

// Tells AppUpdater when Sparkle's state changes: KVO on canCheckForUpdates, and the end of each update cycle.
@interface GSUpdaterDelegate : NSObject <SPUUpdaterDelegate>
@property (nonatomic, copy) void (^canCheckChanged)(void);
@property (nonatomic, copy) void (^cycleFinished)(void);
@end

@implementation GSUpdaterDelegate

// GS_UPDATE_FEED_URL points a build at another appcast, such as a test one served on this Mac.
- (nullable NSString*)feedURLStringForUpdater:(SPUUpdater*)updater
{
    (void)updater;
    NSString* feed = NSProcessInfo.processInfo.environment[@"GS_UPDATE_FEED_URL"];
    return feed.length > 0 ? feed : nil;
}

- (void)updater:(SPUUpdater*)updater
    didFinishUpdateCycleForUpdateCheck:(SPUUpdateCheck)updateCheck
                                 error:(nullable NSError*)error
{
    (void)updater;
    (void)updateCheck;
    if (error != nil && error.code != SUNoUpdateError) {
        qWarning("update check: %s", error.localizedDescription.UTF8String);
    }
    if (self.cycleFinished) {
        self.cycleFinished();
    }
}

- (void)observeValueForKeyPath:(nullable NSString*)keyPath
                      ofObject:(nullable id)object
                        change:(nullable NSDictionary<NSKeyValueChangeKey, id>*)change
                       context:(nullable void*)context
{
    (void)keyPath;
    (void)object;
    (void)change;
    (void)context;
    if (self.canCheckChanged) {
        self.canCheckChanged();
    }
}

@end
#endif

namespace gs::app {

namespace {

AppUpdater* s_instance = nullptr;

}

#if defined(GS_HAVE_SPARKLE)
struct AppUpdater::Sparkle {
    GSUpdaterDelegate* delegate = nil;
    SPUStandardUpdaterController* controller = nil;
    bool observing = false;

    ~Sparkle()
    {
        if (observing) {
            [controller.updater removeObserver:delegate forKeyPath:@"canCheckForUpdates"];
        }
    }
};
#else
struct AppUpdater::Sparkle {};
#endif

AppUpdater::AppUpdater(bool enabled, QObject* parent)
    : QObject(parent)
    , m_enabled(enabled)
{
    Q_ASSERT(s_instance == nullptr);
    s_instance = this;
#if defined(GS_HAVE_SPARKLE)
    // Sparkle trusts an update only by its EdDSA signature (the app has no Developer ID), so a build without the
    // public key cannot update itself.
    NSBundle* bundle = NSBundle.mainBundle;
    const id key = [bundle objectForInfoDictionaryKey:@"SUPublicEDKey"];
    const bool signedUpdates = [key isKindOfClass:NSString.class] && [(NSString*)key length] > 0;
    const bool feed = [bundle objectForInfoDictionaryKey:@"SUFeedURL"] != nil;
    m_available = enabled && signedUpdates && feed;
    if (enabled && !m_available) {
        qInfo("updates are off in this build: %s", signedUpdates ? "no feed" : "no SUPublicEDKey");
    }
#endif
}

AppUpdater::~AppUpdater()
{
    s_instance = nullptr;
}

AppUpdater* AppUpdater::create(QQmlEngine*, QJSEngine*)
{
    Q_ASSERT(s_instance != nullptr);
    QJSEngine::setObjectOwnership(s_instance, QJSEngine::CppOwnership);
    return s_instance;
}

void AppUpdater::start()
{
#if defined(GS_HAVE_SPARKLE)
    if (!m_available || m_sparkle) {
        return;
    }
    m_sparkle = std::make_unique<Sparkle>();
    m_sparkle->delegate = [[GSUpdaterDelegate alloc] init];
    m_sparkle->delegate.canCheckChanged = ^{
        QMetaObject::invokeMethod(this, &AppUpdater::canCheckChanged, Qt::QueuedConnection);
    };
    m_sparkle->delegate.cycleFinished = ^{
        QMetaObject::invokeMethod(this, &AppUpdater::lastCheckChanged, Qt::QueuedConnection);
        QMetaObject::invokeMethod(this, &AppUpdater::settingsChanged, Qt::QueuedConnection);
    };
    m_sparkle->controller = [[SPUStandardUpdaterController alloc] initWithStartingUpdater:NO
                                                                          updaterDelegate:m_sparkle->delegate
                                                                       userDriverDelegate:nil];
    SPUUpdater* updater = m_sparkle->controller.updater;
    [updater addObserver:m_sparkle->delegate forKeyPath:@"canCheckForUpdates" options:0 context:nullptr];
    m_sparkle->observing = true;
    NSError* error = nil;
    if (![updater startUpdater:&error]) {
        qWarning("updates could not start: %s", error.localizedDescription.UTF8String);
    } else {
        qInfo("updates: build %s, feed %s", qUtf8Printable(buildNumber()),
              updater.feedURL.absoluteString.UTF8String);
    }
    emit canCheckChanged();
    emit settingsChanged();
    emit lastCheckChanged();
#endif
}

bool AppUpdater::canCheck() const
{
#if defined(GS_HAVE_SPARKLE)
    return m_sparkle && m_sparkle->controller.updater.canCheckForUpdates;
#else
    return false;
#endif
}

bool AppUpdater::automaticChecks() const
{
#if defined(GS_HAVE_SPARKLE)
    return m_sparkle && m_sparkle->controller.updater.automaticallyChecksForUpdates;
#else
    return false;
#endif
}

void AppUpdater::setAutomaticChecks(bool on)
{
#if defined(GS_HAVE_SPARKLE)
    if (m_sparkle && automaticChecks() != on) {
        m_sparkle->controller.updater.automaticallyChecksForUpdates = on;
        emit settingsChanged();
    }
#else
    Q_UNUSED(on)
#endif
}

bool AppUpdater::automaticDownloads() const
{
#if defined(GS_HAVE_SPARKLE)
    return m_sparkle && m_sparkle->controller.updater.automaticallyDownloadsUpdates;
#else
    return false;
#endif
}

void AppUpdater::setAutomaticDownloads(bool on)
{
#if defined(GS_HAVE_SPARKLE)
    if (m_sparkle && automaticDownloads() != on) {
        m_sparkle->controller.updater.automaticallyDownloadsUpdates = on;
        emit settingsChanged();
    }
#else
    Q_UNUSED(on)
#endif
}

QDateTime AppUpdater::lastCheck() const
{
#if defined(GS_HAVE_SPARKLE)
    if (m_sparkle) {
        if (NSDate* date = m_sparkle->controller.updater.lastUpdateCheckDate) {
            return QDateTime::fromNSDate(date);
        }
    }
#endif
    return {};
}

QString AppUpdater::buildNumber()
{
    // CFBundleVersion, from GS_BUILD_NUMBER: read from the bundle so a new number changes only Info.plist.
    const id version = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleVersion"];
    return [version isKindOfClass:NSString.class] ? QString::fromNSString((NSString*)version) : QString();
}

void AppUpdater::checkForUpdates()
{
#if defined(GS_HAVE_SPARKLE)
    if (canCheck()) {
        [m_sparkle->controller checkForUpdates:nil];
    }
#endif
}

}
