import QtQuick
import Quickshell.Services.Pipewire
import qs.components
import qs.services

// Reemplaza el módulo CFFI wb_cffi_audio_sinks
Pill {
    id: root

    // Solo los sinks configurados que existen en el sistema
    readonly property var sinks: Settings.sinks.map(sink => ({
                label: sink.label,
                node: Pipewire.nodes.values.find(node => node.name === sink.name) ?? null
            })).filter(sink => sink.node !== null)
    readonly property var barSink: sinks.find(sink => sink.label === Settings.barSink) ?? sinks[0] ?? null
    readonly property var audio: barSink?.node.audio ?? null

    visible: barSink !== null
    framed: false
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            popup.visible = !popup.visible;
        else if (audio)
            audio.muted = !audio.muted;
    }
    onScrolled: direction => {
        if (audio)
            audio.volume = Math.max(0, Math.min(1, audio.volume + direction * 0.05));
    }

    PwObjectTracker {
        objects: root.sinks.map(sink => sink.node)
    }

    BarText {
        height: parent.height
        color: root.audio?.muted ? Theme.surface : Theme.blue
        text: `${root.audio?.muted ? "\u{1f507}" : "\u{1f50a}"} ${root.barSink?.label ?? ""} ${Math.round((root.audio?.volume ?? 0) * 100)}%`
    }

    Popup {
        id: popup
        target: root
        padding: 12
        grabFocus: true

        ListView {
            width: 280
            height: Math.min(count, Settings.visibleSinks) * 56
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: popup.visible ? root.sinks : []

            delegate: SinkSlider {
                required property var modelData

                width: ListView.view.width
                label: modelData.label
                node: modelData.node
            }
        }
    }
}
