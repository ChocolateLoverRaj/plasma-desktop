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

    title: i18ndc("kcmmouse", "@title", "Custom Acceleration Profile")

    header: Header {
        saveLoadMessage: root.KCMUtils.ConfigModule.saveLoadMessage
        hotplugMessage: root.KCMUtils.ConfigModule.hotplugMessage
    }

    RowLayout {
        anchors.fill: parent
        spacing: Kirigami.Units.smallSpacing

        ColumnLayout {
            Layout.fillWidth: false
            spacing: Kirigami.Units.smallSpacing

            Kirigami.FormLayout {
                id: generalLayout

                QQC2.TextField {
                    id: sensMultiplierTextField
                    Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Sens Multiplier")
                    Layout.fillWidth: true

                    validator: DoubleValidator {}
                    text: "1"
                }

                QQC2.TextField {
                    id: stepSizeTextField
                    Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Step Size")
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
                            functionName: "linear",
                        },
                        {
                            text: i18ndc("kcmmouse", "@item:inlistbox", "Classic"),
                            functionName: "classic",
                        },
                        {
                            text: i18ndc("kcmmouse", "@item:inlistbox", "Jump"),
                            functionName: "jump",
                        },
                        {
                            text: i18ndc("kcmmouse", "@item:inlistbox", "Natural"),
                            functionName: "natural",
                        },
                        {
                            text: i18ndc("kcmmouse", "@item:inlistbox", "Synchronous"),
                            functionName: "synchronous",
                        },
                        {
                            text: i18ndc("kcmmouse", "@item:inlistbox", "Power"),
                            functionName: "power",
                        },
                        {
                            text: i18ndc("kcmmouse", "@item:inlistbox", "Look Up Table"),
                            functionName: "lookUpTable",
                        },
                        {
                            text: i18ndc("kcmmouse", "@item:inlistbox", "Off"),
                            functionName: "off",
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
            }

            StackLayout {
                id: functionProperties
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: functionCombobox.currentIndex

                Kirigami.FormLayout {
                    id: linearProperties
                    twinFormLayouts: generalLayout

                    QQC2.CheckBox {
                        id: linearGainCheckbox
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:checkbox", "Gain")
                        checked: true
                    }

                    QQC2.TextField {
                        id: linearAccelerationTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Acceleration")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        visible: linearCapTypeCombobox.currentValue.functionName !== "both"
                        text: "0.005"
                    }

                    QQC2.ComboBox {
                        id: linearCapTypeCombobox
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:combobox", "Cap Type")
                        Layout.fillWidth: true

                        model: [
                            {
                                text: i18ndc("kcmmouse", "@item:inlistbox", "Input"),
                                functionName: "input",
                            },
                            {
                                text: i18ndc("kcmmouse", "@item:inlistbox", "Output"),
                                functionName: "output",
                            },
                            {
                                text: i18ndc("kcmmouse", "@item:inlistbox", "Both"),
                                functionName: "both",
                            },
                        ]

                        currentIndex: 1
                        textRole: "text"

                        delegate: QQC2.ItemDelegate {
                            required property var model
                            required property int index

                            width: parent.width
                            text: model[linearCapTypeCombobox.textRole]
                            palette.text: linearCapTypeCombobox.palette.text
                            palette.highlightedText: linearCapTypeCombobox.palette.highlightedText
                            font.weight: linearCapTypeCombobox.currentIndex === index ? Font.DemiBold : Font.Normal
                            highlighted: linearCapTypeCombobox.highlightedIndex === index
                            hoverEnabled: linearCapTypeCombobox.hoverEnabled
                        }
                    }

                    QQC2.TextField {
                        id: linearCapInputTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Cap: Input")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        visible: linearCapTypeCombobox.currentValue.functionName !== "output"
                        text: "15"
                    }

                    QQC2.TextField {
                        id: linearCapOutputTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Cap: Output")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        visible: linearCapTypeCombobox.currentValue.functionName !== "input"
                        text: "1.5"
                    }

                    QQC2.TextField {
                        id: linearInputOffsetTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Input Offset")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        text: "0"
                    }
                }

                Kirigami.FormLayout {
                    id: classicProperties
                    twinFormLayouts: generalLayout

                    QQC2.CheckBox {
                        id: classicGainCheckbox
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:checkbox", "Gain")
                        checked: true
                    }

                    QQC2.TextField {
                        id: classicAccelerationTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Acceleration")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        visible: classicCapTypeCombobox.currentValue.functionName !== "both"
                        text: "0.005"
                    }

                    QQC2.ComboBox {
                        id: classicCapTypeCombobox
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:combobox", "Cap Type")
                        Layout.fillWidth: true

                        model: [
                            {
                                text: i18ndc("kcmmouse", "@item:inlistbox", "Input"),
                                functionName: "input",
                            },
                            {
                                text: i18ndc("kcmmouse", "@item:inlistbox", "Output"),
                                functionName: "output",
                            },
                            {
                                text: i18ndc("kcmmouse", "@item:inlistbox", "Both"),
                                functionName: "both",
                            },
                        ]

                        currentIndex: 1
                        textRole: "text"

                        delegate: QQC2.ItemDelegate {
                            required property var model
                            required property int index

                            width: parent.width
                            text: model[classicCapTypeCombobox.textRole]
                            palette.text: classicCapTypeCombobox.palette.text
                            palette.highlightedText: classicCapTypeCombobox.palette.highlightedText
                            font.weight: classicCapTypeCombobox.currentIndex === index ? Font.DemiBold : Font.Normal
                            highlighted: classicCapTypeCombobox.highlightedIndex === index
                            hoverEnabled: classicCapTypeCombobox.hoverEnabled
                        }
                    }

                    QQC2.TextField {
                        id: classicCapInputTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Cap: Input")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        visible: classicCapTypeCombobox.currentValue.functionName !== "output"
                        text: "15"
                    }

                    QQC2.TextField {
                        id: classicCapOutputTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Cap: Output")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        visible: classicCapTypeCombobox.currentValue.functionName !== "input"
                        text: "1.5"
                    }

                    QQC2.TextField {
                        id: classicInputOffsetTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Input Offset")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        text: "0"
                    }

                    QQC2.TextField {
                        id: classicPowerTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Power")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        text: "2"
                    }
                }

                Kirigami.FormLayout {
                    id: jumpProperties
                    twinFormLayouts: generalLayout

                    QQC2.CheckBox {
                        id: jumpGainCheckbox
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:checkbox", "Gain")
                        checked: true
                    }

                    QQC2.TextField {
                        id: jumpSmoothTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Smooth")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        text: "0.5"
                    }

                    QQC2.TextField {
                        id: classicInputTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Input")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        text: "15"
                    }

                    QQC2.TextField {
                        id: classicOutputTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Output")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        text: "1.5"
                    }
                }

                Kirigami.FormLayout {
                    id: naturalProperties
                    twinFormLayouts: generalLayout

                    QQC2.CheckBox {
                        id: naturalGainCheckbox
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:checkbox", "Gain")
                        checked: true
                    }

                    QQC2.TextField {
                        id: naturalDecayRateTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Decay Rate")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        text: "0.1"
                    }

                    QQC2.TextField {
                        id: naturalInputOffsetTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Input Offset")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        text: "0"
                    }

                    QQC2.TextField {
                        id: naturalLimitTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Limit")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        text: "1.5"
                    }
                }

                Kirigami.FormLayout {
                    id: synchronousProperties
                    twinFormLayouts: generalLayout

                    QQC2.CheckBox {
                        id: synchronousGainCheckbox
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:checkbox", "Gain")
                        checked: true
                    }

                    QQC2.TextField {
                        id: synchronousGammaRateTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Gamma")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        text: "1"
                    }

                    QQC2.TextField {
                        id: synchronousSmoothTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Smooth")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        text: "0.5"
                    }

                    QQC2.TextField {
                        id: synchronousMotivityTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Motivity")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        text: "1.5"
                    }

                    QQC2.TextField {
                        id: syncSpeedTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "SyncSpeed")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        text: "5"
                    }
                }

                Kirigami.FormLayout {
                    id: powerProperties
                    twinFormLayouts: generalLayout

                    QQC2.CheckBox {
                        id: powerGainCheckbox
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:checkbox", "Gain")
                        checked: true
                    }

                    QQC2.TextField {
                        id: powerScaleTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Scale")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        visible: powerCapTypeCombobox.currentValue.functionName !== "both"
                        text: "1"
                    }

                    QQC2.ComboBox {
                        id: powerCapTypeCombobox
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:combobox", "Cap Type")
                        Layout.fillWidth: true

                        model: [
                            {
                                text: i18ndc("kcmmouse", "@item:inlistbox", "Input"),
                                functionName: "input",
                            },
                            {
                                text: i18ndc("kcmmouse", "@item:inlistbox", "Output"),
                                functionName: "output",
                            },
                            {
                                text: i18ndc("kcmmouse", "@item:inlistbox", "Both"),
                                functionName: "both",
                            },
                        ]

                        currentIndex: 1
                        textRole: "text"

                        delegate: QQC2.ItemDelegate {
                            required property var model
                            required property int index

                            width: parent.width
                            text: model[powerCapTypeCombobox.textRole]
                            palette.text: powerCapTypeCombobox.palette.text
                            palette.highlightedText: powerCapTypeCombobox.palette.highlightedText
                            font.weight: powerCapTypeCombobox.currentIndex === index ? Font.DemiBold : Font.Normal
                            highlighted: powerCapTypeCombobox.highlightedIndex === index
                            hoverEnabled: powerCapTypeCombobox.hoverEnabled
                        }
                    }

                    QQC2.TextField {
                        id: powerCapInputTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Cap: Input")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        visible: powerCapTypeCombobox.currentValue.functionName !== "output"
                        text: "15"
                    }

                    QQC2.TextField {
                        id: powerCapOutputTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Cap: Output")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        visible: powerCapTypeCombobox.currentValue.functionName !== "input"
                        text: "1.5"
                    }

                    QQC2.TextField {
                        id: powerExponentTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Exponent")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        text: "0.05"
                    }

                    QQC2.TextField {
                        id: powerOutputOffsetTextField
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Output Offset")
                        Layout.fillWidth: true

                        validator: DoubleValidator {}
                        text: "0"
                    }
                }

                Kirigami.FormLayout {
                    id: lookUpTableProperties
                    twinFormLayouts: generalLayout

                    Kirigami.InlineMessage {
                        Kirigami.FormData.isSection: true
                        Layout.fillWidth: true
                        visible: true

                        text: i18ndc("kcmmouse","@inlinemessage", "Libinput custom acceleration profile function points. One number per line.")
                    }

                    QQC2.TextArea {
                        id: powerPointsTextArea
                        Kirigami.FormData.label: i18ndc("kcmmouse", "@label:textfield", "Points")
                        Kirigami.FormData.labelAlignment: Qt.AlignTop
                        Layout.fillWidth: true

                        text: "0.0\n1.0"
                    }
                }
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
                    XYPoint { x: 0; y: 0 }
                    XYPoint { x: 1; y: 1 }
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
                    XYPoint { x: 0; y: 0 }
                    XYPoint { x: 1; y: 1 }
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
                    XYPoint { x: 0; y: 0 }
                    XYPoint { x: 1; y: 1 }
                }
            }
        }
    }
}
