pragma Singleton
import Quickshell
import Quickshell.Io

// Estado de swaync (el demonio de notificaciones sigue siendo swaync)
Singleton {
    id: root

    property string status: "none"

    Process {
        running: true
        command: ["swaync-client", "-swb"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    root.status = JSON.parse(line).alt;
                } catch (error) {
                    console.warn("swaync-client: salida inválida:", line, error);
                }
            }
        }
        onExited: code => console.warn("swaync-client terminó con código", code)
    }
}
