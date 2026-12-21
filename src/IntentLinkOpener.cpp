#include "IntentLinkOpener.h"

#include <QProcess>
#include <QProcessEnvironment>
#include <QRegularExpression>

namespace IntentLinkOpener {

namespace {
constexpr int kMaxLength = 8192;
} // namespace

bool isIntentLink(const QString& url)
{
    static const QRegularExpression grammar(QStringLiteral(
        "^basecamp://(?:intent/[a-z][a-z0-9_]*(?:\\.[a-z][a-z0-9_]*){1,3}(?:\\?p=[A-Za-z0-9_-]*={0,2})?"
        "|app/[a-z][a-z0-9_]{0,63})$"));
    return url.size() <= kMaxLength && grammar.match(url).hasMatch();
}

QStringList openerEnvironment(const QStringList& environment)
{
    static const QStringList dropped = {
        QStringLiteral("LD_PRELOAD="),       QStringLiteral("LD_LIBRARY_PATH="),
        QStringLiteral("QT_PLUGIN_PATH="),   QStringLiteral("QML2_IMPORT_PATH="),
        QStringLiteral("QML_IMPORT_PATH="),  QStringLiteral("APPDIR="),
        QStringLiteral("APPIMAGE="),         QStringLiteral("ARGV0="),
        QStringLiteral("OWD="),              QStringLiteral("__BUNDLE_REAL_EXE="),
    };
    QStringList kept;
    for (const QString& entry : environment) {
        bool drop = false;
        for (const QString& prefix : dropped)
            drop = drop || entry.startsWith(prefix);
        if (!drop)
            kept.append(entry);
    }
    return kept;
}

Result open(const QString& url)
{
    if (!isIntentLink(url))
        return {false, QStringLiteral("this isn't a Basecamp link Chat can open")};

#if defined(Q_OS_MACOS)
    const QString program = QStringLiteral("open");
    const QStringList arguments = {url};
#elif defined(Q_OS_WIN)
    // The URL is checked above to hold no spaces or quotes, so it is one argument.
    const QString program = QStringLiteral("rundll32");
    const QStringList arguments = {QStringLiteral("url.dll,FileProtocolHandler"), url};
#else
    const QString program = QStringLiteral("xdg-open");
    const QStringList arguments = {url};
#endif

    QProcess opener;
    opener.setProgram(program);
    opener.setArguments(arguments);
    opener.setEnvironment(openerEnvironment(QProcessEnvironment::systemEnvironment().toStringList()));
    opener.setStandardOutputFile(QProcess::nullDevice());
    opener.setStandardErrorFile(QProcess::nullDevice());
    if (!opener.startDetached())
        return {false, QStringLiteral("%1 could not be started").arg(program)};
    return {true, {}};
}

} // namespace IntentLinkOpener
