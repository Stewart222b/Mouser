import QtQuick
import "Theme.js" as Theme

Item {
    id: section
    property string title: ""
    default property alias settingData: body.data
    readonly property var theme: Theme.palette(uiState.darkMode)
    implicitHeight: heading.implicitHeight + body.implicitHeight + 46
    EdgePanel {
        anchors.fill:parent
        anchors.topMargin:10
        stroke:section.theme.border
        fillColor:section.theme.bg
    }
    Rectangle { x:18; y:26; width:3; height:18; color:section.theme.accent }
    Text {
        id: heading
        x:32
        y: 24
        width: parent.width-48
        text: section.title
        font { family: uiState.fontFamily; pixelSize: 16; weight: Font.DemiBold }
        color: section.theme.textPrimary
        wrapMode: Text.WordWrap
    }
    Column {
        id: body
        x:20; width: parent.width-40
        y: heading.y + heading.implicitHeight + 10
    }
}
