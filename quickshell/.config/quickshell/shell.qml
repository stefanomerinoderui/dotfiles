//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import qs.services

ShellRoot {
    id: root

    property bool barVisible: true

    // qs ipc call bar toggle
    IpcHandler {
        target: "bar"

        function toggle(): void {
            root.barVisible = !root.barVisible;
        }
    }

    Variants {
        model: Quickshell.screens.filter(screen => Settings.outputs.includes(screen.name))

        Bar {
            visible: root.barVisible
        }
    }
}
