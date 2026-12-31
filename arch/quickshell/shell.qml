// Desktop bar and panels. See README.md.
//   qs ipc call panel toggle sound|bluetooth|network|calendar
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

ShellRoot {
    Variants {
        model: Quickshell.screens
        Bar {}
    }

    Variants {
        model: Quickshell.screens
        PanelHost {}
    }

    IpcHandler {
        target: "panel"

        function toggle(name: string): void {
            const mon = Hyprland.focusedMonitor;
            Ui.toggle(name, mon ? mon.name : Quickshell.screens[0].name);
        }

        function close(): void {
            Ui.close();
        }
    }
}
