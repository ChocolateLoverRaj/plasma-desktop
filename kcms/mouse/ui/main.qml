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

    function supportsExtraButtons(device: Mouse.InputDevice): bool {
        return (device?.supportedButtons ?? 0) & ~(Qt.LeftButton | Qt.RightButton | Qt.MiddleButton);
    }

    QtObject {
        id: internal

        property string devicePointerAccelerationProfile: "";
        property double devicePointerAccelerationCustomStepSize: 1.0;
        property list<double> devicePointerAccelerationCustomPoints: [0.0, 1.0];
        readonly property double inputStepSize: configureCustomAccelerationStepSizeTextField.text
        readonly property list<double> inputPoints: parseInputPoints(configureCustomAccelerationPointsTextField.text)

        function updateProfile(): void {
            if (!root.device) {
                return;
            }

            const trueCount = root.device.pointerAccelerationProfileFlat
                            + root.device.pointerAccelerationProfileAdaptive
                            + root.device.pointerAccelerationProfileCustom;
            if (trueCount !== 1) {
                return;
            }

            if (root.device.pointerAccelerationProfileFlat) {
                internal.devicePointerAccelerationProfile = "flat";
            } else if (root.device.pointerAccelerationProfileAdaptive) {
                internal.devicePointerAccelerationProfile = "adaptive";
            } else if (root.device.pointerAccelerationProfileCustom) {
                internal.devicePointerAccelerationProfile = "custom";
            }
        }

        function updatePoints(): void {
            if (!root.device) {
                return;
            }

            let result = parseMotionString(device.pointerAccelerationCustomMotion);
            if (!result.success) {
                result = parseMotionString(device.pointerAccelerationCustomFallback);
                if (!result.success) {
                    return;
                }
            }
            internal.devicePointerAccelerationCustomStepSize = result.stepSize;
            internal.devicePointerAccelerationCustomPoints = result.points;
        }

        function parseMotionString(motion: string): var {
            const data = motion.split(':');
            if (data.length !== 2) {
                return { success: false, stepSize: 0, points: [] };
            }

            const stepSize = parseFloat(data[0]);
            if (!isFinite(stepSize)) {
                return { success: false, stepSize: 0, points: [] };
            }

            let points = [];
            const pointStrings = data[1].split(',');
            for (const pointString of pointStrings) {
                const pointValue = parseFloat(pointString);
                if (!isFinite(pointValue)) {
                    return { success: false, stepSize: 0, points: [] };
                }
                points.push(pointValue);
            }

            return { success: true, stepSize: stepSize, points: points };
        }

        function formatMotionString(stepSize: double, points: list<double>): string {
            return `${stepSize}:${points.join(',')}`;
        }

        function parseInputPoints(inputString: string): list<double> {
            const locale1 = root.locale;
            const locale2 = Qt.locale("C");

            if (typeof inputString !== 'string') {
                return [];
            }

            const blocks = inputString.split(/[ \;\:\s]+/);
            const points = [];

            for (let block of blocks) {
                const trimmed = block.trim();
                if (trimmed === '') {
                    return [];
                }

                let num = 0.0
                try {
                    num = Number.fromLocaleString(locale1, trimmed);
                } catch (error) {
                    try {
                        num = Number.fromLocaleString(locale1, trimmed);
                    } catch (error) {
                        return [];
                    }
                }
                if (!isFinite(num)) {
                    return [];
                }
                points.push(num);
            }
            return points;
        }
    }

    Connections {
        target: root.device
        Component.onCompleted: {
            internal.updateProfile();
            internal.updatePoints();
        }

        function onPointerAccelerationProfileFlatChanged(): void {
            internal.updateProfile();
        }
        function onPointerAccelerationProfileAdaptiveChanged(): void {
            internal.updateProfile();
        }
        function onPointerAccelerationProfileCustomChanged(): void {
            internal.updateProfile();
        }

        function onPointerAccelerationCustomFallbackChanged(): void {
            internal.updatePoints();
        }
        function oPointerAccelerationCustomMotionChanged(): void {
            internal.updatePoints();
        }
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

        QQC2.ButtonGroup {
            buttons: accelProfile.children
            onCheckedButtonChanged: {
                root.device.pointerAccelerationProfileFlat = accelProfileFlat.checked
                root.device.pointerAccelerationProfileAdaptive = accelProfileAdaptive.checked
                root.device.pointerAccelerationProfileCustom = accelProfileCustom.checked
            }
        }

        // Pointer acceleration profile
        RowLayout {
            id: accelProfile
            spacing: Kirigami.Units.smallSpacing
            Kirigami.FormData.label: i18ndc("kcmmouse", "@label:combobox", "Pointer acceleration profile:")

            QQC2.RadioButton {
                id: accelProfileFlat
                text: i18ndc("kcmmouse", "@option:radio acceleration profile", "Flat")
                checked: internal.devicePointerAccelerationProfile === "flat"
                // onToggled: if (checked) accelProfileColumn.setAccelProfile("flat")
            }

            QQC2.RadioButton {
                id: accelProfileAdaptive
                text: i18ndc("kcmmouse", "@option:radio acceleration profile", "Adaptive")
                checked: internal.devicePointerAccelerationProfile === "adaptive"
                // onToggled: if (checked) accelProfileColumn.setAccelProfile("adaptive")
            }

            QQC2.RadioButton {
                id: accelProfileCustom
                text: i18ndc("kcmmouse", "@option:radio acceleration profile", "Custom")
                visible: root.device?.supportsPointerAccelerationProfileCustom ?? false
                checked: internal.devicePointerAccelerationProfile === "custom"
                // onToggled: if (checked) accelProfileColumn.setAccelProfile("custom")
            }

            Kirigami.ContextualHelpButton {
                toolTipText: i18ndc("kcmmouse", "@info:whatsthis ContextualHelpButton tooltip", "<body>The profile decides the general method of pointer acceleration. libinput currently supports three profiles: \“adaptive\”, \“flat\” and \“custom\”."
                + "<ul><li>The adaptive profile is the default profile for all devices and takes the current speed of the device into account when deciding on acceleration.</li>"
                + "<li>The flat profile is simply a constant factor applied to all device deltas, regardless of the speed of motion.</li>"
                + "<li>The custom profile allows the user to define a custom acceleration function, giving full control over accelerations behavior at different speed.</li></ul><br/>"
                + "See libinput documentation for more information.</body>")
            }
        }

        // Acceleration
        RowLayout {
            id: accelSpeed
            visible: !configureCustomAccelerationPointsTextField.visible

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

        // Custom acceleration points
        QQC2.TextField {
            id: configureCustomAccelerationStepSizeTextField
            Layout.fillWidth: true
            Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Step Size:")
            visible: configureCustomAccelerationPointsTextField.visible

            validator: DoubleValidator {}
            text: internal.devicePointerAccelerationCustomStepSize
        }
        QQC2.TextField {
            id: configureCustomAccelerationPointsTextField
            Layout.fillWidth: true
            Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Points:")

            visible: root.device && root.device.pointerAccelerationProfileCustom
            text: internal.devicePointerAccelerationCustomPoints.join(";")
            color: (internal.inputPoints.length >= 2 && internal.inputPoints.length <= 64)
                ? palette.text
                : Kirigami.Theme.negativeTextColor
            onEditingFinished: if (root.device) root.device.pointerAccelerationCustomMotion = internal.formatMotionString(internal.inputStepSize, internal.inputPoints)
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
