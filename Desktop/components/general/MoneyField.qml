import QtQuick
import MainApp

// Dollar input that only accepts a money amount (2 decimals).
AppTextField {
    property bool allowNegative: false
    readonly property real amount: Number(text || 0)
    leftPadding: 26
    placeholderText: "0.00"
    inputMethodHints: Qt.ImhFormattedNumbersOnly
    font.features: ({ "tnum": 1 })
    validator: RegularExpressionValidator {
        regularExpression: allowNegative ? /^-?\d{0,10}(\.\d{0,2})?$/ : /^\d{0,10}(\.\d{0,2})?$/
    }
    Text {
        text: "$"; color: Theme.foregroundSubtle
        font: parent.font
        anchors.verticalCenter: parent.verticalCenter
        x: 12
    }
}
