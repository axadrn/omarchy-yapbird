import QtQuick
import qs.Commons
import qs.Commons as Commons

// Clean, minimal classic bird silhouette for the Omarchy bar and panel header.
// When `chirping` is true (dictation active), adds two crisp broadcast waves at the beak.
Item {
  id: root

  property real iconSize: Style.font.icon
  property color color: Commons.Color.foreground
  property bool chirping: false

  width: iconSize
  height: iconSize
  implicitWidth: iconSize
  implicitHeight: iconSize

  onColorChanged: canvas.requestPaint()
  onChirpingChanged: canvas.requestPaint()
  onWidthChanged: canvas.requestPaint()
  onHeightChanged: canvas.requestPaint()
  onIconSizeChanged: canvas.requestPaint()

  Canvas {
    id: canvas
    anchors.fill: parent
    antialiasing: true
    renderStrategy: Canvas.Cooperative

    onPaint: {
      var ctx = getContext("2d")
      var s = Math.min(width, height) / 24
      ctx.reset()
      ctx.clearRect(0, 0, width, height)
      ctx.fillStyle = root.color
      ctx.strokeStyle = root.color
      ctx.lineCap = "round"

      ctx.save()
      if (root.chirping) {
        // Make room on the right for two crisp chirp arcs at the beak.
        ctx.translate(0, 1.4 * s)
        ctx.scale(0.84, 0.84)
      }

      // Classic minimal bird silhouette (24x24 viewBox)
      ctx.beginPath()
      ctx.moveTo(22.4 * s, 5.8 * s)
      ctx.bezierCurveTo(21.6 * s, 6.2 * s, 20.7 * s, 6.4 * s, 19.8 * s, 6.5 * s)
      ctx.bezierCurveTo(20.7 * s, 5.9 * s, 21.4 * s, 5.1 * s, 21.8 * s, 4.0 * s)
      ctx.bezierCurveTo(20.9 * s, 4.5 * s, 19.9 * s, 4.9 * s, 18.9 * s, 5.1 * s)
      ctx.bezierCurveTo(18.0 * s, 4.2 * s, 16.8 * s, 3.6 * s, 15.5 * s, 3.6 * s)
      ctx.bezierCurveTo(13.0 * s, 3.6 * s, 11.0 * s, 5.7 * s, 11.0 * s, 8.2 * s)
      ctx.bezierCurveTo(11.0 * s, 8.6 * s, 11.0 * s, 8.9 * s, 11.1 * s, 9.2 * s)
      ctx.bezierCurveTo(7.3 * s, 9.0 * s, 4.0 * s, 7.2 * s, 1.8 * s, 4.4 * s)
      ctx.bezierCurveTo(1.4 * s, 5.1 * s, 1.2 * s, 5.9 * s, 1.2 * s, 6.8 * s)
      ctx.bezierCurveTo(1.2 * s, 8.4 * s, 2.0 * s, 9.8 * s, 3.2 * s, 10.6 * s)
      ctx.bezierCurveTo(2.5 * s, 10.6 * s, 1.8 * s, 10.4 * s, 1.2 * s, 10.0 * s)
      ctx.lineTo(1.2 * s, 10.1 * s)
      ctx.bezierCurveTo(1.2 * s, 12.3 * s, 2.7 * s, 14.2 * s, 4.8 * s, 14.6 * s)
      ctx.bezierCurveTo(4.4 * s, 14.7 * s, 4.0 * s, 14.8 * s, 3.6 * s, 14.8 * s)
      ctx.bezierCurveTo(3.3 * s, 14.8 * s, 3.0 * s, 14.7 * s, 2.7 * s, 14.7 * s)
      ctx.bezierCurveTo(3.3 * s, 16.5 * s, 5.0 * s, 17.8 * s, 7.0 * s, 17.9 * s)
      ctx.bezierCurveTo(5.4 * s, 19.1 * s, 3.5 * s, 19.8 * s, 1.4 * s, 19.8 * s)
      ctx.bezierCurveTo(1.0 * s, 19.8 * s, 0.6 * s, 19.8 * s, 0.3 * s, 19.7 * s)
      ctx.bezierCurveTo(2.3 * s, 21.0 * s, 4.7 * s, 21.8 * s, 7.3 * s, 21.8 * s)
      ctx.bezierCurveTo(15.7 * s, 21.8 * s, 20.3 * s, 14.8 * s, 20.3 * s, 8.7 * s)
      ctx.lineTo(20.3 * s, 8.1 * s)
      ctx.bezierCurveTo(21.2 * s, 7.5 * s, 21.9 * s, 6.7 * s, 22.4 * s, 5.8 * s)
      ctx.closePath()
      ctx.fill()
      ctx.restore()

      if (root.chirping) {
        ctx.lineWidth = 1.8 * s
        ctx.beginPath()
        ctx.arc(18.0 * s, 7.4 * s, 3.0 * s, -0.45 * Math.PI, 0.35 * Math.PI, false)
        ctx.stroke()

        ctx.beginPath()
        ctx.arc(18.0 * s, 7.4 * s, 5.4 * s, -0.45 * Math.PI, 0.35 * Math.PI, false)
        ctx.stroke()
      }
    }
  }
}
