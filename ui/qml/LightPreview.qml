import QtQuick

Item {
    id: preview
    required property var group
    readonly property url source: backend.g502.imageSource("top")
    readonly property string mode: group.mode
    readonly property bool lit: mode === "cycle" || ((mode === "static" || mode === "breathe") && group.valid)
    readonly property color tint: mode === "cycle" ? Qt.hsla(hue, 0.89, 0.56, 1)
                                                 : (lit ? group.draft().color : "black")
    property real hue: 0
    NumberAnimation on hue {
        running: preview.visible && preview.mode === "cycle"
        from: 0; to: 1; duration: preview.group.draft().periodMs
        loops: Animation.Infinite
    }

    Image {
        id: photo
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height * 1171 / 1973)
        height: width * 1973 / 1171
        source: preview.source
        smooth: true
        mipmap: true

        // Only the lower shell contains RGB lighting. Sample its actual diffusion
        // and highlights once, independently of window size and display scale.
        Item {
            width: 640
            height: 384
            y: photo.height * 0.55
            scale: photo.width / width
            transformOrigin: Item.TopLeft
            Canvas {
                id: diffuser
                anchors.fill: parent
                readonly property real ratio: Screen.devicePixelRatio
                property var mask: null
                property var sheen: null
                Component.onCompleted: loadImage(preview.source)
                onImageLoaded: requestPaint()
                onRatioChanged: requestPaint()
                onPaint: {
                    if (!isImageLoaded(preview.source)) return
                    const c = getContext("2d")
                    c.clearRect(0,0,width,height)
                    c.drawImage(preview.source, 0,1973*0.55,1171,1171*height/width,
                                0,0,width/ratio,height/ratio)
                    const base = c.getImageData(0,0,width,height)
                    const light = c.createImageData(width,height)
                    const shine = c.createImageData(width,height)
                    const a = base.data, b = light.data, d = shine.data
                    for (let i=0; i<a.length; i+=4) {
                        const blue = a[i+2]
                        const chroma = blue - Math.min(a[i], a[i+1])
                        const intensity = Math.min(1, Math.max(0,(blue-48)/202))
                        const coverage = Math.min(1, Math.max(0,(chroma-4)/24, (blue-135)/64))
                        const x = (i/4) % width, y = Math.floor(i/(4*width))
                        // Suppress silver bevels without cutting the soft ends of the LEDs.
                        const metal = x<width*0.5 && y<height*0.43
                        const alpha = a[i+3] * (metal ? Math.min(coverage,Math.max(0,(chroma-8)/48)) : coverage)
                        const white = Math.min(a[i], a[i+1], blue)
                        d[i] = d[i+1] = d[i+2] = 255
                        d[i+3] = metal ? 0 : alpha * Math.max(0,(white-65)/205) * intensity
                        a[i] = a[i+1] = a[i+2] = 28 + 43*intensity
                        a[i+3] = metal && chroma > 8 ? a[i+3] * Math.min(1,(chroma-8)/12) : alpha
                        b[i] = b[i+1] = b[i+2] = 255
                        b[i+3] = alpha * intensity * intensity
                    }
                    c.clearRect(0,0,width,height)
                    c.putImageData(base,0,0,0,0,width,height)
                    mask = light
                    sheen = shine
                    glow.requestPaint()
                }
            }
            Canvas {
                id: glow
                anchors.fill: parent
                visible: preview.lit
                property color ink: preview.tint
                onInkChanged: requestPaint()
                onVisibleChanged: requestPaint()
                onPaint: {
                    if (!diffuser.mask || !visible) return
                    const c = getContext("2d")
                    c.clearRect(0,0,width,height)
                    c.putImageData(diffuser.mask,0,0,0,0,width,height)
                    c.save()
                    c.globalCompositeOperation = "source-in"
                    c.fillStyle = ink
                    c.fillRect(0,0,width,height)
                    c.restore()
                    const peak = Math.max(ink.r,ink.g,ink.b)
                    c.globalAlpha = peak * 0.85
                    c.drawImage(diffuser.sheen,0,0)
                    c.globalAlpha = 1
                }
                SequentialAnimation on opacity {
                    running: preview.visible && preview.mode === "breathe"
                    loops: Animation.Infinite
                    NumberAnimation { from:1; to:0; duration:preview.group.draft().periodMs/2; easing.type:Easing.InOutSine }
                    NumberAnimation { from:0; to:1; duration:preview.group.draft().periodMs/2; easing.type:Easing.InOutSine }
                    onRunningChanged: if (!running) glow.opacity=1
                }
            }
        }
    }
}
