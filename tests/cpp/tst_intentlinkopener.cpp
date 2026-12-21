#include <QTest>

#include "IntentLinkOpener.h"

// The grammar decides what a message can hand to the operating system, so it is
// tested against what an attacker would try, not only against good links.
class TestIntentLinkOpener : public QObject
{
    Q_OBJECT

private slots:
    void acceptsIntentAndAppLinks_data();
    void acceptsIntentAndAppLinks();
    void refusesEverythingElse_data();
    void refusesEverythingElse();
    void refusesOverlongLinks();
    void dropsTheAppImageEnvironment();
    void openRefusesWithoutStartingAnything();
};

void TestIntentLinkOpener::acceptsIntentAndAppLinks_data()
{
    QTest::addColumn<QString>("url");
    QTest::newRow("intent with payload") << QStringLiteral("basecamp://intent/rln.gift.claim?p=eyJsaW5rIjoieCJ9");
    QTest::newRow("intent, padded payload") << QStringLiteral("basecamp://intent/wallet.send?p=eyJhIjoxfQ==");
    QTest::newRow("intent without payload") << QStringLiteral("basecamp://intent/basecamp.settings.open");
    QTest::newRow("four segments") << QStringLiteral("basecamp://intent/a.b.c.d");
    QTest::newRow("app") << QStringLiteral("basecamp://app/chat_ui");
}

void TestIntentLinkOpener::acceptsIntentAndAppLinks()
{
    QFETCH(QString, url);
    QVERIFY(IntentLinkOpener::isIntentLink(url));
}

void TestIntentLinkOpener::refusesEverythingElse_data()
{
    QTest::addColumn<QString>("url");
    QTest::newRow("web") << QStringLiteral("https://example.com/");
    QTest::newRow("file") << QStringLiteral("file:///etc/passwd");
    QTest::newRow("other scheme") << QStringLiteral("logos-rln-token:1?t=x");
    QTest::newRow("bare scheme") << QStringLiteral("basecamp://");
    QTest::newRow("one segment") << QStringLiteral("basecamp://intent/wallet");
    QTest::newRow("five segments") << QStringLiteral("basecamp://intent/a.b.c.d.e");
    QTest::newRow("uppercase name") << QStringLiteral("basecamp://intent/Wallet.send");
    QTest::newRow("other query key") << QStringLiteral("basecamp://intent/wallet.send?amount=1");
    QTest::newRow("second query key") << QStringLiteral("basecamp://intent/wallet.send?p=eyJ9&x=1");
    QTest::newRow("space") << QStringLiteral("basecamp://intent/wallet.send?p=ey J9");
    QTest::newRow("newline") << QStringLiteral("basecamp://intent/wallet.send\n--flag");
    QTest::newRow("leading text") << QStringLiteral(" basecamp://app/chat_ui");
    QTest::newRow("app with payload") << QStringLiteral("basecamp://app/chat_ui?p=eyJ9");
    QTest::newRow("app with dash flag") << QStringLiteral("basecamp://app/-x");
    QTest::newRow("path traversal") << QStringLiteral("basecamp://app/../x");
    QTest::newRow("standard base64") << QStringLiteral("basecamp://intent/wallet.send?p=a+b/c");
}

void TestIntentLinkOpener::refusesEverythingElse()
{
    QFETCH(QString, url);
    QVERIFY(!IntentLinkOpener::isIntentLink(url));
}

void TestIntentLinkOpener::refusesOverlongLinks()
{
    const QString head = QStringLiteral("basecamp://intent/rln.gift.claim?p=");
    QVERIFY(IntentLinkOpener::isIntentLink(head + QString(8192 - head.size(), QLatin1Char('A'))));
    QVERIFY(!IntentLinkOpener::isIntentLink(head + QString(8193 - head.size(), QLatin1Char('A'))));
}

void TestIntentLinkOpener::dropsTheAppImageEnvironment()
{
    const QStringList kept = IntentLinkOpener::openerEnvironment({
        QStringLiteral("HOME=/home/a"),
        QStringLiteral("LD_PRELOAD=/tmp/.mount/x.so"),
        QStringLiteral("LD_LIBRARY_PATH=/tmp/.mount/lib"),
        QStringLiteral("APPIMAGE=/home/a/bc.AppImage"),
        QStringLiteral("DISPLAY=:0"),
        QStringLiteral("QT_PLUGIN_PATH=/tmp/.mount/plugins"),
        QStringLiteral("LD_PRELOADX=kept, only the exact name is dropped"),
    });
    QCOMPARE(kept, QStringList({QStringLiteral("HOME=/home/a"), QStringLiteral("DISPLAY=:0"),
                                QStringLiteral("LD_PRELOADX=kept, only the exact name is dropped")}));
}

void TestIntentLinkOpener::openRefusesWithoutStartingAnything()
{
    const IntentLinkOpener::Result r = IntentLinkOpener::open(QStringLiteral("https://example.com/"));
    QVERIFY(!r.ok);
    QVERIFY(!r.error.isEmpty());
}

QTEST_GUILESS_MAIN(TestIntentLinkOpener)
#include "tst_intentlinkopener.moc"
