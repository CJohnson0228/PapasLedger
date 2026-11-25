import QtQuick
import QtQuick.Effects
import MainApp

// Translucent, background-blurred card (Web: components/global/Card.tsx —
// bg-card/30 + backdrop-blur-md + rounded-lg + border-subtle). `backdrop` must be a sibling
// filling the same parent, so this card's x/y are also its coordinates in it.
Item {
    id: root
    property Item backdrop
    property real blurRadius: 64
    default property alias content: inner.data
    property int padding: 12
    readonly property int radius: Theme.radiusLg

    // Blur the whole backdrop, positioned so the part under the card lines up,
    // and keep only the card's rounded rect of it.
    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
        }
        MultiEffect {
            x: -root.x
            y: -root.y
            width: root.backdrop ? root.backdrop.width : 0
            height: root.backdrop ? root.backdrop.height : 0
            source: root.backdrop
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1.0
            blurMax: root.blurRadius
        }
    }
    Rectangle {
        id: mask
        anchors.fill: parent
        radius: root.radius
        layer.enabled: true
        visible: false
    }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: Theme.alpha(Theme.card, 0.3)
        border.color: Theme.border
        border.width: 1
    }
    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: root.padding
    }
}
