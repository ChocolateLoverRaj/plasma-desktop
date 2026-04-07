/*
    SPDX-FileCopyrightText: 2018 Roman Gilg <subdiff@gmail.com>
    SPDX-FileCopyrightText: 2018 Furkan Tokac <furkantokac34@gmail.com>
    SPDX-FileCopyrightText: 2024 Jakob Petsovits <jpetso@petsovits.com>
    SPDX-FileCopyrightText: 2024 ivan tkachenko <me@ratijas.tk>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCMUtils

import org.kde.kirigami as Kirigami
import org.kde.kquickcontrols as KQuickControls

import org.kde.plasma.private.kcm_mouse as Mouse

KCMUtils.SimpleKCM {
    id: root

    // Would be nice to use a `required` qualifier, but KQuickManagedConfigModule doesn't
    // have an API to provide a mapping of initial properties for the root page.
    readonly property Mouse.InputBackend backend: KCMUtils.ConfigModule.inputBackend

    readonly property Mouse.InputDevice device: backend.inputDevices[KCMUtils.ConfigModule.currentDeviceIndex] ?? null

    readonly property var curvePresets: [
        "5:0,2.5,6,11,18,26,34,42,50",         // Dynamic
        "5:0,4.25,9.5,15,22,30,39,49,60",      // Linear
        "5:0,3.5,8,13,20,25,30,35,40",         // Gentle
        "5:0,3.5,10,19.5,32,50,75,105,140",    // Aggressive
    ]
    property string customCurveData: ""

    function detectPreset(curveStr: string): int {
        for (var i = 0; i < curvePresets.length; i++) {
            if (curvePresets[i] === curveStr) return i
        }
        return -1
    }
    onDeviceChanged: {
        if (accelCurve) {
            var curveStr = device?.pointerAccelerationCustomPointsMotion ?? ""
            if (curveStr.length === 0) {
                // No curve set — default to Dynamic
                var dynPreset = curvePresets[0]
                accelCurve.loadCurve(dynPreset)
                if (device) device.pointerAccelerationCustomPointsMotion = dynPreset
                presetCombo.currentIndex = 0
            } else {
                accelCurve.loadCurve(curveStr)
                var idx = detectPreset(curveStr)
                if (idx >= 0) {
                    presetCombo.currentIndex = idx
                } else {
                    customCurveData = curveStr
                    presetCombo.currentIndex = root.curvePresets.length
                }
            }
        }
    }

    function supportsExtraButtons(device: Mouse.InputDevice): bool {
        return (device?.supportedButtons ?? 0) & ~(Qt.LeftButton | Qt.RightButton | Qt.MiddleButton);
    }

    actions: Kirigami.Action  {
        icon.name: "input-mouse-click-left-symbolic"
        text: i18ndc("kcmmouse", "@action:button", "Configure Extra Buttons…")

        visible: {
            if (root.backend.isAnonymousInputDevice) {
                return false;
            }
            return root.backend.buttonMappingCount > 0
                || root.backend.inputDevices.some(root.supportsExtraButtons);
        }

        onTriggered: source => {
            root.KCMUtils.ConfigModule.push("bindings.qml");
        }
    }

    header: Header {
        saveLoadMessage: root.KCMUtils.ConfigModule.saveLoadMessage
        hotplugMessage: root.KCMUtils.ConfigModule.hotplugMessage
    }

    Kirigami.FormLayout {
        id: formLayout
        enabled: root.device !== null && root.backend.inputDevices.length > 0

        // Device
        QQC2.ComboBox {
            id: deviceSelector
            Kirigami.FormData.label: i18ndc("kcmmouse", "@title:listbox select device", "Device:")
            visible: !root.backend.isAnonymousInputDevice
            enabled: count > 1
            Layout.fillWidth: true
            model: root.backend.inputDevices
            textRole: "name"

            Component.onCompleted: {
                currentIndex = Qt.binding(() => root.KCMUtils.ConfigModule.currentDeviceIndex);
            }

            onActivated: {
                root.KCMUtils.ConfigModule.currentDeviceIndex = currentIndex;
            }
        }

        Item {
            Kirigami.FormData.isSection: false
        }

        // General
        QQC2.CheckBox {
            id: deviceEnabled
            Kirigami.FormData.label: i18ndc("kcmmouse", "@title:group", "General:")
            text: i18ndc("kcmmouse", "@option:check enable this mouse device", "Enable device")
            visible: !root.backend.isAnonymousInputDevice
            enabled: root.device?.supportsDisableEvents ?? false
            checked: root.device && (!root.device.supportsDisableEvents || root.device.enabled)

            onToggled: {
                if (root.device) {
                    root.device.enabled = checked
                }
            }
        }

        Item {
            Kirigami.FormData.isSection: false
        }

        QQC2.CheckBox {
            Kirigami.FormData.label: i18ndc("kcmmouse", "@title:group", "Left and right buttons:")
            text: i18ndc("kcmmouse", "@option:check Left and right buttons", "Swap (left-handed mode)")
            enabled: root.device?.supportsLeftHanded ?? false
            checked: enabled && (root.device?.leftHanded ?? false)

            onToggled: {
                if (root.device) {
                    root.device.leftHanded = checked
                }
            }
        }

        RowLayout {
            spacing: Kirigami.Units.smallSpacing
            QQC2.CheckBox {
                id: middleEmulation
                text: i18ndc("kcmmouse", "@option:check 'both' refers to the left and right buttons'", "Press both simultaneously to middle-click")
                enabled: root.device?.supportsMiddleEmulation ?? false
                checked: enabled && (root.device?.middleEmulation ?? false)

                onToggled: {
                    if (root.device) {
                        root.device.middleEmulation = checked
                    }
                }
            }

            Kirigami.ContextualHelpButton {
                toolTipText: i18ndc("kcmmouse", "@info:tooltip from ContextualHelpButton", "Activating this setting increases click latency by 50ms. The extra delay is needed to correctly detect simultaneous left and right button presses.")
            }
        }


        // Speed section
        Kirigami.Separator {
            Layout.fillWidth: true
            Kirigami.FormData.isSection: true
        }

        // Acceleration
        RowLayout {
            id: accelSpeed

            Kirigami.FormData.label: i18ndc("kcmmouse", "@label:slider and @label:spinbox", "Pointer speed:")
            Layout.fillWidth: true

            spacing: Kirigami.Units.smallSpacing

            function onAccelSpeedChanged(value: int): void {
                if (root.device && (value / 1000) !== root.device.pointerAcceleration) {
                    root.device.pointerAcceleration = value / 100
                }
            }

            QQC2.Slider {
                id: accelSpeedSlider
                Layout.fillWidth: true

                from: 1
                to: 11
                stepSize: 1
                Kirigami.StyleHints.tickMarkStepSize: 1
                enabled: root.device?.supportsPointerAcceleration ?? false

                // convert libinput pointer acceleration range [-1, 1] to slider range [1, 11]
                value: enabled && root.device ? Math.round(6 + root.device.pointerAcceleration / 0.2) : 0

                onMoved: {
                    if (root.device) {
                        // convert slider range [1, 11] to accelSpeedValue range [-100, 100]
                        const accelSpeedValue = Math.round(((value - 6) * 0.2) * 100)
                        accelSpeed.onAccelSpeedChanged(accelSpeedValue)
                    }
                }
            }

            QQC2.SpinBox {
                id: accelSpeedSpinbox
                Layout.minimumWidth: Kirigami.Units.gridUnit * 5

                from: -100
                to: 100
                stepSize: 1
                editable: true
                enabled: root.device?.supportsPointerAcceleration ?? false

                // if existing configuration or another application set a value with more than 2 decimals
                // we reduce the precision to 2
                value: enabled && root.device ? Math.round(root.device.pointerAcceleration * 100) : 0

                validator: DoubleValidator {
                    bottom: accelSpeedSpinbox.from
                    top: accelSpeedSpinbox.to
                }

                onValueModified: {
                    if (root.device) {
                        accelSpeed.onAccelSpeedChanged(value)
                        // Keyboard input breaks SpinBox value bindings with current Qt.
                        // Restore the binding so clicking "Reset" will update it correctly.
                        value = Qt.binding(() => accelSpeedSpinbox.enabled && root.device
                            ? Math.round(root.device.pointerAcceleration * 100)
                            : 0
                        );
                    }
                }

                textFromValue: function(val, locale) {
                    return Number(val / 100).toLocaleString(locale, "f", 2)
                }

                valueFromText: function(text, locale) {
                    return Number.fromLocaleString(locale, text) * 100
                }
            }
        }

        // Acceleration profile selection
        ColumnLayout {
            id: accelProfileColumn
            Kirigami.FormData.label: i18ndc("kcmmouse", "@title:group", "Acceleration profile:")
            visible: root.device?.supportsPointerAccelerationProfileAdaptive ?? false
            spacing: Kirigami.Units.smallSpacing

            function setAccelProfile(profile: string): void {
                if (!root.device) return
                root.device.pointerAccelerationProfileAdaptive = (profile === "adaptive")
                root.device.pointerAccelerationProfileFlat = (profile === "flat")
                root.device.pointerAccelerationProfileCustom = (profile === "custom")
            }

            QQC2.ButtonGroup {
                id: accelProfileGroup
            }

            RowLayout {
                spacing: Kirigami.Units.smallSpacing

                QQC2.RadioButton {
                    id: accelProfileAdaptive
                    text: i18ndc("kcmmouse", "@option:radio acceleration profile", "Adaptive")
                    QQC2.ButtonGroup.group: accelProfileGroup
                    checked: root.device !== null
                             && !(root.device?.pointerAccelerationProfileFlat ?? false)
                             && !(root.device?.pointerAccelerationProfileCustom ?? false)
                    onToggled: if (checked) accelProfileColumn.setAccelProfile("adaptive")
                }

                QQC2.RadioButton {
                    id: accelProfileFlat
                    text: i18ndc("kcmmouse", "@option:radio acceleration profile", "Flat")
                    QQC2.ButtonGroup.group: accelProfileGroup
                    checked: root.device?.pointerAccelerationProfileFlat ?? false
                    onToggled: if (checked) accelProfileColumn.setAccelProfile("flat")
                }

                QQC2.RadioButton {
                    id: accelProfileCustom
                    text: i18ndc("kcmmouse", "@option:radio acceleration profile", "Custom")
                    QQC2.ButtonGroup.group: accelProfileGroup
                    visible: root.device?.supportsPointerAccelerationProfileCustom ?? false
                    checked: root.device?.pointerAccelerationProfileCustom ?? false
                    onToggled: if (checked) accelProfileColumn.setAccelProfile("custom")
                }

                Kirigami.ContextualHelpButton {
                    toolTipText: i18ndc("kcmmouse", "@info:whatsthis ContextualHelpButton tooltip", "Adaptive adjusts speed based on movement velocity. Flat applies a constant factor. Custom lets you define a sensitivity curve — at 1.0 the pointer matches your physical movement, below 1.0 it is slower, above 1.0 it is faster. The arrow shows that input speeds beyond the curve continue linearly.")
                }
            }
        }

        // Custom acceleration curve editor
        AccelerationCurve {
            id: accelCurve
            visible: accelProfileCustom.checked && accelProfileCustom.visible
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 14
            Kirigami.FormData.label: i18ndc("kcmmouse", "@title:group", "Curve:")
            curvePoints: root.device?.pointerAccelerationCustomPointsMotion ?? ""
            liveSpeed: 0  // TODO: wire to KWin D-Bus speed interface when available
            peakSpeed: 0
            onCurveChanged: function(points) {
                if (root.device) {
                    root.device.pointerAccelerationCustomPointsMotion = points
                }
                var idx = root.detectPreset(points)
                if (idx >= 0) {
                    presetCombo.currentIndex = idx
                } else {
                    root.customCurveData = points
                    presetCombo.currentIndex = root.curvePresets.length  // "Custom"
                }
            }
        }

        // Curve presets
        QQC2.ComboBox {
            id: presetCombo
            visible: accelProfileCustom.checked && accelProfileCustom.visible
            Kirigami.FormData.label: i18ndc("kcmmouse", "@label:combobox", "Preset:")
            model: {
                var m = [
                    i18ndc("kcmmouse", "@item:inlistbox curve preset", "Dynamic"),
                    i18ndc("kcmmouse", "@item:inlistbox curve preset", "Linear"),
                    i18ndc("kcmmouse", "@item:inlistbox curve preset", "Gentle"),
                    i18ndc("kcmmouse", "@item:inlistbox curve preset", "Aggressive")
                ]
                if (root.customCurveData.length > 0)
                    m.push(i18ndc("kcmmouse", "@item:inlistbox curve preset", "Custom"))
                return m
            }
            currentIndex: 0
            onActivated: function(index) {
                if (index === root.curvePresets.length && root.customCurveData.length > 0) {
                    accelCurve.loadCurve(root.customCurveData)
                    if (root.device)
                        root.device.pointerAccelerationCustomPointsMotion = root.customCurveData
                } else {
                    var preset = root.curvePresets[index]
                    if (preset) {
                        accelCurve.loadCurve(preset)
                        if (root.device)
                            root.device.pointerAccelerationCustomPointsMotion = preset
                    }
                }
            }
        }


        // Scrolling section
        Kirigami.Separator {
            Layout.fillWidth: true
            Kirigami.FormData.isSection: true
        }

        // Scroll Speed aka scroll Factor
        GridLayout {
            Kirigami.FormData.label: i18ndc("kcmmouse", "@label:slider and @label:spinbox", "Scrolling speed:")
            Kirigami.FormData.buddyFor: scrollFactor
            Layout.fillWidth: true

            visible: !root.backend.isAnonymousInputDevice
            columns: 3

            QQC2.Slider {
                id: scrollFactor
                Layout.fillWidth: true
                Layout.columnSpan: 3

                from: 0
                to: 14
                stepSize: 1
                Kirigami.StyleHints.tickMarkStepSize: 1
                enabled: root.device !== null

                readonly property list<real> values: [
                    0.1,
                    0.3,
                    0.5,
                    0.75,
                    1, // default
                    1.5,
                    2,
                    3,
                    4,
                    5,
                    7,
                    9,
                    12,
                    15,
                    20,
                ]

                function indexOf(val: real): int {
                    const index = values.indexOf(val)
                    return index === -1 ? values.indexOf(1) : index
                }
                value: indexOf(root.device?.scrollFactor ?? 1)

                onMoved: {
                    if (root.device) {
                        root.device.scrollFactor = values[value]
                    }
                }
            }

            //row 2
            QQC2.Label {
                text: i18ndc("kcmmouse", "Slower Scroll", "Slower")
                textFormat: Text.PlainText
            }

            Item {
                Layout.fillWidth: true
            }

            QQC2.Label {
                text: i18ndc("kcmmouse", "Faster Scroll Speed", "Faster")
                textFormat: Text.PlainText
            }
        }

        // Scrolling
        QQC2.CheckBox {
            id: naturalScroll
            Kirigami.FormData.label: i18ndc("kcmmouse", "@title:group", "Scrolling:")
            text: i18ndc("kcmmouse", "@option:check", "Invert scroll direction")
            enabled: root.device?.supportsNaturalScroll ?? false
            checked: enabled && (root.device?.naturalScroll ?? false)

            onToggled: {
                if (root.device) {
                    root.device.naturalScroll = checked
                }
            }
        }

        RowLayout {
            Kirigami.FormData.buddyFor: scrollOnButtonDown
            spacing: Kirigami.Units.smallSpacing

            QQC2.CheckBox {
                id: scrollOnButtonDown
                text: i18ndc("kcmmouse", "@option:check", "Hold down middle button and move mouse to scroll")
                enabled: root.device?.supportsScrollOnButtonDown ?? false
                checked: enabled && (root.device?.scrollOnButtonDown ?? false)

                onToggled: {
                    if (root.device) {
                        root.device.scrollOnButtonDown = checked
                    }
                }
            }

            Kirigami.ContextualHelpButton {
                toolTipText: i18ndc("kcmmouse", "@info:whatsthis ContextualHelpButton tooltip", "This will interfere with applications that use middle-button drag, such as some image editors, document viewers, or video games. It may be used on any device, but is intended primarily as a substitute for scroll wheels on devices that do not have any.")
            }
        }
    }
}
