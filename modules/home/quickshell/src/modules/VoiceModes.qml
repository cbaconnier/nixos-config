import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import ".."

ColumnLayout {
    id: root

    property Item tooltipHost: null
    property bool listening: false
    property bool expanded: false

    readonly property string sourceName: Pipewire.defaultAudioSource?.name ?? ""
    readonly property string mode: modes.find(m => sourceName === m.mode + "_source")?.mode ?? "default"
    property string env: "normal"
    property string group: "solo"

    readonly property var currentMode: modes.find(m => m.mode === mode)
    readonly property var currentEnv: envs.find(e => e.env === env) ?? envs[0]
    readonly property var currentGroup: groups.find(g => g.group === group) ?? groups[0]

    spacing: 6

    function refresh() {
        queryProc.running = true;
        envProc.running = true;
        groupProc.running = true;
    }

    function switchTo(next: string) {
        modeProc.command = ["voice-mode", next];
        modeProc.running = true;
    }

    function switchEnv(next: string) {
        modeProc.command = ["voice-mode", root.mode, next];
        modeProc.running = true;
        root.env = next;
    }

    function switchGroup(next: string) {
        modeProc.command = ["voice-mode", root.mode, next];
        modeProc.running = true;
        root.group = next;
    }

    function toggleListen() {
        listenProc.command = ["voice", root.listening ? "unlisten" : "listen"];
        listenProc.running = true;
        root.listening = !root.listening;
    }

    Component.onCompleted: refresh()

    // Icons are names of ../icons/game.
    readonly property var modes: [
        {
            mode: "default",
            icon: "microphone",
            tip: "Default"
        },
        {
            mode: "plain",
            icon: "person",
            tip: "Naturelle"
        },
        {
            mode: "storyteller",
            icon: "open-book",
            tip: "Storyteller"
        },
        {
            mode: "double-entity",
            icon: "duality",
            tip: "Double Entity"
        },
        {
            mode: "mind-flayer",
            icon: "squid-head",
            tip: "Flagelleur"
        },
        {
            mode: "dragon",
            icon: "dragon-head",
            tip: "Dragon"
        },
        {
            mode: "banshee",
            icon: "screaming",
            tip: "Banshee"
        },
        {
            mode: "ghost",
            icon: "ghost",
            tip: "Ghost"
        },
        {
            mode: "walkie-talkie",
            icon: "walkie-talkie",
            tip: "Walkie-talkie"
        },
        {
            mode: "robot",
            icon: "vintage-robot",
            tip: "Robot"
        },
        {
            mode: "imp",
            icon: "imp-laugh",
            tip: "Imp"
        },
        {
            mode: "oracle",
            icon: "crystal-ball",
            tip: "Oracle"
        },
        {
            mode: "ogre",
            icon: "ogre",
            tip: "Ogre"
        },
        {
            mode: "pumpking",
            icon: "pumpkin-lantern",
            tip: "Pumpking"
        }
    ]

    readonly property var envs: [
        {
            env: "normal",
            icon: "cancel",
            tip: "Normal"
        },
        {
            env: "cave",
            icon: "cave-entrance",
            tip: "Caverne"
        },
        {
            env: "well",
            icon: "well",
            tip: "Puits"
        },
        {
            env: "church",
            icon: "church",
            tip: "Église"
        },
        {
            env: "pit",
            icon: "hole-ladder",
            tip: "Fosse"
        },
        {
            env: "door",
            icon: "wooden-door",
            tip: "Derrière une porte"
        },
        {
            env: "far",
            icon: "mountains",
            tip: "Au loin"
        }
    ]

    readonly property var groups: [
        {
            group: "solo",
            icon: "cancel",
            tip: "Seul"
        },
        {
            group: "choir",
            icon: "three-friends",
            tip: "Chœur"
        }
    ]

    component ModeButton: BarButton {
        required property var modelData

        gameIcon: modelData.icon
        tooltip: modelData.tip
        tooltipHost: root.tooltipHost
        checked: root.mode === modelData.mode
        enabled: !modeProc.running
        onClicked: root.switchTo(modelData.mode)
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        BarButton {
            icon: "headphones"
            tooltip: root.listening ? "Ne plus s'écouter" : "S'écouter"
            tooltipHost: root.tooltipHost
            checked: root.listening
            onClicked: root.toggleListen()
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 30
            radius: Theme.radius
            color: summaryArea.containsMouse ? Theme.alpha(Theme.fg, 0.12) : "transparent"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 8

                GameIcon {
                    icon: root.currentMode.icon
                }

                Text {
                    Layout.fillWidth: true
                    text: [root.currentMode.tip, root.env === "normal" ? "" : root.currentEnv.tip, root.group === "solo" ? "" : root.currentGroup.tip].filter(t => t).join(" · ")
                    color: Theme.fg
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                }

                Icon {
                    icon: root.expanded ? "chevron-up" : "chevron-down"
                    opacity: 0.6
                }
            }

            MouseArea {
                id: summaryArea

                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.expanded = !root.expanded
            }
        }
    }

    ColumnLayout {
        Layout.alignment: Qt.AlignHCenter
        visible: root.expanded
        spacing: 6

        RowLayout {
            spacing: 6

            Repeater {
                model: root.modes.slice(0, 7)

                ModeButton {}
            }
        }

        RowLayout {
            spacing: 6

            Repeater {
                model: root.modes.slice(7)

                ModeButton {}
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.border
        }

        RowLayout {
            spacing: 6

            Repeater {
                model: root.envs

                BarButton {
                    required property var modelData

                    gameIcon: modelData.icon
                    tooltip: modelData.tip
                    tooltipHost: root.tooltipHost
                    checked: root.env === modelData.env
                    enabled: !modeProc.running
                    onClicked: root.switchEnv(modelData.env)
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.border
        }

        RowLayout {
            spacing: 6

            Repeater {
                model: root.groups

                BarButton {
                    required property var modelData

                    gameIcon: modelData.icon
                    tooltip: modelData.tip
                    tooltipHost: root.tooltipHost
                    checked: root.group === modelData.group
                    enabled: !modeProc.running
                    onClicked: root.switchGroup(modelData.group)
                }
            }
        }
    }

    Process {
        id: modeProc
    }

    Process {
        id: listenProc

        onRunningChanged: if (!running)
            root.refresh()
    }

    Process {
        id: envProc

        command: ["sh", "-c", "cat \"$XDG_RUNTIME_DIR/voice-env\" 2>/dev/null || echo normal"]

        stdout: StdioCollector {
            onStreamFinished: root.env = text.trim()
        }
    }

    Process {
        id: groupProc

        command: ["sh", "-c", "cat \"$XDG_RUNTIME_DIR/voice-group\" 2>/dev/null || echo solo"]

        stdout: StdioCollector {
            onStreamFinished: root.group = text.trim()
        }
    }

    Process {
        id: queryProc

        command: ["systemctl", "--user", "is-active", "voice-listen"]

        stdout: StdioCollector {
            onStreamFinished: root.listening = text.trim() === "active"
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}
