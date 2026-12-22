// The session to start, then restart and power off. Clicking the session picks the next one.

import QtQuick

Row {
    id: bar

    property int session: sessionModel.lastIndex

    component Button: ShadowText {
        id: button

        signal clicked

        opacity: mouse.containsMouse ? 1 : 0.6
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 16

        MouseArea {
            id: mouse
            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    spacing: 24

    Repeater {
        id: sessions
        model: sessionModel

        Button {
            text: "\u{f0379}  " + model.name
            visible: index === bar.session
            onClicked: bar.session = (bar.session + 1) % sessions.count
        }
    }

    Button {
        text: "\u{f0709}"
        visible: sddm.canReboot
        onClicked: sddm.reboot()
    }

    Button {
        text: "\u{f0425}"
        visible: sddm.canPowerOff
        onClicked: sddm.powerOff()
    }
}
