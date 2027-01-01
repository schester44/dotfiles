// Desktop bar and panels. See README.md.
//   qs ipc call panel toggle control|sound|bluetooth|network|night|llm|notifications|calendar
//   qs ipc call panel nth 1    (by position in the bar)
//   qs ipc call toggle night|dnd|llm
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

    NotifPopups {}

    IpcHandler {
        target: "toggle"
        function night(): void { Night.setOn(!Night.on); }
        function dnd(): void { Notifs.dnd = !Notifs.dnd; }
        function llm(): void { Llm.toggle(); }
    }

    IpcHandler {
        target: "panel"

        function toggle(name: string): void {
            const mon = Hyprland.focusedMonitor;
            Ui.toggle(name, mon ? mon.name : Quickshell.screens[0].name);
        }

        // By position in the bar, from 1
        function nth(n: int): void {
            const mon = Hyprland.focusedMonitor;
            const screen = mon ? mon.name : Quickshell.screens[0].name;
            Ui.toggle(Ui.nth(screen, n), screen);
        }

        function close(): void {
            Ui.close();
        }
    }
}
