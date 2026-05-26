/*
    SPDX-FileCopyrightText: 2024 Ramil Nurmanov <ramil2004nur@gmail.com>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick

import org.kde.kirigami as Kirigami
import org.kde.plasma.extras as PlasmaExtras

import org.kde.private.desktopcontainment.folder as Folder

Item {
    id: root

    required property int overflowCount
    required property int iconSize
    required property Folder.FolderModel folderDir
    required property Folder.Positioner folderPositioner

    property Folder.SubDialog overflowDialog: null

    onOverflowCountChanged: {
        if (overflowCount === 0) {
            closeDialog()
        }
    }
    
    function closeDialog() {
        if (overflowDialog !== null) {
            overflowDialog.destroy();
            overflowDialog = null;
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Kirigami.Theme.highlightColor, btnMouseArea.containsMouse ? 0.3 : 0.0)
        border.color: Qt.alpha(Kirigami.Theme.highlightColor, btnMouseArea.containsMouse ? 0.6 : 0.0)
        border.width: 1
        radius: Kirigami.Units.cornerRadius
        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
        Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }

    Item {
        id: iconContainer
        anchors.top: parent.top
        anchors.topMargin: Kirigami.Units.smallSpacing
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.iconSize
        height: root.iconSize

        Kirigami.Icon {
            anchors.fill: parent
            source: "folder-open"
            animated: false
        }

        Kirigami.Icon {
            width: Math.min(parent.width, parent.height) * 0.30
            height: width
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: Kirigami.Units.smallSpacing
            anchors.bottomMargin: Kirigami.Units.smallSpacing
            source: "document-duplicate-symbolic"
            animated: false
        }
    }

    PlasmaExtras.ShadowedLabel {
        anchors {
            top: iconContainer.bottom
            left: parent.left
            right: parent.right
            margins: Kirigami.Units.smallSpacing
        }
        text: i18n("Overflow...")
        font.italic: true
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignTop
        elide: Text.ElideRight
        wrapMode: Text.WordWrap
        maximumLineCount: 2
    }

    MouseArea {
        id: btnMouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        enabled: root.overflowCount > 0
        onClicked: {
            if (root.overflowDialog === null) {
                root.overflowDialog = overflowDialogComponent.createObject(root);
                root.overflowDialog.visualParent = root;
                root.overflowDialog.visible = true;
            } else {
                root.closeDialog();
            }
        }
    }

    Component {
        id: overflowDialogComponent

        OverflowDialogView {
            folderDir: root.folderDir
            folderPositioner: root.folderPositioner
        }
    }
}
