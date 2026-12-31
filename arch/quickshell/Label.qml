import QtQuick

Text {
    color: Theme.text
    font.family: Theme.sans
    font.pixelSize: 13
    font.weight: Font.Medium
    font.features: ({ "tnum": 1 })
    elide: Text.ElideRight
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
}
