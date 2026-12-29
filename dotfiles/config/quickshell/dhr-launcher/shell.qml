//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.modules.launcher

// Standalone host for the trie launcher. Run it next to Noctalia:
//   qs -c dhr-launcher
// then toggle it with:
//   qs -c dhr-launcher ipc call launcherWindow toggle
ShellRoot {
    PanelWindow {
        id: win

        // Only exists while the launcher is up (or playing out).
        visible: launcher.isOpen
        color: "transparent"

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore

        WlrLayershell.namespace: "dhr-launcher"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: launcher.isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        LauncherWindow {
            id: launcher
        }
    }

    IpcHandler {
        target: "launcherWindow"

        function toggle(): void { launcher.toggle(); }
        function open(): void { launcher.open(); }
        function close(): void { launcher.close(); }
    }
}
