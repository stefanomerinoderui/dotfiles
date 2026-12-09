pragma Singleton
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

// Relaciona los reproductores MPRIS entre sí y con el audio que emite cada app
Singleton {
    id: root

    readonly property var outputStreams: Pipewire.nodes.values.filter(node => node.type === PwNodeType.AudioOutStream)

    function fromExtension(player: MprisPlayer): bool {
        return player.dbusName.includes("plasma-browser-integration");
    }

    // Con la extensión Plasma Browser Integration, el navegador publica lo mismo
    // dos veces: queda la de la extensión, que trae carátula, artista y duración.
    // Además, la extensión se registra con dos nombres ("...-integration" y
    // "...-integration-PID"): se descarta el que no lleva PID
    function isDuplicate(player: MprisPlayer): bool {
        if (fromExtension(player))
            return Mpris.players.values.some(other => other.dbusName.startsWith(player.dbusName + "-"));
        return Mpris.players.values.some(other => fromExtension(other) && isSameTrack(player, other));
    }

    // La extensión se presenta como "Mozilla Firefox" también en LibreWolf:
    // el nombre real lo tiene el reproductor propio del navegador
    function identityOf(player: MprisPlayer): string {
        const twin = fromExtension(player) ? Mpris.players.values.find(other => !fromExtension(other) && isSameTrack(other, player)) : null;
        return (twin ?? player).identity;
    }

    // El PID no sirve para emparejar: en Flatpak es el del servicio puente
    function isSameTrack(player, extension) {
        if (extension.trackTitle !== "" && player.trackTitle.includes(extension.trackTitle))
            return true;
        const url = player.metadata["xesam:url"] ?? "";
        const fullUrl = extension.metadata["xesam:url"] ?? "";
        if (url !== "" && url === fullUrl)
            return true;
        // Una web app puede publicar solo el nombre y la portada del sitio
        const sameLength = player.lengthSupported && extension.lengthSupported && Math.abs(player.length - extension.length) < 1;
        const sameSource = url !== "" ? fullUrl.startsWith(url) : player.identity === extension.identity;
        return sameLength && sameSource;
    }

    function appOf(node) {
        return (node.properties["application.name"] ?? "").toLowerCase();
    }

    function find(player: MprisPlayer): PwNode {
        if (!player)
            return null;
        // El stream lleva el título de la pestaña ("(3) Tema - YouTube") y el
        // reproductor puede publicar solo el de la pista ("Tema")
        const title = player.trackTitle;
        const named = outputStreams.find(node => appOf(node) !== "" && title !== "" && (node.properties["media.name"] ?? "").includes(title));
        if (named)
            return named;
        const identity = identityOf(player).toLowerCase();
        const ofApp = outputStreams.filter(node => appOf(node) !== "" && identity.includes(appOf(node)));
        return ofApp.find(node => isSounding(node) === player.isPlaying) ?? ofApp[0] ?? null;
    }

    // Audio de apps con reproductor que ningún reproductor representa
    function extras(players: var): var {
        const claimed = players.map(player => find(player));
        const identities = players.map(player => identityOf(player).toLowerCase());
        return outputStreams.filter(node => appOf(node) !== "" && !claimed.includes(node) && identities.some(identity => identity.includes(appOf(node))));
    }

    function isSounding(node: PwNode): bool {
        return node.properties["pulse.corked"] !== "true";
    }

    PwObjectTracker {
        objects: root.outputStreams
    }
}
