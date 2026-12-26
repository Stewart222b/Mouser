import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

Item {
    id: page
    readonly property var theme: Theme.palette(uiState.darkMode)
    property var s: lm.strings
    readonly property var controller: backend.g502
    readonly property var lighting: controller.state.lighting || ({})
    readonly property bool editable: controller.supported && !!controller.state.writable && !!lighting.supported && !controller.busy
    readonly property bool pending: normalGroup.dirty || idleGroup.dirty

    Connections {
        target: page.controller
        function onLightingSaved() { normalGroup.reset(); idleGroup.reset() }
        function onSupportedChanged() { normalGroup.reset(); idleGroup.reset() }
    }
    readonly property bool zh:lm.language==="zh_CN"
    property bool systemLighting:false
    function checkLighting() {
        systemLighting=Qt.platform.os==="windows" && controller.dynamicLightingEnabled()
    }
    onVisibleChanged:if(visible) checkLighting()
    Component.onCompleted:checkLighting()
    Connections {
        target:Qt.application
        function onStateChanged(){ if(page.visible) page.checkLighting() }
    }
    Item {
        width:parent.width*0.43
        anchors { top:parent.top; bottom:parent.bottom; margins:28 }
        LightPreview {
            anchors { fill:parent; bottomMargin:58; leftMargin:0 }
            group:idlePreview.checked?idleGroup:normalGroup
        }
        Row {
            anchors { horizontalCenter:parent.horizontalCenter; bottom:parent.bottom }
            spacing:6
            SettingsButton { text:page.s["light.normal"]; primary:!idlePreview.checked; onClicked:idlePreview.checked=false }
            SettingsButton { id:idlePreview; text:page.s["light.idle"]; onClicked:checked=true; primary:checked }
        }
    }
    ScrollView {
        id: pageScroll
        anchors.fill: parent
        anchors.leftMargin:page.width*0.43
        anchors.topMargin: Math.max(10, (page.height - 500) / 2)
        contentWidth: availableWidth
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        SettingsContent {
            id: settingsContent
            viewportWidth: pageScroll.availableWidth
            spacing: 0
            SettingsForm {
            SettingRow {
                width: parent.width
                label: page.controller.busy ? s["mouse.onboard_reading"] : s["light.device_status"]
                description: page.controller.error !== "" ? (lm.strings, lm.trStatus(page.controller.error))
                    : page.controller.message !== "" ? (lm.strings, lm.trStatus(page.controller.message))
                    : !page.controller.state.writable ? s["mouse.onboard_readonly"] : s["light.ready"]
                SettingsButton {
                    text: page.zh ? "刷新" : s["mouse.onboard_refresh"]
                    flat:true
                    enabled: page.controller.supported && !page.controller.busy
                    onClicked: page.controller.refresh()
                }
            }
            Item { width:1; height:12 }
            LightingGroup {
                id: normalGroup
                onEditing: idlePreview.checked=false
                objectName: "normalLighting"
                width: parent.width
                enabled: page.editable
                title: s["light.normal"]
                description: s["light.normal_desc"]
                state: page.lighting.normal || ({})
                customAnimation: !!page.lighting.customAnimation
            }
            LightingGroup {
                id: idleGroup
                onEditing: idlePreview.checked=true
                objectName: "idleLighting"
                width: parent.width
                enabled: page.editable
                title: s["light.idle"]
                description: s["light.idle_desc"]
                state: page.lighting.idle || ({})
                customAnimation: !!page.lighting.customAnimation
            }
            Text {
                width: parent.width
                topPadding: 20
                bottomPadding: 12
                text: page.lighting.customAnimation ? s["light.animation_notice"] : page.zh ? "写入前自动备份，写入后读回校验。电量和 DPI 指示灯不受影响。" : s["light.save_hint"]
                wrapMode: Text.WordWrap
                color: page.theme.textSecondary
                font { family: uiState.fontFamily; pixelSize: 12 }
            }
            EdgePanel {
                visible:page.systemLighting
                width:parent.width
                height: Math.max(58, warning.implicitHeight+24)
                stroke:Qt.alpha(page.theme.warning,0.38)
                fillColor:Qt.alpha(page.theme.warning,0.045)
                RowLayout {
                    anchors.fill:parent; anchors.margins:12
                    Text {
                        id:warning
                        Layout.fillWidth:true
                        color:page.theme.warning
                        font.pixelSize:13
                        wrapMode:Text.WordWrap
                        text:page.zh?"Windows 动态照明已开启，可能覆盖板载灯效。":"Windows Dynamic Lighting may override onboard effects."
                    }
                    SettingsButton {
                        flat:true
                        text:page.zh?"系统设置 ↗":"Open settings ↗"
                        onClicked:Qt.openUrlExternally("ms-settings:personalization-lighting")
                    }
                }
            }
            Item { width:1; height:18 }
            RowLayout {
                width: parent.width
                spacing: 12
                Item { Layout.fillWidth: true }
                SettingsButton {
                    text: s["light.discard"]
                    flat: true
                    enabled: page.pending && !page.controller.busy
                    onClicked: { normalGroup.reset(); idleGroup.reset() }
                }
                SettingsButton {
                    objectName: "saveLighting"
                    primary:true
                    ToolTip.visible:hovered
                    ToolTip.text:page.s["light.scope"]
                    Layout.preferredWidth:178
                    text: page.zh ? "写入板载" : s["mouse.onboard_save"]
                    enabled: page.editable && page.pending && normalGroup.valid && idleGroup.valid
                    onClicked: {
                        var changes = {}
                        if (normalGroup.dirty && normalGroup.mode !== "keep") changes.normal = normalGroup.draft()
                        if (idleGroup.dirty && idleGroup.mode !== "keep") changes.idle = idleGroup.draft()
                        page.controller.saveLighting(changes)
                    }
                }

            }
            Item { width: 1; height: 28 }
            }
        }
    }
}
