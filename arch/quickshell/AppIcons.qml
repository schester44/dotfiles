pragma Singleton
// App glyphs for the workspace indicators, drawn with sketchybar-app-font.
// The app name -> glyph table is sketchybar's own, so both bars stay in sync.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string font: "sketchybar-app-font"
    property var glyphs: ({})

    // Window classes whose app goes by another name in the table (lowercase)
    readonly property var aliases: ({
        "org.gnome.nautilus": "finder"
    })

    function glyph(appId) {
        const id = (appId ?? "").toLowerCase();
        if (id) {
            const entry = DesktopEntries.heuristicLookup(appId);
            // The last part of a reverse-DNS class is often the app's name
            const names = [root.aliases[id], id, entry?.name.toLowerCase(), id.split(".").pop()];
            for (const name of names)
                if (name && root.glyphs[name])
                    return root.glyphs[name];
        }
        return root.glyphs["default"] ?? "";
    }

    FileView {
        path: Quickshell.env("HOME") + "/.dotfiles/macos/sketchybar/config/icons.lua"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const table = {};
            const source = text();
            const pattern = /\["(.+?)"\]\s*=\s*"(:.+?:)"/g;
            let m;
            while ((m = pattern.exec(source)) !== null)
                table[m[1].toLowerCase()] = m[2];
            root.glyphs = table;
        }
    }
}
