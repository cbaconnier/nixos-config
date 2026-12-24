import QtQuick
import QtQuick.Effects
import ".."

// White SVG from ../icons/game, or ../icons/<dir>/ for "<dir>/name" (see CREDITS.md there), tinted with `color`.
Item {
    id: root

    property string icon
    property color color: Theme.fg
    property int size: 20

    implicitWidth: size
    implicitHeight: size

    Image {
        id: image

        anchors.fill: parent
        source: root.icon ? Qt.resolvedUrl("../icons/" + (root.icon.includes("/") ? root.icon : "game/" + root.icon) + ".svg") : ""
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        visible: false
    }

    MultiEffect {
        anchors.fill: image
        source: image
        colorization: 1
        colorizationColor: root.color
    }
}
