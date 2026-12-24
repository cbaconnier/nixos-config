import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import "."
import "modules"

Scope {
    id: bar

    required property ShellScreen screen
    property var kioskWorkspaces: new Set()

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)
    readonly property int activeWorkspaceId: monitor?.activeWorkspace?.id ?? -1
    readonly property bool inKiosk: kioskWorkspaces.has(activeWorkspaceId)

    readonly property bool broadcast: Zen.isBroadcast(screen.name)

    property bool hovering: false
    readonly property bool revealed: !inKiosk || hovering

    Timer {
        id: hideTimer
        interval: Theme.hideDelayMs
        onTriggered: bar.hovering = false
    }

    function onEnter() {
        hideTimer.stop();
        bar.hovering = true;
    }

    function onLeave() {
        hideTimer.restart();
    }

    PanelWindow {
        id: win

        screen: bar.screen
        visible: bar.revealed
        color: "transparent"

        readonly property bool panelOpen: menu.open || battery.detailsOpen || clock.calendarOpen || notifIndicator.detailsOpen

        implicitHeight: bar.screen.height

        anchors {
            top: true
            left: true
            right: true
        }

        WlrLayershell.keyboardFocus: clock.calendarOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        exclusionMode: ExclusionMode.Normal
        exclusiveZone: bar.inKiosk ? 0 : Theme.barHeight

        mask: Region {
            item: maskItem

            Region {
                x: clock.dialogOpen ? clock.panelRect.x : 0
                y: clock.dialogOpen ? clock.panelRect.y : 0
                width: clock.dialogOpen ? clock.panelRect.width : 0
                height: clock.dialogOpen ? clock.panelRect.height : 0
            }

            Region {
                x: clock.dialogOpen ? clock.dialogRect.x : 0
                y: clock.dialogOpen ? clock.dialogRect.y : 0
                width: clock.dialogOpen ? clock.dialogRect.width : 0
                height: clock.dialogOpen ? clock.dialogRect.height : 0
            }
        }

        Item {
            id: maskItem

            width: win.width
            height: win.panelOpen && !clock.dialogOpen ? win.height : Theme.barHeight
        }

        MouseArea {
            anchors.fill: parent
            enabled: win.panelOpen
            z: 0
            onClicked: {
                menu.open = false;
                battery.detailsOpen = false;
                clock.calendarOpen = false;
                notifIndicator.detailsOpen = false;
            }
        }

        Rectangle {
            id: barStrip

            z: 1
            width: parent.width
            height: Theme.barHeight
            color: Theme.bg
            border.color: Theme.border
            border.width: 1

            HoverHandler {
                onHoveredChanged: hovered ? bar.onEnter() : bar.onLeave()
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.gap
                anchors.rightMargin: Theme.gap
                spacing: 0

                Workspaces {
                    monitor: bar.monitor
                }

                Separator {
                    visible: media.visible
                }

                MediaPlayer {
                    id: media

                    tooltipHost: tooltip
                }

                Item {
                    Layout.fillWidth: true
                }

                Clock {
                    id: clock

                    visible: !Zen.active || !Zen.hideClock
                    panelHost: panelLayer
                    tooltipHost: tooltip
                }

                RowLayout {
                    visible: !Zen.active
                    spacing: Theme.itemSpacing
                    Layout.fillWidth: false

                    Separator {}

                    Battery {
                        id: battery

                        panelHost: panelLayer
                    }

                    MouseBattery {
                        barIcon: true
                        tooltipHost: tooltip
                    }

                    Tray {
                        visible: !bar.broadcast
                    }

                    AudioControl {
                        node: Pipewire.defaultAudioSource
                        isMicrophone: true
                        visible: !muted
                        tooltipHost: tooltip
                    }

                    NotificationIndicator {
                        id: notifIndicator

                        hidden: bar.broadcast

                        panelHost: panelLayer
                        tooltipHost: tooltip
                    }

                    BarButton {
                        visible: Notifications.dnd && !bar.broadcast
                        icon: "bell-off"
                        tooltip: "Activer les notifications"
                        tooltipHost: tooltip
                        onClicked: Notifications.dnd = false
                    }

                    BarButton {
                        visible: menu.keepAwake
                        icon: "zzz-off"
                        tooltip: "Activer la mise en veille"
                        tooltipHost: tooltip
                        onClicked: menu.setKeepAwake(false)
                    }

                    BarButton {
                        visible: YubiKey.plugged && !YubiKey.unlocked
                        icon: "lock-key"
                        tooltip: "Déverrouiller la YubiKey"
                        tooltipHost: tooltip
                        onClicked: YubiKey.unlock()
                    }

                    BarButton {
                        visible: menu.nightLightOn
                        icon: "sunset-2"
                        tooltip: "Désactiver le filtre lumière chaude"
                        tooltipHost: tooltip
                        onClicked: menu.setNightLight(false)
                    }
                }

                BarButton {
                    id: menuButton

                    icon: "dots-vertical"
                    tooltip: Zen.active ? "Menu — Mode zen actif" : "Menu"
                    tooltipHost: tooltip
                    checked: menu.open
                    onClicked: menu.open = !menu.open
                }
            }
        }

        Item {
            id: panelLayer

            anchors.fill: parent
            z: 2
        }

        Menu {
            id: menu

            tooltipHost: tooltip
            screenName: bar.screen.name
            hasBacklight: /^(eDP|LVDS|DSI)/.test(bar.screen.name)
            z: 2

            onOpenChanged: if (open)
                menu.x = Math.round(Math.max(4, Math.min(win.width - menu.width - 4, menuButton.mapToItem(win.contentItem, 0, 0).x + menuButton.width - menu.width)))

            y: Theme.barHeight + 4
        }

        Tooltip {
            id: tooltip

            delay: menu.open ? 300 : 600
            z: 3
        }

        Connections {
            target: menu

            function onOpenChanged() {
                if (menu.open)
                    bar.onEnter();
                else
                    bar.onLeave();
            }
        }
    }

    PanelWindow {
        screen: bar.screen
        visible: bar.inKiosk && !bar.revealed
        implicitHeight: Theme.hoverZoneHeight
        WlrLayershell.layer: WlrLayer.Overlay
        exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            left: true
            right: true
        }

        color: Qt.rgba(0, 0, 0, 0.01)

        HoverHandler {
            onHoveredChanged: if (hovered)
                bar.onEnter()
        }
    }
}
