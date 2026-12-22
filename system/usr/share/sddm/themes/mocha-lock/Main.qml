// The login screen, made to look like the lock screen in home/.config/hypr/hyprlock.conf.
// SDDM loads this for each monitor. Sizes and positions are hyprlock's: a font size is points
// at 96 dpi, and a position moves a widget's centre up from the middle of the screen. Weather
// and media are left out, since nothing provides them before login.

import QtQuick
import QtQuick.Window

Rectangle {
    id: root

    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property string clockFont: "Lato"
    property date now: new Date()

    // The last user to log in, or the first one on a new install
    property string firstUser
    readonly property string user: userModel.lastUser || firstUser

    function px(points) {
        return Math.round(points * 96 / 72)
    }

    width: Screen.width
    height: Screen.height
    color: "black"

    Repeater {
        model: userModel
        Item {
            Component.onCompleted: if (index === 0) root.firstUser = model.name
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    // Fades in like hyprlock
    Item {
        anchors.fill: parent
        opacity: 0
        NumberAnimation on opacity { to: 1; duration: 500 }

        // BACKGROUND
        // login-backgrounds.sh names each monitor's image after its position, which
        // Xsetup-monitors gives the X11 layout too. Like hyprlock, a monitor without one shows
        // the whole wallpaper.
        Rectangle {
            anchors.fill: parent
            color: "#1e1e2e"
        }

        Image {
            id: background
            anchors.fill: parent
            source: "backgrounds/" + Screen.virtualX + "_" + Screen.virtualY + ".jpg"
            fillMode: Image.PreserveAspectCrop
        }

        Image {
            anchors.fill: parent
            source: background.status === Image.Error ? "backgrounds/fallback.jpg" : ""
            fillMode: Image.PreserveAspectCrop
        }

        // CLOCK
        ShadowText {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -137
            text: Qt.formatTime(root.now, "HH")
            font.family: root.clockFont
            font.weight: Font.Black
            font.pixelSize: root.px(170)
        }

        ShadowText {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 47
            text: Qt.formatTime(root.now, "mm")
            font.family: root.clockFont
            font.weight: Font.Black
            font.pixelSize: root.px(170)
        }

        // DATE
        ShadowText {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 170
            text: root.now.toLocaleDateString(Qt.locale(), "d MMM dddd")
            font.family: root.font
            font.weight: Font.ExtraBold
            font.pixelSize: root.px(18)
        }

        // PASSWORD
        // On every monitor, unlike hyprlock: when Xsetup-monitors fails, the ultrawide can stay
        // dark or another monitor can end up primary. The keys go to the primary monitor's
        // field, or to the one on the monitor last clicked.
        PasswordField {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 60
            focus: true
            user: root.user
            session: sessionBar.session
        }

        // SESSION AND POWER
        // hyprlock has none, so they're small and in a corner
        SessionBar {
            id: sessionBar
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 40
        }
    }
}
