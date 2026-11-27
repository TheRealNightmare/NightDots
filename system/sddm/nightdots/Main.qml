// ─────────────────────────────────────────────────────────────
//  NightDots — SDDM login screen (Qt 6)
//  Matches the hyprlock lock screen: blurred wallpaper, big clock,
//  date + weather, avatar, pill password field, session + power.
//  Test without logging out:
//    sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/nightdots
// ─────────────────────────────────────────────────────────────
import QtQuick
import QtQuick.Controls
import QtQuick.Effects

Rectangle {
    id: root
    width: 1920
    height: 1080

    // ── Palette (Catppuccin Latte / Mocha, from theme.conf "Mode") ──
    readonly property bool dark: String(config.Mode) === "dark"
    readonly property color base:     dark ? "#1e1e2e" : "#eff1f5"
    readonly property color mantle:   dark ? "#181825" : "#e6e9ef"
    readonly property color surface0: dark ? "#313244" : "#ccd0da"
    readonly property color text:     dark ? "#cdd6f4" : "#4c4f69"
    readonly property color subtext:  dark ? "#a6adc8" : "#6c6f85"
    readonly property color accent:   dark ? "#cba6f7" : "#8839ef"
    readonly property color onAccent: dark ? "#11111b" : "#eff1f5"
    readonly property color red:      dark ? "#f38ba8" : "#d20f39"
    readonly property color yellow:   dark ? "#f9e2af" : "#df8e1d"
    readonly property string fontName: config.Font ? String(config.Font) : "JetBrainsMono Nerd Font"
    readonly property real s: Math.max(0.6, Math.min(stage.width / 1920, stage.height / 1080))   // scale for small/large screens

    color: base

    // ── State ──────────────────────────────────────────────
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    readonly property string userName: users.count > 0 && users.itemAt(userIndex) ? users.itemAt(userIndex).uName : userModel.lastUser
    readonly property string displayName: {
        var it = users.count > 0 ? users.itemAt(userIndex) : null
        if (!it) return userName
        var first = (it.rName || it.uName).split(" ")[0]
        return first.length ? first : it.uName
    }
    readonly property string sessionName: sessions.count > 0 && sessions.itemAt(sessionIndex) ? sessions.itemAt(sessionIndex).sName : ""
    property string weather: ""
    property bool busy: false

    // Invisible helpers that expose model data by index
    Repeater { id: users;    model: userModel;    delegate: Item { property string uName: model.name; property string rName: model.realName || "" } }
    Repeater { id: sessions; model: sessionModel; delegate: Item { property string sName: model.name } }

    function login() {
        if (busy) return
        busy = true
        message.text = ""
        sddm.login(root.userName, password.text, root.sessionIndex)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false
            password.text = ""
            message.text = "Wrong password, try again"
            shake.restart()
            password.forceActiveFocus()
        }
        function onLoginSucceeded() { message.text = "" }
    }

    // ── Background on every screen: wallpaper, blurred when the GPU supports it ──
    readonly property bool hasScreens: typeof screenModel !== "undefined" && screenModel !== null
    Repeater {
        model: root.hasScreens ? screenModel : 1
        delegate: Item {
            readonly property rect g: root.hasScreens && model.geometry ? model.geometry : Qt.rect(0, 0, root.width, root.height)
            x: g.x; y: g.y; width: g.width; height: g.height
            Image {
                id: wallpaper
                anchors.fill: parent
                source: config.Background ? "file://" + config.Background : ""
                fillMode: Image.PreserveAspectCrop
                cache: false
            }
            // Drawn on top of the sharp image; if shaders are unavailable the sharp image still shows
            MultiEffect {
                anchors.fill: parent
                source: wallpaper
                visible: wallpaper.status === Image.Ready
                blurEnabled: true
                blur: 1.0
                blurMax: 48
                brightness: root.dark ? -0.25 : 0.04
                saturation: 0.15
            }
            // Soft tint keeps text readable on any wallpaper
            Rectangle { anchors.fill: parent; color: root.base; opacity: root.dark ? 0.35 : 0.3 }
        }
    }

    // ── Weather (auto location from IP, no key) ────────────
    Component.onCompleted: {
        password.forceActiveFocus()
        var xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE && xhr.status === 200) {
                var w = xhr.responseText.trim().replace("+", "")
                if (w.length > 0 && w.length < 24 && w.indexOf("Unknown") < 0) root.weather = w
            }
        }
        xhr.open("GET", "https://wttr.in/?format=%c%t")
        xhr.send()
    }

    component Pill: Rectangle {
        id: pill
        property string label: ""
        property bool danger: false
        signal clicked()
        height: 44 * root.s
        width: pillText.implicitWidth + 32 * root.s
        radius: height / 2
        color: area.containsMouse ? (danger ? root.red : root.accent)
                                  : Qt.rgba(root.base.r, root.base.g, root.base.b, 0.7)
        border.width: 1
        border.color: root.surface0
        Behavior on color { ColorAnimation { duration: 120 } }
        Text {
            id: pillText
            anchors.centerIn: parent
            text: pill.label
            color: area.containsMouse ? root.onAccent : root.text
            font.family: root.fontName
            font.pixelSize: 16 * root.s
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }


    // ── Everything interactive lives on the primary screen ──
    Item {
        id: stage
        readonly property rect g: {
            var r = root.hasScreens ? screenModel.geometry(screenModel.primary) : Qt.rect(0, 0, 0, 0)
            return (r && r.width > 0) ? r : Qt.rect(0, 0, root.width, root.height)
        }
        x: g.x; y: g.y; width: g.width; height: g.height

        // ── Clock block ────────────────────────────────────────
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: center.top
            anchors.bottomMargin: 60 * root.s
            spacing: 6 * root.s

            Text {
                id: greeting
                anchors.horizontalCenter: parent.horizontalCenter
                color: root.subtext
                font.family: root.fontName
                font.pixelSize: 26 * root.s
                text: {
                    var h = clock.now.getHours()
                    var g = h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 17 ? "Good afternoon" : h < 21 ? "Good evening" : "Good night"
                    return g + ", " + root.displayName
                }
            }
            Text {
                id: clockText
                anchors.horizontalCenter: parent.horizontalCenter
                color: root.text
                font.family: root.fontName
                font.pixelSize: 190 * root.s
                font.weight: Font.ExtraBold
                text: Qt.formatTime(clock.now, "HH:mm")
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: root.text
                font.family: root.fontName
                font.pixelSize: 24 * root.s
                text: Qt.formatDate(clock.now, "dddd, d MMMM") + (root.weather ? "     " + root.weather : "")
            }
        }

        Timer {
            id: clock
            property date now: new Date()
            interval: 1000; running: true; repeat: true
            onTriggered: now = new Date()
        }

        // ── Avatar, name, password ─────────────────────────────
        Column {
            id: center
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 120 * root.s
            spacing: 16 * root.s

            Item {
                id: avatarBox
                width: 120 * root.s; height: width
                anchors.horizontalCenter: parent.horizontalCenter

                // avatar.png is already cut into a circle by install.sh / nightdots-avatar
                Image {
                    id: avatarImg
                    anchors.fill: parent
                    source: config.Avatar ? "file://" + config.Avatar : ""
                    sourceSize: Qt.size(256, 256)
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                    mipmap: true
                    cache: false
                }
                // Fallback: initial letter when there's no avatar image
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: root.accent
                    visible: avatarImg.status !== Image.Ready
                    Text {
                        anchors.centerIn: parent
                        text: root.displayName.charAt(0).toUpperCase()
                        color: root.onAccent
                        font.family: root.fontName
                        font.pixelSize: parent.height * 0.45
                        font.bold: true
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.color: root.accent
                    border.width: 3
                }
            }

            // Name — click to switch user when there are several
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.displayName + (users.count > 1 ? "  󰁅" : "")
                color: root.text
                font.family: root.fontName
                font.pixelSize: 22 * root.s
                font.bold: true
                MouseArea {
                    anchors.fill: parent
                    enabled: users.count > 1
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: { root.userIndex = (root.userIndex + 1) % users.count; password.forceActiveFocus() }
                }
            }

            TextField {
                id: password
                objectName: "password"
                width: 360 * root.s
                height: 56 * root.s
                anchors.horizontalCenter: parent.horizontalCenter
                echoMode: TextInput.Password
                passwordCharacter: "●"
                placeholderText: "󰌾  Password"
                placeholderTextColor: root.subtext
                horizontalAlignment: TextInput.AlignHCenter
                color: root.text
                font.family: root.fontName
                font.pixelSize: 18 * root.s
                enabled: !root.busy
                background: Rectangle {
                    radius: height / 2
                    color: Qt.rgba(root.base.r, root.base.g, root.base.b, 0.8)
                    border.width: password.activeFocus ? 2 : 1
                    border.color: message.text ? root.red : (password.activeFocus ? root.accent : root.surface0)
                }
                onAccepted: root.login()

                SequentialAnimation {
                    id: shake
                    property real d: 10 * root.s
                    NumberAnimation { target: password; property: "anchors.horizontalCenterOffset"; to: -shake.d; duration: 50 }
                    NumberAnimation { target: password; property: "anchors.horizontalCenterOffset"; to: shake.d; duration: 70 }
                    NumberAnimation { target: password; property: "anchors.horizontalCenterOffset"; to: -shake.d / 2; duration: 60 }
                    NumberAnimation { target: password; property: "anchors.horizontalCenterOffset"; to: 0; duration: 50 }
                }
            }

            Text {
                id: message
                anchors.horizontalCenter: parent.horizontalCenter
                color: root.red
                font.family: root.fontName
                font.pixelSize: 15 * root.s
                text: ""
                visible: text.length > 0
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: root.yellow
                font.family: root.fontName
                font.pixelSize: 15 * root.s
                text: "󰪛  Caps Lock is on"
                visible: keyboard.capsLock && message.text.length === 0
            }
        }

        // ── Bottom bar: session (left), power (right) ──────────
        Pill {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: 32 * root.s
            visible: sessions.count > 0
            label: "󰍹  " + root.sessionName + (sessions.count > 1 ? "  󰁅" : "")
            onClicked: { root.sessionIndex = (root.sessionIndex + 1) % sessions.count; password.forceActiveFocus() }
        }

        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 32 * root.s
            spacing: 10 * root.s

            Pill { label: "󰤄"; visible: sddm.canSuspend; onClicked: sddm.suspend() }
            Pill { label: "󰜉"; visible: sddm.canReboot; onClicked: sddm.reboot() }
            Pill { label: "󰐥"; danger: true; visible: sddm.canPowerOff; onClicked: sddm.powerOff() }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 44 * root.s
            color: root.subtext
            font.family: root.fontName
            font.pixelSize: 14 * root.s
            text: sddm.hostName
        }
    }
}
