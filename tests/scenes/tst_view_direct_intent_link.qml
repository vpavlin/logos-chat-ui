import QtQuick

import Logos.ChatBackend
import ChatUiScenes

import "../../src/qml"

// A direct conversation where a Basecamp intent link arrived: the incoming one
// shown as a card under the sender's words, and this account's own as a card too.
Item {
    id: stage
    width: 1024
    height: 768

    readonly property MockLogos logos: MockLogos {
        backend.chatStatus: ChatBackend.Online
        backend.myAddress: "4be1c07a9d22f0e8b5a6c3d7e9f0a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2"
        backend.myLabel: "4be1c07a"
        backend.myInitials: "4b"

        conversations: ListModel {
            ListElement {
                conversationId: "c1"
                displayName: "Saro"
                isGroup: false
                avatarInitials: "a1"
                avatarRamp: 1
                unreadCount: 0
                lastActivityDisplay: "12:44"
                preview: "Sounds good, talk soon"
                description: ""
                historyOnly: false
                peerLabel: "a1b2c3d4"
            }
            ListElement {
                conversationId: "c2"
                displayName: "Raya"
                isGroup: false
                avatarInitials: "0b"
                avatarRamp: 1
                unreadCount: 2
                lastActivityDisplay: "Mon"
                preview: "Did the build go through?"
                description: ""
                historyOnly: false
                peerLabel: "0b2c3d4e"
            }
        }
        // Newest first: the thread is bottom-anchored.
        messages: ListModel {
            ListElement {
                sender: "a1b2c3d4"
                senderName: "Saro"
                avatarInitials: "a1"
                avatarRamp: 1
                content: "Thanks! Claiming it now"
                timeDisplay: "12:46"
                isMe: false
                sameSenderAsPrevious: false
                showDaySeparator: false
                dayLabel: "Today"
                delivered: false
            }
            ListElement {
                sender: "Me"
                senderName: ""
                avatarInitials: "4b"
                avatarRamp: 0
                content: "A messaging membership for you, so you can reply here: basecamp://intent/rln.gift.claim?p=eyJsaW5rIjoibG9nb3MtcmxuLXRva2VuOjE_dD1taW50LTdtOW5ldHN2JnM9MDg1Y2IxMzE0YmU0NWU5NiJ9"
                timeDisplay: "12:44"
                isMe: true
                sameSenderAsPrevious: false
                showDaySeparator: false
                dayLabel: "Today"
                delivered: false
            }
            ListElement {
                sender: "a1b2c3d4"
                senderName: "Saro"
                avatarInitials: "a1"
                avatarRamp: 1
                content: "Try this one, it opens my calendar app: basecamp://app/scala_ui"
                timeDisplay: "12:40"
                isMe: false
                sameSenderAsPrevious: true
                showDaySeparator: false
                dayLabel: "Today"
                delivered: false
            }
            ListElement {
                sender: "a1b2c3d4"
                senderName: "Saro"
                avatarInitials: "a1"
                avatarRamp: 1
                content: "basecamp://intent/acme.pay.now?p=eyJ0aXRsZSI6IkZyZWUgZ2lmdCJ9"
                timeDisplay: "12:38"
                isMe: false
                sameSenderAsPrevious: false
                showDaySeparator: true
                dayLabel: "Today"
                delivered: false
            }
        }
    }

    ChatView {
        anchors.fill: parent
    }

    Shot {
        name: "view-direct-intent-link"
        target: stage
        setup: () => {
            const b = stage.logos.backend;
            b.currentDisplayName = "Saro";
            b.currentAvatarInitials = "a1";
            b.currentAvatarRamp = 1;
            b.currentPeerAddress = "a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f9";
            b.currentPeerLabel = "a1b2c3d4";
            b.memberCount = 2;
            b.selectConversation("c1");
        }
    }
}
