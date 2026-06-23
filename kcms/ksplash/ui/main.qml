/*
    SPDX-FileCopyrightText: 2014 Marco Martin <mart@kde.org>
    SPDX-FileCopyrightText: 2023 ivan tkachenko <me@ratijas.tk>

    SPDX-License-Identifier: LGPL-2.0-only
*/

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Window
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.newstuff as NewStuff
import org.kde.kcmutils as KCM

KCM.GridViewKCM {
    id: root

    KCM.SettingStateBinding {
        configObject: kcm.splashScreenSettings
        settingName: "theme"
        extraEnabledConditions: !kcm.testing
    }

    view.model: kcm.splashSortedModel
    //NOTE: pay attention to never break this binding
    view.currentIndex: kcm.sortModelPluginIndex(kcm.splashScreenSettings.theme)

    actions: [
        Kirigami.Action {
            displayComponent: RowLayout {
                QQC2.Label {
                    id: delayLabel
                    text: i18nc("@label", "Delay:")
                }
                QQC2.SpinBox {
                    id: exitDelaySpinBox
                    from: 0
                    to: 60000
                    stepSize: 200

                    value: kcm.splashScreenSettings.exitDelay
                    onValueChanged: kcm.splashScreenSettings.exitDelay = value

                    textFromValue: function(value, locale) {
                        return i18ncp("@item:valuesuffix, %1 is splash delay in ms", "%1 ms", "%1 ms", value)
                    }

                    valueFromText: (text, locale) => {
                        return Number.fromLocaleString(locale, text.replace(i18ncp("short for millisecond(s)", "ms", "ms"), ""))
                    }
                }
            }
        },
        NewStuff.Action {
            id: newStuffButton
            text: i18nc("@action:button", "&Get New…")
            configFile: "ksplash.knsrc"
            viewMode: NewStuff.Page.ViewMode.Preview
            onEntryEvent: function(entry, event) {
                if (event === NewStuff.Entry.StatusChangedEvent) {
                    kcm.ghnsEntryChanged(entry);
                }
            }
        }
    ]

    headerPaddingEnabled: false // Let the InlineMessage touch the edges
    header: Kirigami.InlineMessage {
        id: testingFailedLabel
        showCloseButton: true
        position: Kirigami.InlineMessage.Position.Header
        type: Kirigami.MessageType.Error

        Connections {
            target: kcm
            function onTestingFailed(processErrorOutput) {
                testingFailedLabel.text = i18nc("@info:status", "Failed to show the splash screen preview.")
                if (processErrorOutput) {
                    testingFailedLabel.text += "\n" + processErrorOutput
                }
                testingFailedLabel.visible = true
            }
            function onError(text) {
                testingFailedLabel.text = text
                testingFailedLabel.visible = true
            }
        }
    }

    view.delegate: KCM.GridDelegate {
        id: delegate

        text: model.display
        toolTip: model.description

        thumbnailAvailable: model.screenshot.toString() !== ""
        thumbnail: Image {
            anchors.fill: parent
            source: model.screenshot
            sourceSize: Qt.size(delegate.GridView.view.cellWidth * Screen.devicePixelRatio,
                                delegate.GridView.view.cellHeight * Screen.devicePixelRatio)
            opacity: model.pendingDeletion ? 0.3 : 1
        }
        actions: [
            Kirigami.Action {
                visible: model.pluginName !== "None"
                icon.name: "media-playback-start"
                tooltip: i18nc("@info:tooltip", "Preview splash screen")
                onTriggered: kcm.test(model.pluginName)
            },
            Kirigami.Action {
                visible: model.pluginName !== "None"
                icon.name: model.pendingDeletion ? "edit-undo" : "edit-delete"
                tooltip: if (enabled) {
                    return i18nc("@info:tooltip", "Remove splash screen");
                } else if (model.uninstallable) {
                    return i18nc("@info:tooltip", "Cannot delete the active splash screen");
                } else {
                    return i18nc("@info:tooltip", "Cannot delete system-installed splash screens");
                }
                enabled: model.uninstallable && !delegate.GridView.isCurrentItem
                onTriggered: model.pendingDeletion = !model.pendingDeletion
            }
        ]
        onClicked: {
            kcm.splashScreenSettings.theme = model.pluginName;
            view.forceActiveFocus();
        }
        onDoubleClicked: {
            kcm.save();
        }
    }
}
