// Region selector modelled on the YoRHa "slurp clone" in flick0/dotfiles (hyprland-yorha branch),
// rewritten for Quickshell.
import QtQuick
import QtQuick.Effects
import QtQuick.Window

Item {
    id: root
    property color tint: "#57544a"      // triangles (set from Noctalia)
    property color line: "#f4f0e1"      // selection border and glow (set from Noctalia)
    property color labelBg: "#1e1e2e"
    property color labelText: "#f4f0e1"
    property string labelPrefix: ""
    property point pointer: Qt.point(0, 0)
    property real pxScale: Screen.devicePixelRatio   // screen pixels per logical pixel
    property real cellW: 130          // triangle size
    readonly property real cellH: Math.sqrt(cellW * cellW * 0.75)
    readonly property int cols: Math.ceil(width * 2 / cellW) + 1
    readonly property int rows: Math.ceil(height / cellH) + 1
    readonly property real reachMax: Math.hypot(width, height) * 2

    property point origin: Qt.point(width / 2, height / 2)
    property point from: Qt.point(0, 0)
    property point to: Qt.point(0, 0)
    property bool selecting: false
    readonly property rect area: Qt.rect(Math.min(from.x, to.x), Math.min(from.y, to.y),
                                         Math.abs(to.x - from.x), Math.abs(to.y - from.y))
    property real sweepIn: 0
    property real sweepOut: 0

    signal picked(rect area)
    signal cancelled()

    // Enter or Space takes the picture of whatever is selected
    function confirm() {
        if (selecting && !outro.running && area.width >= 3 && area.height >= 3) picked(area);
    }
    Keys.onReturnPressed: confirm()
    Keys.onEnterPressed: confirm()   // keypad
    Keys.onSpacePressed: confirm()

    function cancel() { if (!outro.running) { selecting = false; outro.start(); } }

    NumberAnimation { id: intro; target: root; property: "sweepIn"; from: 0; to: root.reachMax; duration: 1100; easing.type: Easing.OutSine }
    SequentialAnimation {
        id: outro
        NumberAnimation { target: root; property: "sweepOut"; from: 0; to: root.reachMax; duration: 650; easing.type: Easing.InSine }
        ScriptAction { script: root.cancelled() }
    }
    // wait a moment so the sweep can start from the pointer
    Timer { interval: 60; running: true; onTriggered: intro.start() }

    Repeater {
        model: root.cols * root.rows
        delegate: Item {
            id: cell
            required property int index
            readonly property int cx: index % root.cols
            readonly property int cy: Math.floor(index / root.cols)
            readonly property bool flipped: cx % 2 === 0 ? cy % 2 === 1 : cy % 2 === 0
            readonly property real jitter: Math.random()
            readonly property real midX: cx * root.cellW / 2
            readonly property real midY: cy * root.cellH
            readonly property real away: Math.hypot(midX - root.origin.x, midY - root.origin.y)
            readonly property bool lit: root.sweepIn > away * (1 + jitter)
            readonly property bool gone: root.sweepOut > away * (1 + jitter)
            // fold away anything on or near the selection
            readonly property bool cut: {
                if (!root.selecting) return false;
                const dx = Math.max(root.area.x - midX, 0, midX - root.area.x - root.area.width);
                const dy = Math.max(root.area.y - midY, 0, midY - root.area.y - root.area.height);
                if (dx < root.cellW * 0.3) {
                    // above and below: clear every other triangle one row further, leaving teeth
                    const above = midY < root.area.y;
                    const outward = above ? flipped : !flipped;
                    const edge = root.cellW * 0.6;
                    return dy < edge || (outward && dy < edge + root.cellH);
                }
                return Math.hypot(dx, dy) < root.cellW * 0.48 + jitter * root.cellW * 0.22;
            }
            property real flash: 0

            x: midX - root.cellW / 2
            y: midY - root.cellH / 2
            width: root.cellW
            height: root.cellH

            onLitChanged: if (lit) flashAnim.start()
            NumberAnimation { id: flashAnim; target: cell; property: "flash"; from: 0.5; to: 0; duration: 500; easing.type: Easing.OutCubic }

            Canvas {
                anchors.fill: parent
                anchors.margins: 1.5
                opacity: cell.lit && !cell.gone && !cell.cut ? 0.5 + cell.flash : 0
                scale: cell.lit && !cell.gone && !cell.cut ? 1 : 0.15
                Behavior on opacity { NumberAnimation { duration: 180 } }
                Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                property color fill: root.tint
                onFillChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d");
                    c.reset();
                    c.fillStyle = fill;
                    c.beginPath();
                    if (cell.flipped) { c.moveTo(0, height); c.lineTo(width, height); c.lineTo(width / 2, 0); }
                    else { c.moveTo(0, 0); c.lineTo(width, 0); c.lineTo(width / 2, height); }
                    c.fill();
                }
            }
        }
    }

    Rectangle {
        id: border_
        x: root.area.x; y: root.area.y
        width: root.area.width; height: root.area.height
        visible: root.selecting
        color: "transparent"
        border.color: root.line
        border.width: 3
        layer.enabled: visible && width > 0 && height > 0
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: root.line
            shadowBlur: 1.0
            autoPaddingEnabled: true
            SequentialAnimation on shadowScale {
                loops: Animation.Infinite
                NumberAnimation { to: 1.02; duration: 1200; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0; duration: 1200; easing.type: Easing.InOutSine }
            }
        }
    }

    // size of the picture, just above the pointer
    Rectangle {
        id: sizeTag
        visible: root.selecting && root.area.width >= 1 && root.area.height >= 1
        width: sizeText.implicitWidth + 16
        height: sizeText.implicitHeight + 8
        radius: 6
        color: root.labelBg
        border.color: root.line
        x: Math.max(4, Math.min(root.width - width - 4, root.pointer.x - width / 2))
        // drops below the pointer only when there is no room above
        y: root.pointer.y - height - 14 >= 4 ? root.pointer.y - height - 14 : root.pointer.y + 24
        Text {
            id: sizeText
            anchors.centerIn: parent
            text: root.labelPrefix + Math.round(root.area.width * root.pxScale) + "x"
                  + Math.round(root.area.height * root.pxScale)
            color: root.labelText
            font.pixelSize: 14
            font.bold: true
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.CrossCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) { root.cancel(); return; }
            root.pointer = Qt.point(mouse.x, mouse.y);
            root.from = root.pointer;
            root.to = root.from;
            root.selecting = true;
        }
        onPositionChanged: mouse => {
            root.pointer = Qt.point(mouse.x, mouse.y);
            if (!intro.running && root.sweepIn === 0) root.origin = Qt.point(mouse.x, mouse.y);
            if (root.selecting && (mouse.buttons & Qt.LeftButton)) root.to = Qt.point(mouse.x, mouse.y);
        }
        onReleased: mouse => {
            if (mouse.button !== Qt.LeftButton || !root.selecting) return;
            // keep the selection up; a plain click clears it
            if (root.area.width < 3 || root.area.height < 3) root.selecting = false;
        }
    }
}
