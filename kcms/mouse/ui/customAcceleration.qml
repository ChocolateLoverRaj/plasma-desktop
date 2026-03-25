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
import QtCharts
import org.kde.kcmutils as KCMUtils

import org.kde.kirigami as Kirigami
import org.kde.kquickcontrols as KQuickControls

import org.kde.plasma.private.kcm_mouse as Mouse

KCMUtils.SimpleKCM {
    id: root

    readonly property Mouse.KWinWaylandBackend backend: KCMUtils.ConfigModule.inputBackend

    readonly property int accelerationFunction: functionCombobox.currentValue?.accelerationFunction
    readonly property bool gain: gainCheckbox.checked
    readonly property double inputOffset: inputOffsetTextField.text
    readonly property double outputOffset: outputOffsetTextField.text
    readonly property double acceleration: accelerationTextField.text
    readonly property double decayRate: decayRateTextField.text
    readonly property double gamma: gammaTextField.text
    readonly property double motivity: motivityTextField.text
    readonly property double power: powerTextField.text
    readonly property double scale: scaleTextField.text
    readonly property double exponent: exponentTextField.text
    readonly property double limit: limitTextField.text
    readonly property double syncSpeed: syncSpeedTextField.text
    readonly property double smooth: smoothTextField.text
    readonly property double capInput: capInputTextField.text
    readonly property double capOutput: capOutputTextField.text
    readonly property int capType: capTypeCombobox.currentValue?.capType
    readonly property double lookUpTableStepSize: lookUpTableStepSizeTextField.text
    readonly property list<double> lookUpTablePoints: parseLutPoints(lookUpTablePointsTextArea.text)

    function parseLutPoints(inputString: string): list<double> {
        const locale1 = root.locale;
        const locale2 = Qt.locale("C");

        if (typeof inputString !== 'string') {
            return [];
        }

        const lines = inputString.split('\n');
        const points = [];

        for (let line of lines) {
            const trimmed = line.trim();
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

    function updateGraphs(): void {
        const graphs = root.backend.computeAccelerationGraphs(
            accelerationFunction,
            gain,
            inputOffset,
            outputOffset,
            acceleration,
            decayRate,
            gamma,
            motivity,
            power,
            scale,
            exponent,
            limit,
            syncSpeed,
            smooth,
            capInput,
            capOutput,
            capType,
            lookUpTablePoints,
            lookUpTableStepSize
        );

        updateGraph(sensitivityChart, sensitivitySeries, graphs.stepSize, graphs.sensitivity);
        updateGraph(velocityChart, velocitySeries, graphs.stepSize, graphs.velocity);
        updateGraph(gainChart, gainSeries, graphs.stepSize, graphs.gain);
    }

    function updateGraph(chart: ChartView, series: LineSeries, stepSize: double, values: list<double>): void {
        series.clear();
        let x = 0;
        let maxY = 0;
        for (let i = 0; i < values.length; ++i) {
            x = i * stepSize;
            const y = values[i];
            maxY = Math.max(y, maxY);
            series.append(x, y);
        }
        chart.axisX(series).max = x;
        chart.axisY(series).max = maxY;
    }

    onAccelerationFunctionChanged: graphsUpdateTimer.restart()
    onGainChanged: graphsUpdateTimer.restart()
    onInputOffsetChanged: graphsUpdateTimer.restart()
    onOutputOffsetChanged: graphsUpdateTimer.restart()
    onAccelerationChanged: graphsUpdateTimer.restart()
    onDecayRateChanged: graphsUpdateTimer.restart()
    onGammaChanged: graphsUpdateTimer.restart()
    onMotivityChanged: graphsUpdateTimer.restart()
    onPowerChanged: graphsUpdateTimer.restart()
    onScaleChanged: graphsUpdateTimer.restart()
    onExponentChanged: graphsUpdateTimer.restart()
    onLimitChanged: graphsUpdateTimer.restart()
    onSyncSpeedChanged: graphsUpdateTimer.restart()
    onSmoothChanged: graphsUpdateTimer.restart()
    onCapInputChanged: graphsUpdateTimer.restart()
    onCapOutputChanged: graphsUpdateTimer.restart()
    onCapTypeChanged: graphsUpdateTimer.restart()
    onLookUpTablePointsChanged: graphsUpdateTimer.restart()
    onLookUpTableStepSizeChanged: graphsUpdateTimer.restart()

    Timer {
        id: graphsUpdateTimer
        interval: 50
        repeat: false
        running: false
        triggeredOnStart: false
        onTriggered: updateGraphs();
    }

    title: i18ndc("kcmmouse", "@title", "Custom Acceleration Profile")

    header: Header {
        saveLoadMessage: root.KCMUtils.ConfigModule.saveLoadMessage
        hotplugMessage: root.KCMUtils.ConfigModule.hotplugMessage
    }

    RowLayout {
        anchors.fill: parent
        spacing: Kirigami.Units.smallSpacing

        Kirigami.FormLayout {
            id: generalLayout
            Layout.fillWidth: false
            Layout.fillHeight: true

            QQC2.TextField {
                id: sensMultiplierTextField
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Sens Multiplier")
                Layout.fillWidth: true

                validator: DoubleValidator {}
                text: "1"
            }

            QQC2.ComboBox {
                id: functionCombobox
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:combobox", "Function")
                Layout.fillWidth: true

                model: [
                    {
                        text: i18ndc("kcmmouse", "@item:inlistbox", "Linear"),
                        accelerationFunction: Mouse.KWinWaylandBackend.AccelerationFunction.Linear,
                    },
                    {
                        text: i18ndc("kcmmouse", "@item:inlistbox", "Classic"),
                        accelerationFunction: Mouse.KWinWaylandBackend.AccelerationFunction.Classic,
                    },
                    {
                        text: i18ndc("kcmmouse", "@item:inlistbox", "Jump"),
                        accelerationFunction: Mouse.KWinWaylandBackend.AccelerationFunction.Jump,
                    },
                    {
                        text: i18ndc("kcmmouse", "@item:inlistbox", "Natural"),
                        accelerationFunction: Mouse.KWinWaylandBackend.AccelerationFunction.Natural,
                    },
                    {
                        text: i18ndc("kcmmouse", "@item:inlistbox", "Synchronous"),
                        accelerationFunction: Mouse.KWinWaylandBackend.AccelerationFunction.Synchronous,
                    },
                    {
                        text: i18ndc("kcmmouse", "@item:inlistbox", "Power"),
                        accelerationFunction: Mouse.KWinWaylandBackend.AccelerationFunction.Power,
                    },
                    {
                        text: i18ndc("kcmmouse", "@item:inlistbox", "Look Up Table"),
                        accelerationFunction: Mouse.KWinWaylandBackend.AccelerationFunction.LookUpTable,
                    },
                    {
                        text: i18ndc("kcmmouse", "@item:inlistbox", "Off"),
                        accelerationFunction: Mouse.KWinWaylandBackend.AccelerationFunction.Off,
                    },
                ]

                textRole: "text"

                delegate: QQC2.ItemDelegate {
                    required property var model
                    required property int index

                    width: parent.width
                    text: model[functionCombobox.textRole]
                    palette.text: functionCombobox.palette.text
                    palette.highlightedText: functionCombobox.palette.highlightedText
                    font.weight: functionCombobox.currentIndex === index ? Font.DemiBold : Font.Normal
                    highlighted: functionCombobox.highlightedIndex === index
                    hoverEnabled: functionCombobox.hoverEnabled
                }
            }

            Kirigami.Separator {
                Layout.fillWidth: true
                Kirigami.FormData.isSection: true
            }

            QQC2.CheckBox {
                id: gainCheckbox
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:checkbox", "Gain")
                checked: true
                visible: ![
                        Mouse.KWinWaylandBackend.AccelerationFunction.LookUpTable,
                        Mouse.KWinWaylandBackend.AccelerationFunction.Off
                    ].includes(root.accelerationFunction)
            }

            QQC2.TextField {
                id: accelerationTextField
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Acceleration")
                Layout.fillWidth: true
                visible: [
                        Mouse.KWinWaylandBackend.AccelerationFunction.Linear,
                        Mouse.KWinWaylandBackend.AccelerationFunction.Classic
                    ].includes(root.accelerationFunction)
                    && (root.capType !== Mouse.KWinWaylandBackend.AccelerationCapType.Both)

                validator: DoubleValidator {}
                text: "0.005"
            }

            QQC2.TextField {
                id: decayRateTextField
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Decay Rate")
                Layout.fillWidth: true
                visible: [
                        Mouse.KWinWaylandBackend.AccelerationFunction.Natural
                    ].includes(root.accelerationFunction)

                validator: DoubleValidator {}
                text: "0.1"
            }

            QQC2.TextField {
                id: gammaTextField
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Gamma")
                Layout.fillWidth: true
                visible: [
                        Mouse.KWinWaylandBackend.AccelerationFunction.Synchronous
                    ].includes(root.accelerationFunction)

                validator: DoubleValidator {}
                text: "1"
            }

            QQC2.TextField {
                id: smoothTextField
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Smooth")
                Layout.fillWidth: true
                visible: [
                        Mouse.KWinWaylandBackend.AccelerationFunction.Jump,
                        Mouse.KWinWaylandBackend.AccelerationFunction.Synchronous
                    ].includes(root.accelerationFunction)

                validator: DoubleValidator {}
                text: "0.5"
            }

            QQC2.TextField {
                id: motivityTextField
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Motivity")
                Layout.fillWidth: true
                visible: [
                        Mouse.KWinWaylandBackend.AccelerationFunction.Synchronous
                    ].includes(root.accelerationFunction)

                validator: DoubleValidator {}
                text: "1.5"
            }

            QQC2.TextField {
                id: scaleTextField
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Scale")
                Layout.fillWidth: true
                visible: [
                        Mouse.KWinWaylandBackend.AccelerationFunction.Power
                    ].includes(root.accelerationFunction)
                    && root.capType !== Mouse.KWinWaylandBackend.AccelerationCapType.Both

                validator: DoubleValidator {}
                text: "1"
            }

            QQC2.TextField {
                id: syncSpeedTextField
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "SyncSpeed")
                Layout.fillWidth: true
                visible: [
                        Mouse.KWinWaylandBackend.AccelerationFunction.Synchronous
                    ].includes(root.accelerationFunction)

                validator: DoubleValidator {}
                text: "5"
            }

            QQC2.ComboBox {
                id: capTypeCombobox
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:combobox", "Cap Type")
                Layout.fillWidth: true
                visible: [
                        Mouse.KWinWaylandBackend.AccelerationFunction.Linear,
                        Mouse.KWinWaylandBackend.AccelerationFunction.Classic,
                        Mouse.KWinWaylandBackend.AccelerationFunction.Power
                    ].includes(root.accelerationFunction)

                model: [
                    {
                        text: i18ndc("kcmmouse", "@item:inlistbox", "Input"),
                        capType: Mouse.KWinWaylandBackend.AccelerationCapType.Input,
                    },
                    {
                        text: i18ndc("kcmmouse", "@item:inlistbox", "Output"),
                        capType: Mouse.KWinWaylandBackend.AccelerationCapType.Output,
                    },
                    {
                        text: i18ndc("kcmmouse", "@item:inlistbox", "Both"),
                        capType: Mouse.KWinWaylandBackend.AccelerationCapType.Both,
                    },
                ]

                currentIndex: 1
                textRole: "text"

                delegate: QQC2.ItemDelegate {
                    required property var model
                    required property int index

                    width: parent.width
                    text: model[capTypeCombobox.textRole]
                    palette.text: capTypeCombobox.palette.text
                    palette.highlightedText: capTypeCombobox.palette.highlightedText
                    font.weight: capTypeCombobox.currentIndex === index ? Font.DemiBold : Font.Normal
                    highlighted: capTypeCombobox.highlightedIndex === index
                    hoverEnabled: capTypeCombobox.hoverEnabled
                }
            }

            QQC2.TextField {
                id: capInputTextField
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Cap: Input")
                Layout.fillWidth: true
                visible: (capTypeCombobox.visible
                    && root.capType !== Mouse.KWinWaylandBackend.AccelerationCapType.Output)
                    || [
                        Mouse.KWinWaylandBackend.AccelerationFunction.Jump
                    ].includes(root.accelerationFunction)

                validator: DoubleValidator {}
                text: "15"
            }

            QQC2.TextField {
                id: capOutputTextField
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Cap: Output")
                Layout.fillWidth: true
                visible: (capTypeCombobox.visible
                    && root.capType !== Mouse.KWinWaylandBackend.AccelerationCapType.Input)
                    || [
                        Mouse.KWinWaylandBackend.AccelerationFunction.Jump
                    ].includes(root.accelerationFunction)

                validator: DoubleValidator {}
                text: "1.5"
            }

            QQC2.TextField {
                id: exponentTextField
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Exponent")
                Layout.fillWidth: true
                visible: [
                        Mouse.KWinWaylandBackend.AccelerationFunction.Power
                    ].includes(root.accelerationFunction)

                validator: DoubleValidator {}
                text: "0.05"
            }

            QQC2.TextField {
                id: outputOffsetTextField
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Output Offset")
                Layout.fillWidth: true
                visible: [
                        Mouse.KWinWaylandBackend.AccelerationFunction.Power
                    ].includes(root.accelerationFunction)

                validator: DoubleValidator {}
                text: "0"
            }

            QQC2.TextField {
                id: inputOffsetTextField
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Input Offset")
                Layout.fillWidth: true
                visible: [
                        Mouse.KWinWaylandBackend.AccelerationFunction.Linear,
                        Mouse.KWinWaylandBackend.AccelerationFunction.Classic,
                        Mouse.KWinWaylandBackend.AccelerationFunction.Natural
                    ].includes(root.accelerationFunction)

                validator: DoubleValidator {}
                text: "0"
            }

            QQC2.TextField {
                id: powerTextField
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Power")
                Layout.fillWidth: true
                visible: [
                        Mouse.KWinWaylandBackend.AccelerationFunction.Classic
                    ].includes(root.accelerationFunction)

                validator: DoubleValidator {}
                text: "2"
            }

            QQC2.TextField {
                id: limitTextField
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Limit")
                Layout.fillWidth: true
                visible: [
                        Mouse.KWinWaylandBackend.AccelerationFunction.Natural
                    ].includes(root.accelerationFunction)

                validator: DoubleValidator {}
                text: "1.5"
            }

            Kirigami.InlineMessage {
                Kirigami.FormData.isSection: true
                Layout.fillWidth: true
                visible: [
                        Mouse.KWinWaylandBackend.AccelerationFunction.LookUpTable
                    ].includes(root.accelerationFunction)

                text: i18ndc("kcmmouse","@inlinemessage", "Libinput custom acceleration profile function points. One number per line.")
            }

            QQC2.TextField {
                id: lookUpTableStepSizeTextField
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Step Size")
                Layout.fillWidth: true
                visible: [
                        Mouse.KWinWaylandBackend.AccelerationFunction.LookUpTable
                    ].includes(root.accelerationFunction)

                validator: DoubleValidator {}
                text: "1"
            }

            QQC2.TextArea {
                id: lookUpTablePointsTextArea
                Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Points")
                Kirigami.FormData.labelAlignment: Qt.AlignTop
                Layout.fillWidth: true
                visible: [
                        Mouse.KWinWaylandBackend.AccelerationFunction.LookUpTable
                    ].includes(root.accelerationFunction)

                text: "0.0\n1.0"
                color: (lookUpTablePoints.length >= 2 && lookUpTablePoints.length <= 64)
                    ? palette.text
                    : Kirigami.Theme.negativeTextColor
            }
        }

        ColumnLayout {
            id: charts
            Layout.fillWidth: true
            Layout.fillHeight: true

            property int chartTheme: Application.styleHints.colorScheme === Qt.ColorScheme.Dark
                                     ? ChartView.ChartThemeDark
                                     : ChartView.ChartThemeLight

            ChartView {
                id: sensitivityChart
                Layout.fillWidth: true
                Layout.fillHeight: true

                title: "Sensitivity"
                antialiasing: true
                legend.visible: false
                theme: charts.chartTheme

                LineSeries {
                    id: sensitivitySeries
                }
            }
            ChartView {
                id: velocityChart
                Layout.fillWidth: true
                Layout.fillHeight: true

                title: "Velocity"
                antialiasing: sensitivityChart.antialiasing
                legend.visible: sensitivityChart.legend.visible
                theme: charts.chartTheme

                LineSeries {
                    id: velocitySeries
                }
            }
            ChartView {
                id: gainChart
                Layout.fillWidth: true
                Layout.fillHeight: true

                title: "Gain"
                antialiasing: sensitivityChart.antialiasing
                legend.visible: sensitivityChart.legend.visible
                theme: charts.chartTheme

                LineSeries {
                    id: gainSeries
                }
            }
        }
    }
}
