import QtQuick
import qs.Commons
import qs.Commons as Commons

// Cute, chubby, smug little bird for the Omarchy bar:
// short upturned little beak, soft round belly, cute tuft, snooty closed/smug eye.
// Turns urgent and opens its tiny beak when dictating (`chirping: true`).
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
      ctx.lineJoin = "round"

      // 1. Soft, chubby, puffed-out round belly (cute pear/borb silhouette)
      ctx.beginPath()
      ctx.ellipse(3.6 * s, 8.2 * s, 14.8 * s, 13.6 * s)
      ctx.fill()

      // Soft round cute head sitting snugly on the body
      ctx.beginPath()
      ctx.arc(11.6 * s, 9.4 * s, 5.9 * s, 0, Math.PI * 2, false)
      ctx.fill()

      // 2. Cute soft tiny tuft on top (2 round little curls, not sharp)
      ctx.beginPath()
      ctx.arc(9.8 * s, 4.0 * s, 2.0 * s, 0, Math.PI * 2, false)
      ctx.arc(12.2 * s, 4.4 * s, 1.55 * s, 0, Math.PI * 2, false)
      ctx.fill()

      // 3. Tiny stubby cute tail flick on the left
      ctx.beginPath()
      ctx.moveTo(4.6 * s, 14.4 * s)
      ctx.lineTo(1.6 * s, 12.6 * s)
      ctx.lineTo(2.4 * s, 16.8 * s)
      ctx.lineTo(5.4 * s, 17.6 * s)
      ctx.closePath()
      ctx.fill()

      // 4. SHORT, CUTE, STUBBY UPTURNED BEAK (much cuter than a long pointy beak!)
      if (root.chirping) {
        // Tiny wide-open chirping beak
        ctx.beginPath()
        ctx.moveTo(16.6 * s, 8.0 * s)
        ctx.lineTo(21.0 * s, 6.4 * s)
        ctx.lineTo(17.4 * s, 10.0 * s)
        ctx.closePath()
        ctx.fill()

        ctx.beginPath()
        ctx.moveTo(17.2 * s, 10.4 * s)
        ctx.lineTo(20.6 * s, 12.2 * s)
        ctx.lineTo(16.4 * s, 11.8 * s)
        ctx.closePath()
        ctx.fill()
      } else {
        // Short cute triangular nub tilted snootily upward (#31 vibe)
        ctx.beginPath()
        ctx.moveTo(16.6 * s, 7.6 * s)
        ctx.quadraticCurveTo(21.2 * s, 7.2 * s, 20.8 * s, 8.4 * s)
        ctx.quadraticCurveTo(20.4 * s, 9.8 * s, 16.6 * s, 10.6 * s)
        ctx.closePath()
        ctx.fill()
      }

      // 5. Cut-out facial features (razor-sharp on any light or dark Omarchy theme)
      ctx.globalCompositeOperation = "destination-out"

      if (root.chirping) {
        // Cute awake round eye when chirping
        ctx.beginPath()
        ctx.arc(14.0 * s, 8.6 * s, 1.45 * s, 0, Math.PI * 2, false)
        ctx.fill()
      } else {
        // Snooty, adorable smug closed eye curve (like #31 — pure cute arrogance!)
        ctx.lineWidth = 1.65 * s
        ctx.beginPath()
        ctx.arc(13.8 * s, 8.2 * s, 1.75 * s, 0.12 * Math.PI, 0.88 * Math.PI, false)
        ctx.stroke()
      }

      // Soft cute plump wing curve on his round belly
      ctx.lineWidth = 1.6 * s
      ctx.beginPath()
      ctx.arc(9.8 * s, 14.8 * s, 3.6 * s, 0.22 * Math.PI, 0.94 * Math.PI, false)
      ctx.stroke()
    }
  }
}
