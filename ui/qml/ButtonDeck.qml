import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: deck
    required property var editor
    required property Component actionDelegate
    readonly property var theme: editor.theme
    readonly property var device: backend.g502
    readonly property bool zh: lm.language==="zh_CN"
    readonly property bool side: editor.deviceViewIndex===1
    readonly property var view: editor.currentDeviceView
    readonly property string key: editor.isOnboardOnlyButton && (editor.onboardButtonFor(editor.selectedButton).view==="side")===side ? editor.selectedButton : (side ? "xbutton2" : "g502_dpi_up")
    readonly property bool writable: device.supported && !device.busy && !!device.state.writable
    readonly property var codes: ({"g502_dpi_up":"G8","g502_dpi_down":"G7","g502_profile":"G9","xbutton1":"G4","xbutton2":"G5","middle":zh?"中键":"M3","g502_dpi_shift":"DPI","hscroll_left":"◀","hscroll_right":"▶"})
    function action(k) {
        const row=editor.onboardButtonFor(k)
        const choice=device.actions[editor.onboardActionIndexFor(k)]
        return (lm.strings, editor.onboardDisplayText(k,editor.hasOnboardDraft(k) && choice ? choice.label : row ? row.actionLabel : ""))
    }
    function pick(k) {
        if(editor.selectedButton!==k) editor.selectButton(k)
    }
    RowLayout {
        id: status
        anchors { left:parent.left; right:parent.right; top:parent.top; margins:16 }
        spacing:12
        Text {
            Layout.fillWidth:true
            text:device.busy ? lm.strings["mouse.onboard_reading"] : device.error ? lm.trStatus(device.error) :
                 device.message ? lm.trStatus(device.message) : !device.state.writable ? lm.strings["mouse.onboard_readonly"] : lm.strings["mouse.onboard_scope"]
            color:device.error ? deck.theme.danger : deck.theme.textSecondary
            font.pixelSize:13
            wrapMode:Text.WordWrap
            maximumLineCount:3
            elide:Text.ElideRight
        }
        SettingsButton { text:lm.strings["mouse.onboard_refresh"]; enabled:!deck.device.busy; onClicked:deck.device.refresh() }
        SettingsButton { text:deck.zh?"高级编辑":"Advanced"; onClicked:deck.editor.advanced=true }
    }
    Item {
        id: stage
        anchors { top:status.bottom; bottom:views.top; left:parent.left; right:parent.right; margins:8 }
        readonly property real tagWidth: Math.min(246,width*0.215)
        Image {
            id: photo
            anchors.centerIn:parent
            width:Math.min(parent.width-2*stage.tagWidth-132,deck.side?760:510)
            height:parent.height
            source:deck.view.imageSource
            fillMode:Image.PreserveAspectFit
            mipmap:true
        }
        Repeater {
            model:deck.view.hotspots || []
            Item {
                id: link
                required property var modelData
                required property int index
                anchors.fill:parent
                readonly property string button: modelData.buttonKey
                readonly property bool leftSide:modelData.labelSide==="left"
                readonly property bool active:deck.key===button || tag.hovered || dot.hovered || tag.visualFocus
                readonly property color ink:active ? deck.theme.accent : deck.theme.textSecondary
                readonly property real px:(width-photo.paintedWidth)/2+modelData.normX*photo.paintedWidth
                readonly property real py:(height-photo.paintedHeight)/2+modelData.normY*photo.paintedHeight
                Canvas {
                    id: wire
                    anchors.fill:parent
                    property real endX:link.px
                    property real endY:link.py
                    property real startX:link.leftSide?tag.x+tag.width:tag.x
                    property real startY:tag.y+tag.height/2
                    property color ink:link.ink
                    onEndXChanged:requestPaint()
                    onEndYChanged:requestPaint()
                    onStartXChanged:requestPaint()
                    onStartYChanged:requestPaint()
                    onInkChanged:requestPaint()
                    onPaint:{
                        const c=getContext("2d")
                        c.clearRect(0,0,width,height)
                        c.beginPath(); c.moveTo(startX,startY)
                        c.lineTo(startX+(endX-startX)*0.38,startY); c.lineTo(endX,endY)
                        c.strokeStyle=ink; c.lineWidth=1.5; c.stroke()
                    }
                }
                AbstractButton {
                    id:dot
                    x:link.px-16; y:link.py-16; width:32; height:32
                    Accessible.name:tag.text
                    onClicked:deck.pick(link.button)
                    background:Rectangle {
                        radius:16
                        color:link.active?Qt.alpha(link.ink,0.22):"transparent"
                        Rectangle { anchors.centerIn:parent; width:10; height:10; radius:5; color:link.ink }
                    }
                }
                AbstractButton {
                    id: tag
                    objectName:"map_"+link.button
                    width:stage.tagWidth
                    height:Math.min(64,stage.height*0.18)
                    x:link.leftSide ? (stage.width-photo.width)/2-width-44 : (stage.width+photo.width)/2+44
                    y:stage.height*(deck.side?[0.72,0.32,0.63][link.index]:[0.18,0.46,0.24,0.55][link.index])-height/2
                    text:{
                        const label=deck.action(link.button)
                        if(deck.zh && label==="Ctrl+C") return "复制    Ctrl + C"
                        if(deck.zh && label==="Ctrl+V") return "粘贴    Ctrl + V"
                        return label
                    }
                    Accessible.name:deck.codes[link.button]+" "+text
                    onClicked:deck.pick(link.button)
                    background:EdgePanel {
                        stroke:link.ink; thickness:link.active?2:1
                        fillColor:link.active?deck.theme.accentDim:deck.theme.bg
                    }
                    contentItem:RowLayout {
                        spacing:12
                        Text { Layout.leftMargin:16; text:deck.codes[link.button] || ""; color:link.ink; font { pixelSize:18; bold:true } }
                        Rectangle { width:1; height:24; color:link.ink }
                        Text {
                            Layout.fillWidth:true
                            text:tag.text+(deck.editor.hasOnboardDraft(link.button)?" *":"")
                            color:deck.theme.textPrimary
                            elide:Text.ElideRight
                            font { family:uiState.fontFamily; pixelSize:15; weight:Font.DemiBold }
                        }
                        Text { Layout.rightMargin:14; text:"›"; font.pixelSize:20; color:link.ink }
                    }
                }
            }
        }
    }
    Row {
        id: views
        anchors { horizontalCenter:parent.horizontalCenter; bottom:bar.top; bottomMargin:12 }
        spacing:5
        Repeater {
            model: backend.deviceViews
            SettingsButton {
                required property int index
                required property var modelData
                width:96
                objectName:"view_"+index
                text:deck.zh ? (index===0?"俯视":"侧视") : modelData.label
                primary:deck.editor.deviceViewIndex===index
                onClicked:{
                    deck.editor.deviceViewIndex=index
                    deck.pick(index===0?"g502_dpi_up":"xbutton2")
                }
            }
        }
    }
    EdgePanel {
        id: bar
        anchors { left:parent.left; right:parent.right; bottom:parent.bottom; margins:18 }
        height:74
        stroke:deck.theme.border
        fillColor:deck.theme.bg
        RowLayout {
            anchors.fill:parent
            anchors.margins:16
            spacing:18
            Rectangle { width:4; height:28; color:deck.theme.accent }
            SettingsComboBox {
                Layout.preferredWidth:216
                model:deck.device.buttons.filter(b=>deck.editor.onboardButtonFor(b.key)!==null)
                textRole:"name"
                displayText:deck.codes[deck.key]+"   /   "+lm.trButton(deck.editor.onboardButtonFor(deck.key).name)
                delegate:ItemDelegate { width:ListView.view.width; text:lm.trButton(modelData.name) }
                onActivated:i=>deck.pick(model[i].key)
            }
            Text { text:deck.zh?"按键绑定":"Action"; color:deck.theme.textSecondary; font.pixelSize:14 }
            SettingsComboBox {
                Layout.fillWidth:true
                model:deck.device.actions
                enabled:deck.writable
                textRole:"label"
                currentIndex:deck.editor.onboardActionIndexFor(deck.key)
                delegate:deck.actionDelegate
                displayText:deck.action(deck.key)
                onActivated:i=>deck.editor.saveOnboardForKey(deck.key,model[i].id)
            }
            SettingsButton {
                objectName:"deckSave"
                primary:true
                Layout.preferredWidth:180
                text:deck.zh?"↓    写入板载":lm.strings["mouse.onboard_save"]
                enabled:deck.writable && deck.editor.hasOnboardDraft(deck.key)
                onClicked:deck.editor.commitOnboard(deck.key)
            }
        }
    }
}
