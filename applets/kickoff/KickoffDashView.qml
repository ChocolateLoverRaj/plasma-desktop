/*
    SPDX-FileCopyrightText: 2015 Eike Hein <hein@kde.org>
    SPDX-FileCopyrightText: 2021 Mikel Johnson <mikel5764@gmail.com>
    SPDX-FileCopyrightText: 2021 Noah Davis <noahadvs@gmail.com>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.private.kicker as Kicker

import org.kde.kirigami as Kirigami

// ScrollView makes it difficult to control implicit size using the contentItem.
// Using EmptyPage instead.
EmptyPage {
    id: root
    property var model
    property alias count: view.count
    property alias currentIndex: view.currentIndex
    property alias currentItem: view.currentItem
    property alias delegate: view.delegate
    property alias view: view

    clip: scrollView.height < scrollView.contentHeight

    leftPadding: kickoff.backgroundMetrics.leftPadding
    rightPadding: kickoff.backgroundMetrics.rightPadding

    header: MouseArea {
        implicitHeight: KickoffSingleton.listItemMetrics.margins.top
        hoverEnabled: true
        onEntered: {
            if (containsMouse) {
                const targetIndex = view.indexAt(mouseX + view.contentX, view.contentY)
                if (targetIndex >= 0) {
                    view.currentIndex = targetIndex
                    view.forceActiveFocus(Qt.MouseFocusReason)
                }
            }
        }
    }

    footer: MouseArea {
        implicitHeight: KickoffSingleton.listItemMetrics.margins.bottom
        hoverEnabled: true
        onEntered: {
            if (containsMouse) {
                const targetIndex = view.indexAt(mouseX + view.contentX, view.height + view.contentY - 1)
                if (targetIndex >= 0) {
                    view.currentIndex = targetIndex
                    view.forceActiveFocus(Qt.MouseFocusReason)
                }
            }
        }
    }

    Flickable {
        id: scrollView
        //anchors.fill: parent
        height: root.height - root.header.height - root.footer.height
        width: root.availableWidth
        implicitHeight: KickoffSingleton.gridCellSize * kickoff.minimumGridRowCount
        implicitWidth: KickoffSingleton.gridCellSize * kickoff.minimumGridRowCount + verticalScrollBar.implicitWidth
        contentWidth: width - verticalScrollBar.width
        contentHeight: dashLayout.implicitHeight
        clip: true

        property bool movedWithKeyboard: false
        property bool movedWithWheel: false


        function ensureVisible(item: Item): void {
            if (item) {
                const actualItemY = contentItem.mapFromItem(item, 0, 0).y
                const viewYPosition = (item.height <= contentItem.height)
                    ? Math.round(actualItemY + item.height - height)
                    : actualItemY

                if (actualItemY < contentY) {
                    contentY = Math.max(0, viewYPosition)
                } else if ((actualItemY + item.height) > (contentY + height)) {
                    contentY = Math.min(contentHeight - height, viewYPosition)
                }
                returnToBounds()
            }
        }


        PC3.ScrollBar.vertical: PC3.ScrollBar {
            id: verticalScrollBar
            parent: root
            z: 100
            height: root.height
            width: implicitWidth
            anchors.right: parent.right
            anchors.top: parent.top
        }

        ColumnLayout {
            id: dashLayout
            height: implicitHeight
            width: scrollView.width - verticalScrollBar.width
            PlasmaExtras.ListSectionHeader {
                Layout.fillWidth: true
                text: "Applications"
            }

            GridView {
                id: view
                interactive: false
                Layout.fillWidth: true
                implicitHeight: contentHeight
                cellHeight: KickoffSingleton.gridCellSize
                cellWidth: KickoffSingleton.gridCellSize
                readonly property int columns: Math.floor(availableWidth() / cellWidth)
                readonly property bool movedWithKeyboard: scrollView.movedWithKeyboard
                readonly property bool movedWithWheel: scrollView.movedWithWheel

                function availableWidth(): real {
                    return width - leftMargin - rightMargin;
                }
                onCurrentIndexChanged: if (currentIndex > -1) {
                    filesView.currentIndex = -1
                    folderView.currentIndex = -1
                }
                model: {
                    return root.model?.modelForRow(0)
                }
                delegate: KickoffGridDelegate {
                    width: KickoffSingleton.gridCellSize
                    showFavorite: true
                }

                function focusCurrentItem(event, focusReason) {
                    currentItem.forceActiveFocus(focusReason)
                    scrollView.ensureVisible(currentItem)
                    event.accepted = true
                }

                    Keys.onPressed: event => {
                        const targetX = currentItem ? currentItem.x : contentX
                        let targetY = currentItem ? currentItem.y : contentY
                        let targetIndex = currentIndex
                        // supports mirroring
                        const atLeft = currentIndex % columns === (Application.layoutDirection == Qt.RightToLeft ? columns - 1 : 0)
                        // at the beginning of a line
                        const isLeading = currentIndex % columns === 0
                        // at the top of a given column and in the top row
                        const atTop = currentIndex < columns
                        // supports mirroring
                        const atRight = currentIndex % columns === (Application.layoutDirection == Qt.RightToLeft ? 0 : columns - 1)
                        // at the end of a line
                        const isTrailing = currentIndex % columns === columns - 1
                        // at bottom of a given column, not necessarily in the last row
                        let atBottom = currentIndex >= count - columns
                        // Implements the keyboard navigation described in https://www.w3.org/TR/wai-aria-practices-1.2/#grid
                        if (count > 0 && (event.key == Qt.Key_Return || event.key == Qt.Key_Enter)) {
                            (root.currentItem as AbstractKickoffItemDelegate).action.triggered();
                            root.currentItem.forceActiveFocus(Qt.ShortcutFocusReason);
                            event.accepted = true;
                        } else if (count > 1) {
                            switch (event.key) {
                                case Qt.Key_Left: if (!atLeft && !kickoff.searchField.activeFocus) {
                                    moveCurrentIndexLeft()
                                    focusCurrentItem(event, Qt.BacktabFocusReason)
                                } break
                                case Qt.Key_H: if (!atLeft && !kickoff.searchField.activeFocus && event.modifiers & Qt.ControlModifier) {
                                    moveCurrentIndexLeft()
                                    focusCurrentItem(event, Qt.BacktabFocusReason)
                                } break
                                case Qt.Key_Up: if (!atTop) {
                                    moveCurrentIndexUp()
                                    focusCurrentItem(event, Qt.BacktabFocusReason)
                                } break
                                case Qt.Key_K: if (!atTop && event.modifiers & Qt.ControlModifier) {
                                    moveCurrentIndexUp()
                                    focusCurrentItem(event, Qt.BacktabFocusReason)
                                } break
                                case Qt.Key_Right: if (!atRight && !kickoff.searchField.activeFocus) {
                                    moveCurrentIndexRight()
                                    focusCurrentItem(event, Qt.TabFocusReason)
                                } break
                                case Qt.Key_L: if (!atRight && !kickoff.searchField.activeFocus && event.modifiers & Qt.ControlModifier) {
                                    moveCurrentIndexRight()
                                    focusCurrentItem(event, Qt.TabFocusReason)
                                } break
                                case Qt.Key_Down: if (!atBottom) {
                                    moveCurrentIndexDown()
                                    focusCurrentItem(event, Qt.TabFocusReason)
                                } else {
                                    filesView.forceActiveFocus(Qt.TabFocusReason)
                                    filesView.currentIndex = 0
                                    event.accepted = true
                                } break
                                case Qt.Key_J: if (!atBottom && event.modifiers & Qt.ControlModifier) {
                                    moveCurrentIndexDown()
                                    focusCurrentItem(event, Qt.TabFocusReason)
                                } break
                                case Qt.Key_Home: if (event.modifiers === Qt.ControlModifier && currentIndex !== 0) {
                                    currentIndex = 0
                                    focusCurrentItem(event, Qt.BacktabFocusReason)
                                } else if (!isLeading) {
                                    targetIndex -= currentIndex % columns
                                    currentIndex = Math.max(targetIndex, 0)
                                    focusCurrentItem(event, Qt.BacktabFocusReason)
                                } break
                                case Qt.Key_End: if (event.modifiers === Qt.ControlModifier && currentIndex !== count - 1) {
                                    currentIndex = count - 1
                                    focusCurrentItem(event, Qt.TabFocusReason)
                                } else if (!isTrailing) {
                                    targetIndex += columns - 1 - (currentIndex % columns)
                                    currentIndex = Math.min(targetIndex, count - 1)
                                    focusCurrentItem(event, Qt.TabFocusReason)
                                } break
                                case Qt.Key_PageUp: if (!atTop) {
                                    targetY = targetY - height + 1
                                    targetIndex = indexAt(targetX, targetY)
                                    // TODO: Find a more efficient, but accurate way to do this
                                    while (targetIndex === -1) {
                                        targetY += 1
                                        targetIndex = indexAt(targetX, targetY)
                                    }
                                    currentIndex = Math.max(targetIndex, 0)
                                    focusCurrentItem(event, Qt.BacktabFocusReason)
                                } break
                                case Qt.Key_PageDown: if (!atBottom) {
                                    targetY = targetY + height - 1
                                    targetIndex = indexAt(targetX, targetY)
                                    // TODO: Find a more efficient, but accurate way to do this
                                    while (targetIndex === -1) {
                                        targetY -= 1
                                        targetIndex = indexAt(targetX, targetY)
                                    }
                                    currentIndex = Math.min(targetIndex, count - 1)
                                    focusCurrentItem(event, Qt.TabFocusReason)
                                } break
                            }
                        }
                        scrollView.movedWithKeyboard = event.accepted
                        if (scrollView.movedWithKeyboard) {
                            movedWithKeyboardTimer.restart()
                        }
                    }


                Kirigami.WheelHandler {
                    id: wheelHandler
                    target: scrollView
                    filterMouseEvents: true
                    // `20 * Qt.styleHints.wheelScrollLines` is the default speed.
                    horizontalStepSize: 20 * Qt.styleHints.wheelScrollLines
                    verticalStepSize: 20 * Qt.styleHints.wheelScrollLines

                    onWheel: wheel => {
                        scrollView.movedWithWheel = true
                        scrollView.movedWithKeyboard = false
                        movedWithWheelTimer.restart()
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Keys.onUpPressed: {
                    const extraItems = view.count % view.columns
                    view.forceActiveFocus(Qt.TabFocusReason)
                    view.currentIndex = Math.min(extraItems === 0 ? view.count - view.columns : view.count - extraItems)
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop | Qt.AlignLeft
                    PlasmaExtras.ListSectionHeader  {
                        Layout.fillWidth: true
                        text: "Files"
                    }
                    ListView {
                        id: filesView
                        readonly property bool movedWithKeyboard: scrollView.movedWithKeyboard
                        readonly property bool movedWithWheel: scrollView.movedWithWheel
                        Layout.fillWidth: true
                        currentIndex: -1
                        implicitHeight: contentHeight
                        implicitWidth: Math.round(scrollView.implicitWidth / 2)
                        model: root.model?.modelForRow(1)
                        onCurrentIndexChanged: if (currentIndex > -1) {
                            view.currentIndex = -1
                            folderView.currentIndex = -1
                        }
                        delegate: KickoffListDelegate {
                            width: filesView.width
                            showFavorite: true
                        }
                        Keys.onRightPressed: {
                            folderView.currentIndex = Math.min(folderView.count -1, currentIndex)
                            folderView.forceActiveFocus(Qt.TabFocusReason)
                        }
                        Keys.onUpPressed: event => {
                            if (currentIndex > 0) {
                                decrementCurrentIndex()
                                scrollView.ensureVisible(currentItem)
                            } else {
                                event.accepted = false
                            }
                        }
                        Keys.onDownPressed: event => {
                            if (currentIndex < (count - 1)) {
                                incrementCurrentIndex()
                                scrollView.ensureVisible(currentItem)
                            } else {
                                event.accepted = false
                            }
                        }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop | Qt.AlignLeft
                    PlasmaExtras.ListSectionHeader {
                        Layout.fillWidth: true
                        text: "Folders"
                    }
                    ListView {
                        id: folderView
                        readonly property bool movedWithKeyboard: scrollView.movedWithKeyboard
                        readonly property bool movedWithWheel: scrollView.movedWithWheel
                        Layout.fillWidth: true
                        implicitHeight: contentHeight
                        implicitWidth: Math.round(scrollView.implicitWidth / 2)
                        currentIndex: -1
                        model: root.model?.modelForRow(2)
                        delegate: KickoffListDelegate {
                            width: folderView.width
                            showFavorite: true
                        }
                        onCurrentIndexChanged: if (currentIndex > -1) {
                            view.currentIndex = -1
                            filesView.currentIndex = -1
                        }
                        Keys.onLeftPressed: {
                            filesView.currentIndex = Math.min(filesView.count -1, currentIndex)
                            filesView.forceActiveFocus(Qt.TabFocusReason)
                        }
                        Keys.onUpPressed: event => {
                            if (currentIndex > 0) {
                                decrementCurrentIndex()
                                scrollView.ensureVisible(currentItem)
                            } else {
                                event.accepted = false
                            }
                        }
                        Keys.onDownPressed: event => {
                            if (currentIndex < (count - 1)) {
                                incrementCurrentIndex()
                                scrollView.ensureVisible(currentItem)
                            } else {
                                event.accepted = false
                            }
                        }
                    }
                }
            }
        }

        // Used to block hover events temporarily after using keyboard navigation.
        // If you have one hand on the touch pad or mouse and another hand on the keyboard,
        // it's easy to accidentally reset the highlight/focus position to the mouse position.
        Timer {
            id: movedWithKeyboardTimer
            interval: 200
            onTriggered: scrollView.movedWithKeyboard = false
        }

        Timer {
            id: movedWithWheelTimer
            interval: 200
            onTriggered: scrollView.movedWithWheel = false
        }
    }
}
