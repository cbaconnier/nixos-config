import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import ".."

Item {
    id: root

    property bool open: false
    property Item tooltipHost: null

    // The brightness slider drives the laptop backlight: only show it on the internal screen.
    property bool hasBacklight: false
    property string screenName: ""

    readonly property bool keepAwake: awake.awake

    function setKeepAwake(v: bool) {
        awake.apply(v);
    }

    readonly property bool nightLightOn: nightLight.on

    function setNightLight(v: bool) {
        nightLight.apply(v);
    }

    property string currentTheme: "dark"

    property string activeList: ""
    property Item activeAnchor: null

    readonly property int panelWidth: 352

    visible: open
    implicitWidth: panel.width
    implicitHeight: panel.height

    onOpenChanged: {
        if (open) {
            awake.refresh();
            brightness.refresh();
            nightLight.refresh();
            themeQuery.running = true;
            voiceModes.refresh();
        } else {
            root.closeList();
            hue.panelOpen = false;
        }
    }

    function closeList() {
        root.activeList = "";
        root.activeAnchor = null;
    }

    function toggleList(kind: string, anchor: Item) {
        if (root.activeList === kind)
            root.closeList();
        else {
            root.activeList = kind;
            root.activeAnchor = anchor;
            hue.panelOpen = false;
            list.refresh();
        }
    }

    Rectangle {
        id: panel

        width: root.panelWidth + 16
        height: content.implicitHeight + 16
        color: Theme.bg
        border.color: Theme.border
        border.width: 1
        radius: Theme.radius

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: content

            x: 8
            y: 8
            width: root.panelWidth
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Item {
                    Layout.fillWidth: true
                }

                BarButton {
                    icon: "apps"
                    tooltip: "Applications"
                    tooltipHost: root.tooltipHost
                    onClicked: rofiProc.startDetached()
                }

                BarButton {
                    icon: "power"
                    tooltip: "Alimentation"
                    tooltipHost: root.tooltipHost
                    onClicked: powerProc.startDetached()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                AudioControl {
                    Layout.fillWidth: true
                    node: Pipewire.defaultAudioSink
                    showSlider: true
                    tooltipHost: root.tooltipHost
                }

                BarButton {
                    id: speakerExpander

                    icon: root.activeList === "speakers" ? "chevron-up" : "chevron-down"
                    tooltip: "Changer de haut-parleur"
                    tooltipHost: root.tooltipHost
                    checked: root.activeList === "speakers"
                    implicitWidth: 22
                    onClicked: root.toggleList("speakers", speakerExpander)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                AudioControl {
                    Layout.fillWidth: true
                    node: Pipewire.defaultAudioSource
                    showSlider: true
                    isMicrophone: true
                    tooltipHost: root.tooltipHost
                }

                BarButton {
                    id: micExpander

                    icon: root.activeList === "microphones" ? "chevron-up" : "chevron-down"
                    tooltip: "Changer de microphone"
                    tooltipHost: root.tooltipHost
                    checked: root.activeList === "microphones"
                    implicitWidth: 22
                    onClicked: root.toggleList("microphones", micExpander)
                }
            }

            Rectangle {
                visible: root.hasBacklight
                Layout.fillWidth: true
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                implicitHeight: 1
                color: Theme.border
            }

            RowLayout {
                visible: root.hasBacklight
                Layout.fillWidth: true
                spacing: 4

                Brightness {
                    id: brightness

                    Layout.fillWidth: true
                    showSlider: true
                    tooltipHost: root.tooltipHost
                }

                Item {
                    implicitWidth: 22
                    implicitHeight: 1
                }
            }

            Rectangle {
                visible: mouseBattery.visible
                Layout.fillWidth: true
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                implicitHeight: 1
                color: Theme.border
            }

            MouseBattery {
                id: mouseBattery

                Layout.fillWidth: true
                Layout.leftMargin: 6
                Layout.rightMargin: 28
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                implicitHeight: 1
                color: Theme.border
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: "Réglages rapides"
                    color: Theme.alpha(Theme.fg, 0.6)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 1
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: sessionToggles.implicitWidth + 16
                        implicitHeight: sessionToggles.implicitHeight + 16
                        radius: Theme.radius
                        color: Theme.alpha(Theme.fg, 0.05)

                        RowLayout {
                            id: sessionToggles

                            anchors.centerIn: parent
                            spacing: 6

                            Rectangle {
                                implicitWidth: zenRow.implicitWidth
                                implicitHeight: 30
                                radius: Theme.radius
                                color: Zen.active ? Theme.selectedBg : "transparent"
                                clip: true

                                RowLayout {
                                    id: zenRow

                                    spacing: 0

                                    BarButton {
                                        embedded: Zen.active
                                        icon: "layout-sidebar-right-collapse"
                                        tooltip: Zen.active ? "Quitter le mode zen" : "Mode zen"
                                        tooltipHost: root.tooltipHost
                                        onClicked: Zen.active = !Zen.active
                                    }

                                    Item {
                                        Layout.preferredWidth: Zen.active && !Zen.hideClock ? 30 : 0
                                        Layout.preferredHeight: 30
                                        clip: true

                                        Behavior on Layout.preferredWidth {
                                            NumberAnimation {
                                                duration: 150
                                                easing.type: Easing.OutCubic
                                            }
                                        }

                                        BarButton {
                                            embedded: true
                                            icon: "clock-cancel"
                                            tooltip: "Masquer l'heure"
                                            tooltipHost: root.tooltipHost
                                            onClicked: Zen.hideClock = true
                                        }
                                    }
                                }
                            }

                            BarButton {
                                checked: Zen.isBroadcast(root.screenName)
                                icon: "broadcast"
                                tooltip: checked ? "Réafficher le tray et les notifications sur cet écran" : "Partage d'écran : masquer le tray et les notifications sur cet écran"
                                tooltipHost: root.tooltipHost
                                onClicked: Zen.toggleBroadcast(root.screenName)
                            }

                            BarButton {
                                checked: Notifications.dnd
                                icon: Notifications.dnd ? "bell-off" : "bell"
                                tooltip: Notifications.dnd ? "Activer les notifications" : "Désactiver les notifications"
                                tooltipHost: root.tooltipHost
                                onClicked: Notifications.dnd = !Notifications.dnd
                            }

                            KeepAwake {
                                id: awake

                                tooltipHost: root.tooltipHost
                            }                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: lightToggles.implicitWidth + 16
                        implicitHeight: lightToggles.implicitHeight + 16
                        radius: Theme.radius
                        color: Theme.alpha(Theme.fg, 0.05)

                        RowLayout {
                            id: lightToggles

                            anchors.centerIn: parent
                            spacing: 6

                            NightLight {
                                id: nightLight

                                tooltipHost: root.tooltipHost
                            }

                            BarButton {
                                readonly property bool dark: root.currentTheme !== "light"

                                icon: dark ? "sun" : "moon"
                                tooltip: dark ? "Passer au thème clair" : "Passer au thème sombre"
                                tooltipHost: root.tooltipHost
                                onClicked: {
                                    root.open = false;
                                    themeProc.command = ["theme", dark ? "light" : "dark"];
                                    themeProc.startDetached();
                                }
                            }

                            HueLights {
                                id: hue

                                panelHost: root
                                tooltipHost: root.tooltipHost
                            }

                            BarButton {
                                icon: "color-picker"
                                tooltip: "Pipette à couleur"
                                tooltipHost: root.tooltipHost
                                onClicked: {
                                    root.open = false;
                                    pickerProc.startDetached();
                                }
                            }
                        }
                    }

                    Rectangle {
                        visible: YubiKey.plugged || YubiKey.unlocked
                        Layout.fillWidth: true
                        Layout.preferredWidth: yubikeyToggle.implicitWidth + 16
                        implicitHeight: yubikeyToggle.implicitHeight + 16
                        radius: Theme.radius
                        color: Theme.alpha(Theme.fg, 0.05)

                        BarButton {
                            id: yubikeyToggle

                            anchors.centerIn: parent
                            checked: YubiKey.unlocked
                            icon: YubiKey.unlocked ? "lock-open-off" : "lock-key"
                            tooltip: YubiKey.unlocked ? "Verrouiller la YubiKey" : "Déverrouiller la YubiKey"
                            tooltipHost: root.tooltipHost
                            onClicked: {
                                if (YubiKey.unlocked)
                                    YubiKey.lock();
                                else {
                                    root.open = false;
                                    YubiKey.unlock();
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    implicitHeight: voiceModes.implicitHeight + 16
                    radius: Theme.radius
                    color: Theme.alpha(Theme.fg, 0.05)

                    VoiceModes {
                        id: voiceModes

                        anchors.fill: parent
                        anchors.margins: 8
                        tooltipHost: root.tooltipHost
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: panel
        enabled: root.activeList !== ""
        z: 5
        onClicked: root.closeList()
    }

    Rectangle {
        id: dropdown

        readonly property point anchorPos: root.activeAnchor ? root.activeAnchor.mapToItem(root, 0, 0) : Qt.point(0, 0)

        visible: root.activeList !== ""
        z: 10

        x: Math.round(Math.max(0, Math.min(panel.width - width, anchorPos.x + (root.activeAnchor?.width ?? 0) - width)))
        y: Math.round(anchorPos.y + (root.activeAnchor?.height ?? 0) + 4)

        width: 240
        height: list.implicitHeight + 12
        color: Theme.bg
        border.color: Theme.border
        border.width: 1
        radius: Theme.radius

        MouseArea {
            anchors.fill: parent
        }

        AudioDevices {
            id: list

            x: 6
            y: 6
            width: parent.width - 12
            kind: root.activeList === "microphones" ? "microphones" : "speakers"
            onPicked: root.closeList()
        }
    }

    Connections {
        target: hue

        function onPanelOpenChanged() {
            if (hue.panelOpen)
                root.closeList();
        }
    }

    Process {
        id: rofiProc

        command: ["rofi", "-show", "drun", "-modes", "drun"]
    }

    Process {
        id: pickerProc

        command: ["bash", "-c", "sleep 0.3; exec hyprpicker -a"]
    }

    Process {
        id: themeProc
    }

    Process {
        id: themeQuery

        command: ["sh", "-c", "cat \"$HOME/.cache/.current_theme\" 2>/dev/null"]

        stdout: StdioCollector {
            onStreamFinished: root.currentTheme = text.trim() || "dark"
        }
    }

    Process {
        id: powerProc

        command: ["power-menu"]
    }
}
