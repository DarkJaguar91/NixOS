import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: shell
    property var palette: ({})
    property bool frozen: false
    property var crop: []
    // set by `yorha-shot video`: hand the selection to the recorder instead
    readonly property bool video: Quickshell.env("YORHA_MODE") === "video"
    // the focused monitor (set by the yorha-shot command), else the first
    readonly property var target: Quickshell.screens.find(s => s.name === Quickshell.env("YORHA_OUTPUT")) ?? Quickshell.screens[0]
    readonly property string still: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/yorha-freeze.ppm"

    function finish() {
        Quickshell.execDetached(["rm", "-f", still]);
        Qt.quit();
    }

    // written by Noctalia from templates/yorha-shot.json whenever the theme changes
    FileView {
        path: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/noctalia/yorha-shot.json"
        blockLoading: true
        onLoaded: {
            try { shell.palette = JSON.parse(text()); }
            catch (e) { console.warn("yorha-shot: bad colour file", e); }
        }
    }

    // 1. freeze: take the whole screen before anything is drawn over it
    Process {
        running: true
        command: ["grim", "-t", "ppm", "-o", shell.target.name, shell.still]
        onExited: code => {
            if (code === 0) shell.frozen = true;
            else shell.finish();
        }
    }

    PanelWindow {
        id: overlay
        screen: shell.target
        visible: shell.frozen
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "yorha-shot"

        Image {
            id: picture
            anchors.fill: parent
            source: shell.frozen ? "file://" + shell.still : ""
            cache: false
        }

        Loader {
            anchors.fill: parent
            active: shell.frozen
            focus: true
            sourceComponent: Selector {
                focus: true
                pxScale: picture.implicitWidth > 0 && width > 0 ? picture.implicitWidth / width : 1
                tint: shell.palette.tint || "#57544a"
                line: shell.video ? shell.palette.record || "#ffb4ab" : shell.palette.line || "#f4f0e1"
                labelPrefix: shell.video ? "REC  " : ""
                labelBg: shell.palette.labelBg || "#1e1e2e"
                labelText: shell.palette.labelText || "#f4f0e1"
                Keys.onEscapePressed: cancel()
                onCancelled: shell.finish()
                onPicked: area => {
                    if (shell.video) {
                        overlay.visible = false;
                        // The GPU encoder refuses anything under 128 real pixels a side:
                        // grow small boxes around their middle, kept on the screen.
                        const least = Math.ceil(132 / pxScale);
                        const w = Math.max(least, Math.round(area.width));
                        const h = Math.max(least, Math.round(area.height));
                        const x = Math.max(0, Math.min(overlay.width - w, Math.round(area.x + (area.width - w) / 2)));
                        const y = Math.max(0, Math.min(overlay.height - h, Math.round(area.y + (area.height - h) / 2)));
                        Quickshell.execDetached([Quickshell.env("YORHA_SELF"), "record", "-g",
                            (shell.target.x + x) + "," + (shell.target.y + y) + " " + w + "x" + h]);
                        shell.finish();
                        return;
                    }
                    // 2. cut the selection out of the frozen picture, in real pixels
                    shell.crop = [Math.round(area.width * pxScale) + "x" + Math.round(area.height * pxScale)
                                  + "+" + Math.round(area.x * pxScale) + "+" + Math.round(area.y * pxScale)];
                    overlay.visible = false;
                    save.running = true;
                }
            }
        }
    }

    Process {
        id: save
        command: ["sh", "-c", `
            dir="$HOME/Pictures/Screenshots"; mkdir -p "$dir"
            file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"
            im=$(command -v magick || command -v convert)
            "$im" "$1" -crop "$2" +repage "$file" && wl-copy < "$file" &&
                notify-send -a ss -i "$file" "Screenshot copied to clipboard" ||
                notify-send -a ss "Screenshot failed"
        `, "sh", shell.still].concat(shell.crop)
        onExited: shell.finish()
    }
}
