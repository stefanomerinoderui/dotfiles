pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Íconos de la bandeja fijados en la barra; se guardan entre reinicios
Singleton {
    id: root

    // Las apps Electron/Chromium usan ids genéricos (chrome_status_icon_N)
    // que cambian entre arranques: se identifican por su título
    function keyFor(item) {
        if (item.id.startsWith("chrome_status_icon"))
            return item.tooltipTitle || item.title || item.id;
        return item.id;
    }

    function isPinned(item) {
        return adapter.pinned.includes(keyFor(item));
    }

    // Posición en el orden elegido por el usuario; mayor que cualquiera si no está fijado
    function indexOf(item) {
        return adapter.pinned.indexOf(keyFor(item));
    }

    // Deja `item` en el lugar que ocupa `target`
    function move(item, target) {
        const key = keyFor(item);
        const rest = adapter.pinned.filter(other => other !== key);
        rest.splice(rest.indexOf(keyFor(target)) + (indexOf(item) < indexOf(target) ? 1 : 0), 0, key);
        adapter.pinned = rest;
        file.writeAdapter();
    }

    function toggle(item) {
        const key = keyFor(item);
        adapter.pinned = isPinned(item) ? adapter.pinned.filter(other => other !== key) : [...adapter.pinned, key];
        file.writeAdapter();
    }

    FileView {
        id: file
        path: Quickshell.statePath("tray.json")
        blockLoading: true
        // El error se informa en onLoadFailed
        printErrors: false
        onLoadFailed: error => {
            // El archivo no existe hasta que se fija el primer ícono
            if (error !== FileViewError.FileNotFound)
                console.warn("No se pudo leer", path, FileViewError.toString(error));
        }
        onSaveFailed: error => console.warn("No se pudo guardar", path, FileViewError.toString(error))

        JsonAdapter {
            id: adapter
            property list<string> pinned: []
        }
    }
}
