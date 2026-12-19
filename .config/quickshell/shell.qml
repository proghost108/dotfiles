import Quickshell

ShellRoot {
    Variants {
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        OsdOverlay {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        DesktopClock {
            required property var modelData
            screen: modelData
        }
    }

    LockWindow {}
    LauncherOverlay {}
    ClipboardOverlay {}
    PowerOverlay {}
    WallpaperOverlay {}
}
