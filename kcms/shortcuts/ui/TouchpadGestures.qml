
import QtCore
import QtQml
import QtQml.Models as QQM
import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Dialogs
import QtQuick.Layouts as QQL

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCMUtils
import org.kde.private.kcms.shortcuts as Private


KCMUtils.ScrollViewKCM {
    title: i18nc("@title", "Touchpad Gestures")

    ListView {
        id: components
        clip: true
        model: kcm.shortcutsModel

        delegate: QQC.ItemDelegate {
            id: actionDelegate

            text: model.display
            icon.name: model.decoration
        }

        section.delegate: Kirigami.ListSectionHeader {
            label: model.display
            icon: model.decoration
        }

        anchors.fill: parent
    }

}
