import QtQuick
import qs.colors

// A Material Symbols icon, named by its ligature ("lock", "favorite", ...).
// Needs the "Material Symbols Rounded" font (AUR: ttf-material-symbols-variable).
Text {
    property bool filled: false
    property int weight: 500

    font.family: "Material Symbols Rounded"
    font.variableAxes: ({ "FILL": filled ? 1 : 0, "wght": weight })
    color: Colors.on_surface
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
