pragma ComponentBehavior: Bound
import QtQuick
import QtQml.Models

Instantiator {
    model: [
        "clarity-city/ClarityCity-Regular.ttf",
        "clarity-city/ClarityCity-RegularItalic.ttf",
        "clarity-city/ClarityCity-Medium.ttf",
        "clarity-city/ClarityCity-SemiBold.ttf",
        "clarity-city/ClarityCity-Bold.ttf",
        "clarity-city/ClarityCity-ExtraBold.ttf",
        "bebas-neue/BebasNeue-Regular.ttf"
    ]
    delegate: FontLoader {
        required property string modelData
        source: Qt.resolvedUrl("fonts/" + modelData)
    }
}
