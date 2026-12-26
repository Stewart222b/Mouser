import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import "Theme.js" as Theme

ApplicationWindow {
    id: root
    visible: !launchHidden
    width: 1240
    height: 800
    minimumWidth: 1040
    minimumHeight: 620
    readonly property string versionLabel: "v" + appVersion
    title: backend.mouseConnected
           ? "Mouser " + versionLabel + " — " + backend.deviceDisplayName
           : "Mouser " + versionLabel

    property string appearanceMode: uiState.appearanceMode
    readonly property bool darkMode: appearanceMode === "dark"
                                    || (appearanceMode === "system"
                                        && uiState.systemDarkMode)
    readonly property var theme: Theme.palette(darkMode)
    readonly property string monoFontFamily: Qt.platform.os === "osx"
                                               ? "Menlo"
                                               : (Qt.platform.os === "windows"
                                                  ? "Consolas"
                                                  : "monospace")
    property var s: lm.strings
    property int currentPage: 0
    readonly property bool shortcutsBlocked: aboutDialog.visible
                                            || mousePageView.hasBlockingDialog
                                            || (ringPageLoader.item && ringPageLoader.item["hasBlockingDialog"])

    property var navModel: {
        var items = [
            { icon: "mouse-simple", tipKey: "ui.buttons", page: 0 },
            { icon: "sliders-horizontal", tipKey: "ui.pointer_scroll", page: 1 }
        ]
        if (backend.hapticSupported) {
            items.push({ icon: "vibration", tipKey: "nav.haptic_feedback", page: 2 })
        }
        if (backend.deviceHasActionsRing && backend.actionsRingActive) {
            items.push({ icon: "target", tipKey: "nav.actions_ring", page: 3 })
        }
        if (backend.g502.supported) {
            items.push({ icon: "lightning", tipKey: "light.title", page: 5 })
        }
        return items
    }

    function openPage(page) {
        if (root.currentPage === page)
            return
        root.currentPage = page
        root.contentItem.forceActiveFocus(Qt.OtherFocusReason)
    }

    color: theme.bg

    Material.theme: darkMode ? Material.Dark : Material.Light
    Material.accent: theme.accent
    Material.background: theme.bg
    Material.foreground: theme.textPrimary

    Canvas {
        anchors.fill: parent
        visible: root.darkMode
        onPaint: {
            const c=getContext("2d")
            c.clearRect(0,0,width,height)
            c.fillStyle="#31414a"
            for(let x=10;x<width;x+=19)
                for(let y=12;y<height;y+=19) c.fillRect(x,y,1,1)
        }
    }
    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 48
            color: root.theme.bg
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 28
                anchors.rightMargin: 24
                spacing: 16
                AppIcon { name:"mouse-simple"; Layout.preferredWidth:24; Layout.preferredHeight:26; iconColor:root.theme.accent }
                Text { text:"Mouser"; color:root.theme.textPrimary; font { family:"Segoe UI"; pixelSize:25; weight:Font.Black; italic:true } }
                Text { text:"/"; color:root.theme.textDim; font.pixelSize:23 }
                Text {
                    objectName:"sidebarDeviceName"
                    Layout.fillWidth:true
                    text:backend.mouseConnected ? backend.deviceDisplayName : root.s["device.mouse"]
                    elide:Text.ElideRight
                    color:root.theme.textPrimary
                    font { family:uiState.fontFamily; pixelSize:18; weight:Font.DemiBold }
                }
                DeviceStatus {
                    objectName:"sidebarDeviceStatus"
                    connected:backend.mouseConnected
                    connectionType:backend.connectionType
                    batteryLevel:backend.batteryLevel
                    charging:backend.batteryCharging
                    theme:root.theme
                    s:root.s
                    fontFamily:uiState.fontFamily
                }
                SettingsButton {
                    objectName:"aboutNavigation"
                    text:root.s["nav.about"] + "  " + root.versionLabel
                    flat:true
                    enabled:!root.shortcutsBlocked
                    onClicked:aboutDialog.open()
                }
            }
            Rectangle { width:parent.width; height:1; anchors.bottom:parent.bottom; color:root.theme.border }
        }
        RowLayout {
            Layout.alignment:Qt.AlignHCenter
            spacing:2
            Repeater {
                model:root.navModel.concat([{page:4,tipKey:"ui.app_settings"}])
                AbstractButton {
                    id: tab
                    required property var modelData
                    readonly property bool selected: root.currentPage===modelData.page
                    readonly property var shortNames: ({"0":"按键配置","1":"滚轮","4":"设置","5":"灯光"})
                    text:lm.language==="zh_CN" && shortNames[modelData.page] ? shortNames[modelData.page] : root.s[modelData.tipKey]
                    enabled:!root.shortcutsBlocked
                    objectName:"navigation_"+modelData.page
                    implicitWidth:Math.min(168,(root.width-32)/(root.navModel.length+1))
                    implicitHeight:50
                    Accessible.role:Accessible.PageTab
                    onClicked:root.openPage(modelData.page)
                    contentItem:Text {
                        objectName:"navigationLabel_"+tab.modelData.page
                        text:tab.text
                        elide:Text.ElideRight
                        horizontalAlignment:Text.AlignHCenter
                        verticalAlignment:Text.AlignVCenter
                        color:tab.hovered || tab.visualFocus ? root.theme.accent : root.theme.textPrimary
                        font { family:uiState.fontFamily; pixelSize:17; bold:tab.selected }
                    }
                    background:Rectangle {
                        color:tab.hovered ? root.theme.bgCard : root.theme.bg
                        Rectangle {
                            anchors { bottom:parent.bottom; horizontalCenter:parent.horizontalCenter }
                            height:tab.selected ? 4 : 1
                            width:tab.selected ? parent.width*0.78 : parent.width
                            color:tab.selected || tab.visualFocus ? root.theme.accent : root.theme.border
                            Behavior on width { NumberAnimation { duration:150 } }
                        }
                    }
                }
            }
        }
        StackLayout {
            id: contentStack
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: root.currentPage
            onCurrentIndexChanged: pageFade.restart()
            NumberAnimation { id:pageFade; target:contentStack; property:"opacity"; from:0.62; to:1; duration:135 }
            MousePage { id: mousePageView }
            Loader { active: root.currentPage === 1 || item; source: "ScrollPage.qml" }
            Loader { active: (root.currentPage === 2 || item) && backend.hapticSupported; source: "HapticPage.qml" }
            Loader { id: ringPageLoader; active: (root.currentPage === 3 || item) && backend.deviceHasActionsRing && backend.actionsRingActive; source: "ActionsRingConfig.qml" }
            Loader {
                active: root.currentPage === 4 || item
                sourceComponent: Component { ScrollPage { applicationSettings: true } }
            }
            Loader { active: (root.currentPage === 5 || item) && backend.g502.supported; source: "LightingPage.qml" }
        }
    }

    Dialog {
        id: aboutDialog
        parent: Overlay.overlay
        modal: true
        focus: true
        title: ""
        width: 500
        height: 430
        x: Math.round((parent.width - width) / 2)
        y: Math.round((parent.height - height) / 2)
        padding: 0

        background: Rectangle {
            radius: 24
            color: theme.bgElevated
            border.width: 1
            border.color: theme.border
        }

        contentItem: Item {
            width: aboutDialog.width
            height: aboutDialog.height

            Item {
                id: aboutHeader
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.topMargin: 16
                anchors.leftMargin: 24
                anchors.rightMargin: 24
                height: 44

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12

                    Rectangle {
                        width: 36
                        height: 36
                        radius: 12
                        color: root.theme.accentDim

                        AppIcon {
                            anchors.centerIn: parent
                            width: 18
                            height: 18
                            name: "info"
                            iconColor: root.theme.accent
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3

                        Text {
                            text: lm.strings["about.title"] || "About Mouser"
                            font { family: uiState.fontFamily; pixelSize: 17; bold: true }
                            color: theme.textPrimary
                        }

                        Text {
                            text: lm.strings["about.subtitle"] || ""
                            font { family: uiState.fontFamily; pixelSize: 11 }
                            color: theme.textSecondary
                        }
                    }
                }

                Rectangle {
                    width: 34
                    height: 34
                    radius: 12
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    color: closeAboutMouse.containsMouse
                           ? Qt.rgba(1, 1, 1, uiState.darkMode ? 0.08 : 0.65)
                           : "transparent"

                    Accessible.role: Accessible.Button
                    Accessible.name: s["dialog.close"]
                    Accessible.onPressAction: aboutDialog.close()

                    AppIcon {
                        anchors.centerIn: parent
                        width: 14
                        height: 14
                        name: "x"
                        iconColor: theme.textSecondary
                    }

                    MouseArea {
                        id: closeAboutMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: aboutDialog.close()
                    }
                }
            }

            Column {
                anchors {
                    top: aboutHeader.bottom
                    topMargin: 20
                    left: parent.left
                    right: parent.right
                    leftMargin: 24
                    rightMargin: 24
                }
                spacing: 14

                Rectangle {
                    width: parent.width
                    height: versionHero.implicitHeight + 24
                    radius: 20
                    color: root.theme.accentDim
                    border.width: 1
                    border.color: Qt.rgba(0, 0, 0, root.darkMode ? 0.0 : 0.04)

                    Column {
                        id: versionHero
                        anchors.fill: parent
                        anchors.margins: 18
                        spacing: 10

                        Text {
                            text: lm.strings["about.version"] || "Version"
                            font { family: uiState.fontFamily; pixelSize: 11; bold: true }
                            color: root.theme.textSecondary
                        }

                        Row {
                            spacing: 10

                            Text {
                                text: root.versionLabel
                                font { family: uiState.fontFamily; pixelSize: 28; bold: true }
                                color: root.theme.textPrimary
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                radius: 999
                                color: Qt.rgba(1, 1, 1, root.darkMode ? 0.08 : 0.6)
                                border.width: 1
                                border.color: Qt.rgba(1, 1, 1, root.darkMode ? 0.05 : 0.18)
                                width: buildModeChipLabel.implicitWidth + 22
                                height: 30

                                Text {
                                    id: buildModeChipLabel
                                    anchors.centerIn: parent
                                    text: (lm.strings, lm.trStatus(appBuildMode))
                                    font { family: uiState.fontFamily; pixelSize: 11; bold: true }
                                    color: root.theme.textPrimary
                                }
                            }
                        }

                        Text {
                            text: (lm.strings["about.commit"] || "Commit") + ": " + appCommit
                            font { family: root.monoFontFamily; pixelSize: 12 }
                            color: root.theme.textSecondary
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: metadataColumn.implicitHeight + 2
                    radius: 18
                    color: theme.bgSubtle
                    border.width: 1
                    border.color: theme.border

                    Column {
                        id: metadataColumn
                        anchors.fill: parent
                        spacing: 0

                        Item {
                            width: parent.width
                            height: 64

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 18
                                anchors.verticalCenter: parent.verticalCenter
                                width: 92
                                text: lm.strings["about.build_mode"] || "Build mode"
                                font { family: uiState.fontFamily; pixelSize: 11; bold: true }
                                color: theme.textSecondary
                            }

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 126
                                anchors.right: parent.right
                                anchors.rightMargin: 18
                                anchors.verticalCenter: parent.verticalCenter
                                text: (lm.strings, lm.trStatus(appBuildMode))
                                font { family: uiState.fontFamily; pixelSize: 14 }
                                color: theme.textPrimary
                            }
                        }

                        Rectangle {
                            width: parent.width - 36
                            height: 1
                            x: 18
                            color: theme.border
                            opacity: 0.9
                        }

                        Item {
                            width: parent.width
                            height: 64

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 18
                                anchors.verticalCenter: parent.verticalCenter
                                width: 92
                                text: lm.strings["about.commit"] || "Commit"
                                font { family: uiState.fontFamily; pixelSize: 11; bold: true }
                                color: theme.textSecondary
                            }

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 126
                                anchors.right: parent.right
                                anchors.rightMargin: 18
                                anchors.verticalCenter: parent.verticalCenter
                                text: appCommit
                                font { family: root.monoFontFamily; pixelSize: 13 }
                                color: theme.textPrimary
                            }
                        }

                        Rectangle {
                            width: parent.width - 36
                            height: 1
                            x: 18
                            color: theme.border
                            opacity: 0.9
                        }

                        Item {
                            width: parent.width
                            height: launchPathValue.implicitHeight + 34

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 18
                                anchors.top: parent.top
                                anchors.topMargin: 18
                                width: 92
                                text: lm.strings["about.launch_path"] || "Launch path"
                                font { family: uiState.fontFamily; pixelSize: 11; bold: true }
                                color: theme.textSecondary
                            }

                            Text {
                                id: launchPathValue
                                anchors.left: parent.left
                                anchors.leftMargin: 126
                                anchors.right: parent.right
                                anchors.rightMargin: 18
                                anchors.top: parent.top
                                anchors.topMargin: 18
                                text: appLaunchPath
                                wrapMode: Text.WrapAnywhere
                                font { family: root.monoFontFamily; pixelSize: 12 }
                                color: theme.textPrimary
                            }
                        }
                    }
                }
            }

        }
    }

    Rectangle {
        id: toast
        anchors {
            bottom: parent.bottom
            horizontalCenter: parent.horizontalCenter
            bottomMargin: 24
        }
        width: toastText.implicitWidth + 32
        height: 38
        radius: 19
        color: root.theme.accent
        opacity: 0
        visible: opacity > 0

        Text {
            id: toastText
            anchors.centerIn: parent
            font {
                family: uiState.fontFamily
                pixelSize: 12
                bold: true
            }
            color: root.theme.bgSidebar
        }

        Behavior on opacity { NumberAnimation { duration: 200 } }

        function show(msg) {
            toastText.text = msg
            toast.opacity = 1
            toastTimer.restart()
        }

        Timer {
            id: toastTimer
            interval: 2000
            onTriggered: toast.opacity = 0
        }
    }

    // Hide-to-tray: every "close window" idiom on every supported platform routes through
    // dismiss() so the engine and tray icon keep running. macOS LSUIElement bundles depend
    // on this because the Dock close button never terminates the process; Linux and Windows
    // tray builds inherit the same behavior for consistency.
    function dismiss() {
        if (!root.visible) {
            return
        }
        root.hide()
    }

    onClosing: function(close) {
        close.accepted = false
        root.dismiss()
    }

    // LSUIElement apps have no platform menu bar binding StandardKey.Close to Cmd-W, and
    // Ctrl/Cmd+M mirrors the OS "minimize" idiom. Keep these scoped to the main window
    // and disable them while any blocking dialog / shortcut-capture overlay is open so
    // typing flows cannot get swallowed by a global hide-to-tray shortcut.
    Shortcut {
        // On macos StandardKey.Close is Cmd-W, Cmd-F4 and Close.
        // For multiple shortcuts, sequences needs to be an array.
        sequences: [StandardKey.Close]
        context: Qt.WindowShortcut
        enabled: root.visible && !root.shortcutsBlocked
        onActivated: root.dismiss()
    }

    Shortcut {
        sequence: "Ctrl+M"
        context: Qt.WindowShortcut
        enabled: root.visible && !root.shortcutsBlocked
        onActivated: root.dismiss()
    }

    // Keep Esc on the same main-window path; blocking dialogs and the key-capture overlay
    // own Escape while open, so dismiss() only runs when the real shell is frontmost.
    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: root.visible && !root.shortcutsBlocked
        onActivated: root.dismiss()
    }

    Connections {
        target: backend
        function onStatusMessage(msg) { toast.show(lm.trStatus(msg)) }
    }
}
