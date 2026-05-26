/*
    SPDX-FileCopyrightText: 2024 Ramil Nurmanov <ramil2004nur@gmail.com>

    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Window

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrolsaddons

import org.kde.private.desktopcontainment.folder as Folder
import "code/FolderTools.js" as FolderTools

Folder.SubDialog {
    id: dialog

    visible: false

    required property Folder.FolderModel folderDir
    required property Folder.Positioner folderPositioner

    property Item rubberBand: null

    location: PlasmaCore.Types.Floating
    hideOnWindowDeactivate: allowClosing

    onVisibleChanged: {
        if (!visible) {
            dialog.folderDir.clearSelection()
        }
    }

    mainItem: FocusScope {
        id: content

        readonly property int iconSize: FolderTools.iconSizeFromTheme(Plasmoid.configuration.iconSize)
        readonly property int cellWidth: iconSize + Kirigami.Units.gridUnit * 2 + Kirigami.Units.smallSpacing * 2
        readonly property int cellHeight: iconSize + Kirigami.Units.gridUnit * 2 + Kirigami.Units.largeSpacing * 2
        readonly property int columns: 3
        readonly property int maxVisibleRows: 2

        implicitWidth: content.columns * content.cellWidth + Kirigami.Units.gridUnit
        implicitHeight: content.maxVisibleRows * content.cellHeight

        Folder.OverflowModel {
            id: overflowModel
            positioner: dialog.folderPositioner
            onCountChanged: {
                if (count === 0) {
                    dialog.visible = false
                }
            }
        }

        Connections {
            target: dialog.folderDir
            function onSelectionDone() {
                listener.generateDragImages()
            }
        }

        MouseEventListener {
            id: listener

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton

            property Item pressedItem: null
            property int pressX: -1
            property int pressY: -1
            property var cPress: null
            property bool doubleClickInProgress: false

            onPressXChanged: cPress = mapToItem(overflowGrid.contentItem, pressX, pressY)
            onPressYChanged: cPress = mapToItem(overflowGrid.contentItem, pressX, pressY)

            onPressed: mouse => {
                overflowGrid.forceActiveFocus()

                const mappedPos = mapToItem(overflowGrid.contentItem, mouse.x, mouse.y)
                const item = overflowGrid.itemAt(mappedPos.x, mappedPos.y)

                pressX = mouse.x
                pressY = mouse.y

                if (!item) {
                    if (!overflowGrid.ctrlPressed) {
                        overflowGrid.currentIndex = -1
                        dialog.folderDir.clearSelection()
                    }
                    if (mouse.button === Qt.RightButton) {
                        clearPressState()
                        dialog.folderDir.openContextMenu(null, mouse.modifiers)
                        mouse.accepted = true
                    }
                } else {
                    pressedItem = item
                    overflowGrid.hoveredItem = item

                    if (overflowGrid.shiftPressed && overflowGrid.currentIndex !== -1) {
                        rangeSelect(overflowGrid.anchorIndex, item.index)
                    } else {
                        const srcRow = overflowModel.overflowSourceRow(item.index)
                        if (!overflowGrid.ctrlPressed && !dialog.folderDir.isSelected(srcRow)) {
                            dialog.folderDir.clearSelection()
                        }
                        if (overflowGrid.ctrlPressed) {
                            dialog.folderDir.toggleSelected(srcRow)
                        } else {
                            dialog.folderDir.setSelected(srcRow)
                        }
                    }

                    overflowGrid.currentIndex = item.index

                    if (mouse.button === Qt.RightButton) {
                        clearPressState()
                        dialog.folderDir.openContextMenu(item, mouse.modifiers)
                        mouse.accepted = true
                    }
                }
            }

            onReleased: mouse => {
                if (!overflowGrid.cachedRectangleSelection && overflowGrid.hoveredItem && mouse.button !== Qt.RightButton) {
                    if (!overflowGrid.shiftPressed && !overflowGrid.ctrlPressed) {
                        dialog.folderDir.clearSelection()
                        dialog.folderDir.setSelected(overflowModel.overflowSourceRow(overflowGrid.hoveredItem.index))
                    }
                }
                pressCanceled()
            }

            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) return
                if (overflowGrid.ctrlPressed || overflowGrid.shiftPressed || overflowGrid.currentIndex === -1) return
                if (Qt.styleHints.singleClickActivation || doubleClickInProgress) {
                    doubleClickInProgress = false
                    const srcRow = overflowModel.overflowSourceRow(overflowGrid.currentIndex)
                    if (srcRow >= 0) {
                        if (mouse.modifiers & Qt.AltModifier) {
                            dialog.folderDir.openPropertiesDialog()
                        } else {
                            dialog.folderDir.run(srcRow)
                            dialog.visible = false
                        }
                    }
                } else {
                    doubleClickInProgress = true
                    doubleClickTimer.interval = Qt.styleHints.mouseDoubleClickInterval
                    doubleClickTimer.restart()
                }
            }

            onPositionChanged: mouse => {
                overflowGrid.ctrlPressed = (mouse.modifiers & Qt.ControlModifier)
                overflowGrid.shiftPressed = (mouse.modifiers & Qt.ShiftModifier)

                const mappedPos = mapToItem(overflowGrid.contentItem, mouse.x, mouse.y)
                overflowGrid.hoveredItem = overflowGrid.itemAt(mappedPos.x, mappedPos.y)

                if (dialog.rubberBand) {
                    const rB = dialog.rubberBand
                    const cPos = mapToItem(overflowGrid.contentItem, mouse.x, mouse.y)

                    if (cPos.x < cPress.x) {
                        rB.x = Math.max(0, cPos.x)
                        rB.width = Math.abs(rB.x - cPress.x)
                    } else {
                        rB.x = cPress.x
                        rB.width = Math.min(overflowGrid.contentItem.width - rB.x, Math.abs(rB.x - cPos.x))
                    }

                    if (cPos.y < cPress.y) {
                        rB.y = Math.max(0, cPos.y)
                        rB.height = Math.abs(rB.y - cPress.y)
                    } else {
                        rB.y = cPress.y
                        rB.height = Math.min(overflowGrid.contentItem.height - rB.y, Math.abs(rB.y - cPos.y))
                    }

                    rB.width = Math.max(1, rB.width)
                    rB.height = Math.max(1, rB.height)

                    Qt.callLater(overflowGrid.rectangleSelect, rB.x, rB.y, rB.width, rB.height)
                    return
                }

                if (pressX !== -1 && isDragThresholdMet(pressX, pressY, mouse.x, mouse.y)) {
                    if (pressedItem !== null) {
                        const srcRow = overflowModel.overflowSourceRow(pressedItem.index)
                        if (srcRow >= 0 && dialog.folderDir.isSelected(srcRow)) {
                            generateDragImages()
                            dialog.folderDir.dragSelected(mouse.x, mouse.y)
                            clearPressState()
                        }
                    } else {
                        dialog.folderDir.pinSelection()
                        dialog.rubberBand = rubberBandObject.createObject(overflowGrid.contentItem, {
                            x: cPress.x,
                            y: cPress.y,
                            width: 0,
                            height: 0
                        })
                        overflowGrid.interactive = false
                    }
                }
            }

            onContainsMouseChanged: {
                if (!containsMouse && !dialog.rubberBand) {
                    clearPressState()
                    overflowGrid.hoveredItem = null
                }
            }

            function isDragThresholdMet(fromX, fromY, toX, toY) {
                const dx = toX - fromX
                const dy = toY - fromY
                const dist = Qt.styleHints.startDragDistance
                return (dx * dx + dy * dy) > (dist * dist)
            }

            function generateDragImages() {
                for (let i = 0; i < overflowGrid.count; i++) {
                    const srcRow = overflowModel.overflowSourceRow(i)
                    if (srcRow < 0 || !dialog.folderDir.isSelected(srcRow)) {
                        continue
                    }
                    const item = overflowGrid.itemAtIndex(i)
                    if (!item) {
                        continue
                    }
                    const capturedRow = srcRow
                    const capturedX = item.x
                    const capturedY = item.y
                    const capturedW = item.width
                    const capturedH = item.height
                    item.grabToImage(result => {
                        dialog.folderDir.addItemDragImage(
                            capturedRow, capturedX, capturedY, capturedW, capturedH, result.image)
                    })
                }
            }

            function rangeSelect(from, to) {
                dialog.folderDir.clearSelection()
                const start = Math.min(from, to)
                const end = Math.max(from, to)
                for (let i = start; i <= end; i++) {
                    const srcRow = overflowModel.overflowSourceRow(i)
                    if (srcRow >= 0) {
                        dialog.folderDir.setSelected(srcRow)
                    }
                }
            }

            function pressCanceled() {
                if (dialog.rubberBand) {
                    dialog.rubberBand.close()
                    dialog.rubberBand = null
                    overflowGrid.interactive = true
                    overflowGrid.cachedRectangleSelection = null
                    dialog.folderDir.unpinSelection()
                }
                clearPressState()
            }

            function clearPressState() {
                pressedItem = null
                pressX = -1
                pressY = -1
            }

            Timer {
                id: doubleClickTimer
                onTriggered: listener.doubleClickInProgress = false
            }

            Component {
                id: rubberBandObject

                Rectangle {
                    id: rubberBandRect
                    z: 99999

                    SystemPalette {
                        id: sysPalette
                        colorGroup: SystemPalette.Active
                    }

                    radius: Kirigami.Units.cornerRadius
                    border.color: sysPalette.highlight
                    color: Qt.alpha(border.color, 0.3)

                    function close() {
                        opacityAnimation.restart()
                    }

                    OpacityAnimator {
                        id: opacityAnimation
                        target: rubberBandRect
                        from: 1
                        to: 0
                        duration: Kirigami.Units.shortDuration
                        easing {
                            bezierCurve: [0.4, 0.0, 1, 1]
                            type: Easing.Bezier
                        }
                        onFinished: {
                            rubberBandRect.visible = false
                            rubberBandRect.enabled = false
                            rubberBandRect.destroy()
                        }
                    }
                }
            }

            GridView {
                id: overflowGrid

                anchors {
                    fill: parent
                    margins: Kirigami.Units.smallSpacing
                }

                clip: true
                focus: true
                keyNavigationWraps: false
                boundsBehavior: Flickable.StopAtBounds

                cellWidth: content.cellWidth
                cellHeight: content.cellHeight

                model: overflowModel
                currentIndex: -1

                property Item hoveredItem: null
                property bool ctrlPressed: false
                property bool shiftPressed: false
                property int anchorIndex: 0
                property var cachedRectangleSelection: null

                QQC2.ScrollBar.vertical: QQC2.ScrollBar {
                    policy: QQC2.ScrollBar.AsNeeded
                }

                onCurrentIndexChanged: {
                    positionViewAtIndex(currentIndex, GridView.Contain)
                }

                onCachedRectangleSelectionChanged: {
                    if (cachedRectangleSelection === null) {
                        return
                    }
                    if (!ctrlPressed) {
                        dialog.folderDir.clearSelection()
                    }
                    if (cachedRectangleSelection.length > 0) {
                        currentIndex = cachedRectangleSelection[0]
                    }
                    for (const i of cachedRectangleSelection) {
                        const srcRow = overflowModel.overflowSourceRow(i)
                        if (srcRow >= 0) {
                            dialog.folderDir.setSelected(srcRow)
                        }
                    }
                }

                function rectangleSelect(x, y, w, h) {
                    const cols = Math.max(1, Math.floor(overflowGrid.width / overflowGrid.cellWidth))
                    const totalRows = Math.ceil(overflowGrid.count / cols)
                    let indices = []

                    for (let row = 0; row < totalRows; row++) {
                        for (let col = 0; col < cols; col++) {
                            const i = row * cols + col
                            if (i >= overflowGrid.count) {
                                break
                            }
                            const itemX = col * overflowGrid.cellWidth
                            const itemY = row * overflowGrid.cellHeight
                            // Standard AABB intersection
                            if (x + w >= itemX && y + h >= itemY
                                    && itemX + overflowGrid.cellWidth >= x
                                    && itemY + overflowGrid.cellHeight >= y) {
                                indices.push(i)
                            }
                        }
                    }

                    cachedRectangleSelection = indices
                }

                function updateSelection(modifiers) {
                    if (modifiers & Qt.ShiftModifier) {
                        listener.rangeSelect(anchorIndex, currentIndex)
                    } else {
                        dialog.folderDir.clearSelection()
                        const srcRow = overflowModel.overflowSourceRow(currentIndex)
                        if (srcRow >= 0) {
                            dialog.folderDir.setSelected(srcRow)
                        }
                    }
                }

                Keys.onPressed: event => {
                    event.accepted = true
                    if (event.key === Qt.Key_Control) {
                        ctrlPressed = true
                    } else if (event.key === Qt.Key_Shift) {
                        shiftPressed = true
                        if (currentIndex !== -1) {
                            anchorIndex = currentIndex
                        }
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        if (currentIndex !== -1) {
                            const srcRow = overflowModel.overflowSourceRow(currentIndex)
                            if (srcRow >= 0) {
                                if (event.modifiers & Qt.AltModifier) {
                                    dialog.folderDir.openPropertiesDialog()
                                } else {
                                    dialog.folderDir.run(srcRow)
                                    dialog.visible = false
                                }
                            }
                        }
                    } else if (event.key === Qt.Key_Escape) {
                        dialog.folderDir.clearSelection()
                        dialog.visible = false
                    } else if (event.key === Qt.Key_Menu) {
                        if (currentIndex !== -1 && currentItem) {
                            const srcRow = overflowModel.overflowSourceRow(currentIndex)
                            if (srcRow >= 0) {
                                dialog.folderDir.setSelected(srcRow)
                            }
                            dialog.folderDir.openContextMenu(currentItem, event.modifiers)
                        }
                    } else if (event.key === Qt.Key_Delete) {
                        const trashAction = dialog.folderDir.action("trash")
                        if (trashAction && trashAction.enabled) {
                            trashAction.trigger()
                        } else {
                            dialog.folderDir.deleteSelected()
                        }
                    } else if (event.matches(StandardKey.Copy)) {
                        dialog.folderDir.copy()
                    } else if (event.matches(StandardKey.Cut)) {
                        dialog.folderDir.cut()
                    } else if (event.matches(StandardKey.Paste)) {
                        dialog.folderDir.paste()
                    } else if (event.matches(StandardKey.Undo)) {
                        dialog.folderDir.undo()
                    } else if (event.matches(StandardKey.SelectAll)) {
                        for (let i = 0; i < count; i++) {
                            const srcRow = overflowModel.overflowSourceRow(i)
                            if (srcRow >= 0) {
                                dialog.folderDir.setSelected(srcRow)
                            }
                        }
                        currentIndex = count - 1
                    } else {
                        event.accepted = false
                    }
                }

                Keys.onReleased: event => {
                    if (event.key === Qt.Key_Control) {
                        ctrlPressed = false
                    } else if (event.key === Qt.Key_Shift) {
                        shiftPressed = false
                        anchorIndex = 0
                    }
                }

                Keys.onUpPressed: event => {
                    const old = currentIndex
                    moveCurrentIndexUp()
                    if (currentIndex !== old) {
                        updateSelection(event.modifiers)
                    }
                }

                Keys.onDownPressed: event => {
                    const old = currentIndex
                    moveCurrentIndexDown()
                    if (currentIndex !== old) {
                        updateSelection(event.modifiers)
                    }
                }

                Keys.onLeftPressed: event => {
                    const old = currentIndex
                    moveCurrentIndexLeft()
                    if (currentIndex !== old) {
                        updateSelection(event.modifiers)
                    }
                }

                Keys.onRightPressed: event => {
                    const old = currentIndex
                    moveCurrentIndexRight()
                    if (currentIndex !== old) {
                        updateSelection(event.modifiers)
                    }
                }

                delegate: Item {
                    id: delegateRoot

                    required property var model
                    required property int index

                    readonly property bool isSelected: delegateRoot.model.selected ?? false
                    readonly property bool isHovered: overflowGrid.hoveredItem === delegateRoot

                    width: overflowGrid.cellWidth
                    height: overflowGrid.cellHeight

                    PlasmaExtras.Highlight {
                        anchors {
                            fill: parent
                            margins: Kirigami.Units.smallSpacing
                        }
                        hovered: delegateRoot.isHovered && !delegateRoot.isSelected
                        pressed: delegateRoot.isSelected
                        active: Window.active
                    }

                    Column {
                        anchors {
                            fill: parent
                            margins: Kirigami.Units.smallSpacing * 2
                        }
                        spacing: Kirigami.Units.smallSpacing

                        Kirigami.Icon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: content.iconSize
                            height: content.iconSize
                            source: delegateRoot.model.decoration
                            animated: false
                            opacity: (delegateRoot.model.isHidden ?? false) ? 0.6 : 1.0
                        }

                        PlasmaExtras.ShadowedLabel {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width
                            text: delegateRoot.model.displayWrapped ?? delegateRoot.model.display ?? ""
                            font.italic: delegateRoot.model.isLink ?? false
                            color: delegateRoot.isSelected
                                ? Kirigami.Theme.highlightedTextColor
                                : Kirigami.Theme.textColor
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            opacity: (delegateRoot.model.isHidden ?? false) ? 0.6 : 1.0
                            renderShadow: false
                        }
                    }
                }
            }
        }

        Loader {
            anchors.centerIn: parent
            width: parent.width - Kirigami.Units.gridUnit * 4
            active: overflowModel.count === 0
            sourceComponent: PlasmaExtras.PlaceholderMessage {
                text: i18nc("@info:placeholder", "No overflow items")
            }
        }
    }

    function requestDestroy() {
        destroy()
    }
}
