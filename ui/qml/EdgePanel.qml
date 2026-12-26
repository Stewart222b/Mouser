import QtQuick
Canvas {
    id: frame
    property color stroke
    property color fillColor
    property real cut: 10
    property real thickness: 1
    onStrokeChanged: requestPaint()
    onFillColorChanged: requestPaint()
    onThicknessChanged: requestPaint()
    onPaint: {
        const c=getContext("2d"), w=width-1, h=height-1, d=cut
        c.clearRect(0,0,width,height)
        c.beginPath()
        c.moveTo(d,1); c.lineTo(w,1); c.lineTo(w,h-d)
        c.lineTo(w-d,h); c.lineTo(1,h); c.lineTo(1,d); c.closePath()
        c.fillStyle=fillColor; c.fill()
        c.strokeStyle=stroke; c.lineWidth=thickness; c.stroke()
    }
}
