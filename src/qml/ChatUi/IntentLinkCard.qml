import QtQuick
import QtQuick.Layouts

import Logos.Theme
import Logos.Controls
import Logos.Icons

import "IntentLinks.js" as IntentLinks

// A Basecamp intent link in a message, shown as what it does instead of as a
// base64 blob. The title comes from Chat's table of well-known intents, never
// from the link; the raw intent name under it is the part a sender can't dress
// up. A click only hands the link to Basecamp, which asks which app to use
// before anything happens. Standalone: the owner wires `openRequested`.
Rectangle {
    id: root

    // One entry of IntentLinks.find(): {url, kind, name, params, paramsValid}.
    required property var link
    // Inside this account's own bubble, which is filled with the accent colour.
    property bool onAccent: false
    // "" until clicked, then "sent" or "failed".
    property string openState: ""
    property string openError: ""
    property bool linkShown: false

    readonly property var description: IntentLinks.describe(root.link)
    readonly property bool usable: root.link.paramsValid
    readonly property color ink: root.onAccent ? ChatTheme.bubbleOwnText : Theme.palette.text
    readonly property color subInk: root.onAccent ? Theme.colors.getColor(ChatTheme.bubbleOwnText, 0.65) : Theme.palette.textSecondary

    signal openRequested(string url)

    objectName: "intentLinkCard"
    implicitWidth: Math.max(280, column.implicitWidth + 2 * Theme.spacing.medium)
    implicitHeight: column.implicitHeight + 2 * Theme.spacing.medium
    radius: Theme.spacing.radiusLarge
    color: root.onAccent ? Qt.rgba(0, 0, 0, 0.10) : Theme.palette.backgroundTertiary
    border.width: 1
    border.color: root.onAccent ? Qt.rgba(0, 0, 0, 0.18) : Theme.palette.borderSubtle

    Accessible.role: Accessible.Grouping
    Accessible.name: root.description.title

    ColumnLayout {
        id: column
        anchors.fill: parent
        anchors.margins: Theme.spacing.medium
        spacing: Theme.spacing.small

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.small

            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                Layout.alignment: Qt.AlignTop
                radius: Theme.spacing.radiusSmall
                color: root.onAccent ? Qt.rgba(0, 0, 0, 0.16) : Theme.palette.primarySoft

                LogosIcon {
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    source: LogosIcons.arrowRight
                    color: root.onAccent ? ChatTheme.bubbleOwnText : Theme.palette.primary
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                LogosText {
                    objectName: "intentLinkTitle"
                    Layout.fillWidth: true
                    text: root.description.title
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: root.ink
                    font.pixelSize: Theme.typography.primaryText
                    font.weight: Theme.typography.weightMedium
                }

                LogosText {
                    objectName: "intentLinkName"
                    Layout.fillWidth: true
                    text: qsTr("%1 · opens in Basecamp").arg(root.description.name)
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.subInk
                    font.family: Theme.typography.mono
                    font.pixelSize: Theme.typography.secondaryText
                }
            }
        }

        LogosText {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.usable ? root.description.detail : qsTr("This link is damaged, so it can't be opened.")
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            color: root.usable ? root.subInk : (root.onAccent ? root.ink : Theme.palette.error)
            font.pixelSize: Theme.typography.secondaryText
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.medium

            LogosButton {
                objectName: "intentLinkOpenButton"
                compact: true
                variant: root.onAccent ? LogosButton.Variant.Secondary : LogosButton.Variant.Primary
                enabled: root.usable
                text: qsTr("Open in Basecamp…")
                onClicked: root.openRequested(root.link.url)
            }

            Item {
                Layout.fillWidth: true
            }

            LogosText {
                objectName: "intentLinkShowToggle"
                text: root.linkShown ? qsTr("Hide link") : qsTr("Show link")
                color: root.subInk
                font.pixelSize: Theme.typography.secondaryText
                font.underline: showHover.hovered

                HoverHandler {
                    id: showHover
                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler {
                    onTapped: root.linkShown = !root.linkShown
                }
            }
        }

        LogosText {
            objectName: "intentLinkStatus"
            Layout.fillWidth: true
            text: root.openState === "sent" ? qsTr("Sent to Basecamp. Choose an app there to go on.") : root.openState === "failed" ? qsTr("Couldn't hand the link to Basecamp: %1").arg(root.openError) : qsTr("Basecamp asks which app to use before anything happens.")
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            color: root.openState === "failed" && !root.onAccent ? Theme.palette.error : root.subInk
            font.pixelSize: Theme.typography.secondaryText
        }

        SelectableText {
            objectName: "intentLinkUrl"
            Layout.fillWidth: true
            visible: root.linkShown
            text: root.link.url
            wrapMode: TextEdit.WrapAnywhere
            color: root.subInk
            font.family: Theme.typography.mono
            font.pixelSize: Theme.typography.secondaryText
        }
    }
}
