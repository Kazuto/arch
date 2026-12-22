// hyprlock's input-field: a dark pill with a dot for each character. The outline is invisible
// until it shows the check and fail colours. The rest follows hyprlock's defaults: dots a
// quarter of the height, the text at a quarter of the height in points, the field wide enough
// for it, and 800ms for colours and width.

import QtQuick

FocusScope {
    id: field

    required property string user
    required property int session
    property bool checking: false
    property bool failed: false

    readonly property color fontColor: failed ? "#f38ba8" : "white"

    // The outline is drawn around this size
    width: input.text ? 260 : Math.max(260, placeholder.implicitWidth + height)
    height: 56

    Behavior on width {
        NumberAnimation { duration: 800; easing.type: Easing.Bezier; easing.bezierCurve: [0, 0.75, 0.15, 1, 1, 1] }
    }

    Connections {
        target: sddm

        function onLoginFailed() {
            field.checking = false
            field.failed = true
            input.text = ""
            failTimer.restart()
        }
    }

    // fail_timeout
    Timer {
        id: failTimer
        interval: 2000
        onTriggered: field.failed = false
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: height / 2
        color: "transparent"
        border.width: 2
        border.color: field.checking ? "#a6e3a1" : field.failed && !input.text ? "#f38ba8" : "transparent"

        Behavior on border.color {
            ColorAnimation { duration: 800 }
        }
    }

    Rectangle {
        id: inner
        anchors.fill: parent
        radius: height / 2
        color: Qt.rgba(0, 0, 0, 0.8)
        // As many dots as fit between paddings as wide as the space above and below them
        Row {
            anchors.centerIn: parent
            spacing: 4

            Repeater {
                model: Math.min(input.text.length, Math.round((inner.width - (inner.height - 14)) / 18))

                Rectangle {
                    width: 14
                    height: 14
                    radius: 7
                    color: field.fontColor
                    opacity: 0
                    NumberAnimation on opacity { to: 1; duration: 200 }
                }
            }
        }

        Text {
            id: placeholder
            anchors.centerIn: parent
            visible: !input.text && !field.checking
            text: field.failed ? "Authentication failed" : "  " + field.user
            color: field.fontColor
            renderType: Text.NativeRendering
            font.family: "JetBrainsMono Nerd Font"
            font.hintingPreference: Font.PreferFullHinting
            font.pixelSize: 19
        }
    }

    // Takes the keys. The dots above show what it holds.
    TextInput {
        id: input
        anchors.fill: parent
        opacity: 0
        focus: true
        echoMode: TextInput.Password
        readOnly: field.checking

        onTextChanged: if (text) field.failed = false
        onAccepted: {
            if (!text) return
            field.checking = true
            sddm.login(field.user, text, field.session)
        }
        Keys.onEscapePressed: text = ""
    }
}
