pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Duración y posición de cada reproductor. Los navegadores a veces publican la
// duración unos segundos y la retiran: se recuerda mientras la pista sea la misma
// y la posición se estima con el reloj.
// También registra cuándo cambió cada uno (pausa, reanudación o pista)
Singleton {
    id: root

    property var states: ({})
    property int revision: 0
    property var changes: ({})

    // {length, position} en segundos, o null si la app nunca informó la duración
    function of(player: MprisPlayer): var {
        revision;
        return player ? states[player.dbusName] ?? null : null;
    }

    // Momento (ms) del último cambio de un reproductor o stream; 0 si no se observó
    function changedAt(source: var): real {
        revision;
        return changes[keyOf(source)]?.at ?? 0;
    }

    function keyOf(source) {
        return source.dbusName ?? `stream ${source.id}`;
    }

    function seek(player: MprisPlayer, seconds: real): void {
        const state = states[player.dbusName];
        if (!state || !player.canSeek)
            return;
        if (reportsTimeline(player))
            player.position = seconds;
        else
            player.seek(seconds - state.position);
        states[player.dbusName] = Object.assign({}, state, {
            position: seconds,
            at: Date.now()
        });
        revision++;
    }

    function reportsTimeline(player) {
        return player.positionSupported && player.lengthSupported && player.length > 0;
    }

    function trackOf(player) {
        return player.metadata["xesam:url"] || player.trackTitle;
    }

    function observe(signature, previous) {
        return previous?.signature === signature ? previous : {
            signature: signature,
            at: Date.now()
        };
    }

    function sample(player, previous) {
        const track = trackOf(player);
        const now = Date.now();
        const base = {
            track: track,
            at: now,
            playing: player.isPlaying
        };
        if (reportsTimeline(player))
            return Object.assign(base, {
                length: player.length,
                position: player.position
            });
        if (!previous || previous.track !== track)
            return null;
        const elapsed = previous.playing ? (now - previous.at) / 1000 * player.rate : 0;
        return Object.assign(base, {
            length: previous.length,
            position: Math.min(previous.length, previous.position + elapsed)
        });
    }

    Timer {
        interval: 500
        running: Mpris.players.values.length > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const next = {};
            const seen = {};
            for (const player of Mpris.players.values) {
                const state = root.sample(player, root.states[player.dbusName]);
                if (state)
                    next[player.dbusName] = state;
                seen[player.dbusName] = root.observe(`${player.isPlaying} ${root.trackOf(player)}`, root.changes[player.dbusName]);
            }
            for (const node of MediaStreams.outputStreams) {
                const key = root.keyOf(node);
                seen[key] = root.observe(String(MediaStreams.isSounding(node)), root.changes[key]);
            }
            root.changes = seen;
            root.states = next;
            root.revision++;
        }
    }
}
