import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

Column {
    id: group
    property string title: ""
    property string description: ""
    property var state: ({})
    property bool customAnimation: false
    property bool dirty: false
    property bool initialized: false
    signal editing()
    property string mode: "keep"
    property var s: lm.strings
    readonly property var theme: Theme.palette(uiState.darkMode)
    readonly property bool needsColor: mode === "static" || mode === "breathe"
    readonly property bool animated: mode === "cycle" || mode === "breathe"
    readonly property bool valid: !needsColor || /^#[0-9a-fA-F]{6}$/.test(colorInput.text)
    readonly property var modes: ["keep", "off", "static", "breathe", "cycle"]
    readonly property var choices: [s["light.keep"], s["light.off"], s["light.static"], s["light.breathe"], s["light.cycle"]]
    spacing: 0

    function load() {
        if (!initialized) return
        mode = customAnimation ? "keep" : (state.mode || "keep")
        effectChoice.currentIndex = Math.max(0, modes.indexOf(mode))
        colorInput.text = state.color || "#66AAFF"
        periodInput.value = Math.max(1, Math.min(20, Math.round((state.periodMs || 5000) / 1000)))
    }
    function reset() { dirty = false; load() }
    function draft() { return {mode: mode, color: colorInput.text, periodMs: periodInput.value * 1000} }
    onStateChanged: if (!dirty) load()
    onCustomAnimationChanged: if (!dirty) load()
    Component.onCompleted: { initialized = true; load() }

    SettingRow {
        width: parent.width
        label: group.title
        description: group.customAnimation ? s["light.custom_active"] : group.description
        SettingsComboBox {
            id: effectChoice
            objectName: group.objectName + "Effect"
            Layout.preferredWidth: 220
            model: group.choices
            Accessible.name: group.title + " " + s["light.effect"]
            onActivated: function(index) {
                group.mode = group.modes[index]
                group.dirty = group.mode !== "keep"
                group.editing()
            }
        }
    }
    SettingRow {
        width: parent.width
        visible: group.needsColor
        label: s["light.color"]
        Rectangle {
            width: 24; height: 24; radius: 4
            color: group.valid ? colorInput.text : "transparent"
            border.width: 1; border.color: group.theme.border
        }
        TextField {
            id: colorInput
            objectName: group.objectName + "Color"
            Layout.preferredWidth: 150
            maximumLength: 7
            Layout.preferredHeight: 36
            Accessible.name: group.title + " " + s["light.color"]
            onTextEdited: { group.dirty = true; group.editing() }
        }
    }
    SettingRow {
        width: parent.width
        visible: group.animated
        label: s["light.period"]
        Slider {
            Layout.preferredWidth: 96
            from: 1; to: 20; stepSize: 1
            value: periodInput.value
            Accessible.name: group.title + " " + s["light.period"]
            onMoved: {
                periodInput.value = Math.round(value)
                group.dirty = true
                group.editing()
            }
        }
        SettingsSpinBox {
            id: periodInput
            objectName: group.objectName + "Period"
            from: 1; to: 20; value: 5
            Layout.preferredWidth: 116
            Accessible.name: group.title + " " + s["light.period"]
            onValueModified: { group.dirty = true; group.editing() }
        }
    }
}
