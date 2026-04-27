/*
    SPDX-FileCopyrightText: 2026 Ramil Nurmanov <ramil2004nur@gmail.com>

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/

pragma ComponentBehavior: Bound

import QtQuick

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.private.desktopcontainment.folder as Folder

Item {
    id: impl

    property bool blank: false
    property bool selected: false
    property bool isDir: true
    property string name: i18nc("@label", "Overflow...")
    property var decoration: "folder"

    property url folderUrl: Plasmoid.configuration.url
    property int externalMaxVisible: -1
    property var externalPositioner: null
    property int iconSize: Kirigami.Units.iconSizes.medium

    property var popupDialog: null
    property Component folderViewDialogComponent: Qt.createComponent("FolderViewDialog.qml", Qt.Asynchronous, root)
    readonly property bool hovered: clickArea.containsMouse

    function openPopup() {
        if (popupDialog) {
            if (popupDialog.visible) {
                closePopup();
                return;
            }
            popupDialog.visible = true;
            return;
        }

        if (folderViewDialogComponent.status === Component.Error) {
            console.warn("OverflowDelegate: FolderViewDialog component failed to load:", folderViewDialogComponent.errorString());
            return;
        }
        if (folderViewDialogComponent.status !== Component.Ready) {
            return;
        }

        popupDialog = folderViewDialogComponent.createObject(impl);

        if (!popupDialog) {
            return;
        }

        popupDialog.visualParent = overflowIconContainer;
        popupDialog.url = folderUrl;
        popupDialog.externalMaxVisible = Qt.binding(() => impl.externalMaxVisible);
        popupDialog.externalPositioner = externalPositioner;
        popupDialog.viewMode = Folder.Positioner.OverflowDialogView;
        popupDialog.visible = true;
    }

    function closePopup() {
        if (popupDialog && popupDialog.allowClosing) {
            popupDialog.requestDestroy();
            popupDialog = null;
        }
    }

    onVisibleChanged: {
        if (!visible) {
            closePopup();
        }
    }

    onHoveredChanged: {
        if (!hovered && popupDialog !== null && !popupDialog.containsMouse) {
            closePopup();
        }
    }

    Connections {
        target: popupDialog

        function onContainsMouseChanged() {
            if (popupDialog !== null && !popupDialog.containsMouse && !hovered) {
                closePopup();
            }
        }

        function onAboutToBeDestroyed() {
            impl.popupDialog = null;
        }
    }

    Item {
        id: overflowIconContainer

        anchors.top: parent.top
        anchors.topMargin: Kirigami.Units.smallSpacing
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 2 * Kirigami.Units.smallSpacing
        height: iconSize
        clip: true

        Kirigami.Icon {
            anchors.fill: parent
            source: "folder-open"
        }

        Kirigami.Icon {
            width: Math.min(parent.width, parent.height) * 0.30
            height: width
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 5 * Kirigami.Units.smallSpacing
            anchors.bottomMargin: 2 * Kirigami.Units.smallSpacing
            source: "document-duplicate-symbolic"
        }
    }

    PlasmaExtras.ShadowedLabel {
        anchors {
            top: overflowIconContainer.bottom
            left: parent.left
            right: parent.right
            margins: Kirigami.Units.smallSpacing
        }
        text: impl.name
        font.italic: true
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignBottom
        elide: Text.ElideRight
        wrapMode: Text.WordWrap
        maximumLineCount: 2
    }

    MouseArea {
        id: clickArea
        anchors.fill: parent
        hoverEnabled: true
        onClicked: impl.openPopup()
    }

    PlasmaCore.ToolTipArea {
        id: toolTip
        anchors.fill: parent
        mainText: i18nc("@info:tooltip", "Overflow items")
        subText: i18nc("@info:tooltip", "Click to view hidden desktop items")
    }
}