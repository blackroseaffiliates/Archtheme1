import QtQuick

Image {
    property string symbol: ""
    source: symbol ? Qt.resolvedUrl("glass-icons/" + symbol + ".svg") : ""
    sourceSize.width: 22
    sourceSize.height: 22
    fillMode: Image.PreserveAspectFit
    smooth: true
}
