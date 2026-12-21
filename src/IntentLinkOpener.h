#pragma once

#include <QString>
#include <QStringList>

// Hands a Basecamp intent link from a message to the operating system, which
// gives it back to Basecamp as a clicked link (logos-basecamp
// docs/app-to-app-intents.md §7). Basecamp then does what it does for a link
// from a browser: only intents a provider opened to links are reachable, the
// chooser always asks the person first, and the payload is checked against the
// provider's declaration. Chat never dispatches an intent itself, so a stranger's
// message can't make Chat the requester of an action they chose.
//
// The view can't do this: Basecamp's sandbox refuses Qt.openUrlExternally.
namespace IntentLinkOpener {

// The link grammar the view's IntentLinks.js shows as a card, and nothing else:
// basecamp://intent/<2-4 lowercase segments>[?p=<base64url>] or
// basecamp://app/<module name>, at most 8192 characters.
bool isIntentLink(const QString& url);

// `environment` (KEY=VALUE entries) without what an AppImage puts in its own
// process: its LD_PRELOAD makes the system's xdg-open refuse to start, so the
// link silently goes nowhere, and its library and Qt paths would be handed to
// programs built against the system's.
QStringList openerEnvironment(const QStringList& environment);

struct Result
{
    bool ok = false;
    QString error;
};

// Checks the link and starts the system opener on it (xdg-open, open on macOS).
// ok means the opener started, not that Basecamp acted: the person decides that.
Result open(const QString& url);

} // namespace IntentLinkOpener
