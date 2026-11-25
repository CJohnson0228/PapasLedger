import QtQuick
import MainApp

Text {
    property real value: 0
    property bool colored: false
    property bool signed: false
    text: signed ? Fmt.moneySigned(value) : Fmt.money(value)
    color: colored ? (value < 0 ? Theme.red : value > 0 ? Theme.green : Theme.foregroundMuted) : Theme.foreground
    font.family: Theme.fontFamilySans
    font.pixelSize: Theme.textSm + 1
    font.features: ({ "tnum": 1 })
}
