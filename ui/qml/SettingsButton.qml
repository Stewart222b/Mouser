import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

Button {
    id: control
    readonly property var theme: Theme.palette(uiState.darkMode)
    property bool primary: false
    palette.buttonText: primary && enabled ? theme.bg : theme.textPrimary
    implicitHeight: Theme.controlHeight
    Layout.minimumHeight: Theme.controlHeight
    Layout.maximumHeight: Theme.controlHeight
    topInset: 0
    bottomInset: 0
    leftPadding: 12
    rightPadding: 12
    topPadding: 0
    bottomPadding: 0
    font { family: uiState.fontFamily; pixelSize: 13 }
    contentItem: Text {
        text:control.text
        font:control.font
        color:!control.enabled ? control.theme.textDim : control.primary ? control.theme.bg : control.theme.textPrimary
        verticalAlignment:Text.AlignVCenter
        horizontalAlignment:Text.AlignHCenter
        elide:Text.ElideRight
    }
    background: EdgePanel {
        cut: 7
        fillColor: control.primary && control.enabled ? (control.hovered ? control.theme.accentHover : control.theme.accent) : control.down || control.checked ? control.theme.accentDim
             : control.hovered ? control.theme.bgCardHover
             : control.flat ? "transparent" : control.theme.bgSubtle
        thickness: control.visualFocus ? 2 : control.flat ? 0 : 1
        stroke: control.visualFocus || control.hovered ? control.theme.accent : control.theme.border
    }
}
