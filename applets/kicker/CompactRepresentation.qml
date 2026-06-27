/*
    SPDX-FileCopyrightText: 2013-2014 Eike Hein <hein@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.private.kicker as Kicker

Item {
    id: root

    readonly property bool isDash: Plasmoid.pluginName === "org.kde.plasma.kickerdash"
    readonly property bool inPanel: (Plasmoid.formFactor === PlasmaCore.Types.Vertical || Plasmoid.formFactor === PlasmaCore.Types.Horizontal)
    readonly property bool vertical: (inPanel ? Plasmoid.formFactor === PlasmaCore.Types.Vertical : parent?.height > parent?.width)
    readonly property bool useCustomButtonImage: Plasmoid.configuration.useCustomButtonImage

    property string toolTipSubText: ""
    property Component dashWindowComponent
    readonly property Kicker.DashboardWindow dashWindow: isDash && dashWindowComponent && dashWindowComponent.status === Component.Ready
        ? dashWindowComponent.createObject(root, { visualParent: root }) as Kicker.DashboardWindow : null

    onWidthChanged: updateSizeHints()
    onHeightChanged: updateSizeHints()

    function updateSizeHints(): void {
        let iconRatio = 0;
        if (buttonIcon.visible) {
            iconRatio = 1;
        } else if (imageFallback.visible) {
            iconRatio = imageFallback.implicitWidth / imageFallback.implicitHeight;
        }

        let labelRatio = 0;
        if (label.visible) {
            if (vertical) {
                labelRatio = Math.max(label.contentWidth, parent?.width) / label.contentHeight;
            } else {
                labelRatio = label.contentWidth / Math.max(label.contentHeight, parent?.height);
            }
        }

        if (vertical) {
            let scaledHeight = 0;
            let labelHeight = 0;
            if (iconRatio !== 0) {
                scaledHeight = parent?.width / iconRatio;
            }
            if (labelRatio !== 0) {
                labelHeight += parent?.width / labelRatio;
                scaledHeight += labelHeight;
                scaledHeight += label.Layout.topMargin + label.Layout.bottomMargin;
            }
            root.Layout.minimumWidth = -1;
            root.Layout.minimumHeight = inPanel ? scaledHeight : -1;
            root.Layout.maximumWidth = Kirigami.Units.iconSizes.huge;
            root.Layout.maximumHeight = scaledHeight;
            root.Layout.preferredWidth = parent?.width;
            root.Layout.preferredHeight = scaledHeight;
            label.Layout.preferredWidth = parent?.width;
            label.Layout.preferredHeight = labelHeight;
        } else {
            let scaledWidth = 0;
            let labelWidth = 0;
            if (iconRatio !== 0) {
                scaledWidth = parent?.height * iconRatio;
            }
            if (labelRatio !== 0) {
                labelWidth += parent?.height * labelRatio;
                scaledWidth += labelWidth;
                scaledWidth += label.Layout.leftMargin + label.Layout.rightMargin;
            }
            root.Layout.minimumWidth = inPanel ? scaledWidth : -1;
            root.Layout.minimumHeight = -1;
            root.Layout.maximumWidth = scaledWidth;
            root.Layout.maximumHeight = Kirigami.Units.iconSizes.huge;
            root.Layout.preferredWidth = scaledWidth;
            root.Layout.preferredHeight = parent?.height;
            label.Layout.preferredWidth = labelWidth;
            label.Layout.preferredHeight = parent?.height;
        }
    }

    GridLayout {
        flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        anchors.fill: parent
        rowSpacing: 0
        columnSpacing: 0

        Kirigami.Icon {
            id: buttonIcon

            active: mouseArea.containsMouse
            source: root.useCustomButtonImage ? Plasmoid.configuration.customButtonImage : Plasmoid.configuration.icon
            visible: valid && !imageFallback.visible

            // A custom icon could also be rectangular, but Kirigami.Icon only supports square ones.
            // If a square, custom, icon is given, we load it using Kirigami.Icon and round it to
            // the nearest icon size again to avoid scaling artifacts.
            roundToIconSize: true

            onSourceChanged: root.updateSizeHints()
            onVisibleChanged: root.updateSizeHints()

            Layout.fillWidth: root.vertical
            Layout.fillHeight: !root.vertical
            Layout.preferredWidth: root.vertical ? -1 : height * implicitWidth / implicitHeight
            Layout.preferredHeight: !root.vertical ? -1 : width * implicitHeight / implicitWidth
            Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter
        }

        Image {
            id: imageFallback

            readonly property double aspectRatio: root.vertical
                ? implicitHeight / implicitWidth
                : implicitWidth / implicitHeight

            visible: root.useCustomButtonImage && status == Image.Ready && aspectRatio !== 1 && source !== ""
            mipmap: true

            source: Plasmoid.icon.startsWith("/") ? "file:" + Plasmoid.icon.split("/").map(encodeURIComponent).join("/") : ""
            onSourceChanged: root.updateSizeHints()
            onVisibleChanged: root.updateSizeHints()

            fillMode: Image.PreserveAspectFit

            Layout.fillWidth: root.vertical
            Layout.fillHeight: !root.vertical
            Layout.preferredWidth: root.vertical ? -1 : height * implicitWidth / implicitHeight
            Layout.preferredHeight: !root.vertical ? -1 : width * implicitHeight / implicitWidth
            Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter
        }

        Label {
            id: label

            onTextChanged: root.updateSizeHints()
            onVisibleChanged: root.updateSizeHints()

            Layout.fillWidth: root.vertical
            Layout.fillHeight: !root.vertical
            Layout.topMargin: root.vertical ? Kirigami.Units.smallSpacing : 0
            Layout.bottomMargin: root.vertical ? Kirigami.Units.smallSpacing : 0
            Layout.leftMargin: !root.vertical ? Kirigami.Units.smallSpacing : 0
            Layout.rightMargin: !root.vertical ? Kirigami.Units.smallSpacing : 0
            Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter

            text: Plasmoid.configuration.menuLabel
            textFormat: Text.StyledText
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.NoWrap
            fontSizeMode: !root.vertical ? Text.VerticalFit : Text.HorizontalFit
            font.pixelSize: Kirigami.Units.iconSizes.roundedIconSize(Kirigami.Units.gridUnit * 2)
            minimumPointSize: Kirigami.Theme.smallFont.pointSize
            visible: text !== ""
        }
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent

        property bool wasExpanded: false;

        activeFocusOnTab: true
        hoverEnabled: !root.dashWindow || !root.dashWindow.visible

        Keys.onReturnPressed: Plasmoid.activated()
        Keys.onEnterPressed: Plasmoid.activated()
        Keys.onSpacePressed: Plasmoid.activated()
        Keys.onSelectPressed: Plasmoid.activated()

        Accessible.name: Plasmoid.title
        Accessible.description: root.toolTipSubText
        Accessible.role: Accessible.Button

        onPressed: mouse => {
            if (!root.isDash) {
                wasExpanded = kicker.expanded
            }
        }

        onClicked: mouse => {
            if (root.isDash) {
                root.dashWindow.toggle();
            } else {
                kicker.expanded = !wasExpanded;
            }
        }
    }

    Connections {
        target: Plasmoid
        enabled: root.isDash && root.dashWindow !== null

        function onActivated(): void {
            root.dashWindow.toggle();
        }
    }
}
