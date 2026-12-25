import QtQuick
import qs.Commons
import qs.Commons as Commons

// Cute, chubby, smug little motherfucker bird for the Omarchy bar.
// Nose tilted slightly up, puffed-out round belly, pompous hair tuft,
// half-lidded smug eye. Opens beak wide when chirping (dictating).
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

      // 1. Extra-chubby puffed-out belly + round cute body (fat bottom, proud chest!)
      ctx.beginPath()
      ctx.ellipse(3.0 * s, 7.6 * s, 15.2 * s, 14.0 * s)
      ctx.fill()

      // Round cute head sitting smugly on top, slightly leaning back (nose-in-the-air)
      ctx.beginPath()
      ctx.arc(11.0 * s, 9.6 * s, 5.8 * s, 0, Math.PI * 2, false)
      ctx.fill()

      // 2. Pompous little hair swoosh / vain tuft on top of head
      ctx.beginPath()
      ctx.moveTo(8.2 * s, 5.0 * s)
      ctx.quadraticCurveTo(6.2 * s, 1.2 * s, 11.4 * s, 2.2 * s)
      ctx.quadraticCurveTo(13.8 * s, 2.7 * s, 13.4 * s, 5.2 * s)
      ctx.closePath()
      ctx.fill()

      // Second tiny tuft curl
      ctx.beginPath()
      ctx.arc(13.8 * s, 4.4 * s, 1.6 * s, 0, Math.PI * 2, false)
      ctx.fill()

      // 3. Cute stubby tail flick on the left
      ctx.beginPath()
      ctx.moveTo(4.2 * s, 14.4 * s)
      ctx.lineTo(0.5 * s, 11.6 * s)
      ctx.lineTo(1.7 * s, 17.2 * s)
      ctx.lineTo(5.0 * s, 18.0 * s)
      ctx.closePath()
      ctx.fill()

      // 4. Snobby upturned little beak (or wide open shouting when chirping!)
      if (root.chirping) {
        ctx.beginPath()
        ctx.moveTo(15.6 * s, 8.2 * s)
        ctx.lineTo(23.2 * s, 5.4 * s)
        ctx.lineTo(16.8 * s, 10.6 * s)
        ctx.closePath()
        ctx.fill()

        ctx.beginPath()
        ctx.moveTo(16.4 * s, 11.2 * s)
        ctx.lineTo(22.6 * s, 13.6 * s)
        ctx.lineTo(15.6 * s, 13.2 * s)
        ctx.closePath()
        ctx.fill()
      } else {
        // Tilted UPWARD -> classic snooty "eingebildet" pose
        ctx.beginPath()
        ctx.moveTo(15.6 * s, 8.0 * s)
        ctx.lineTo(23.4 * s, 7.2 * s)
        ctx.lineTo(16.2 * s, 11.8 * s)
        ctx.closePath()
        ctx.fill()
      }

      // 5. Cut-out facial features (always razor-sharp on any theme!)
      ctx.globalCompositeOperation = "destination-out"

      // Smug half-lidded eye: a cute semi-circle cut out BELOW a heavy tilted eyelid!
      ctx.beginPath()
      ctx.arc(13.4 * s, 8.9 * s, 2.0 * s, 0.08 * Math.PI, 1.05 * Math.PI, false)
      ctx.closePath()
      ctx.fill()

      // Heavy smug slanted eyelid line right above the eye
      ctx.lineWidth = 1.45 * s
      ctx.beginPath()
      ctx.moveTo(10.8 * s, 7.6 * s)
      ctx.lineTo(15.7 * s, 8.6 * s)
      ctx.stroke()

      // Cute plump little wing curve on his fat belly
      ctx.lineWidth = 1.65 * s
      ctx.beginPath()
      ctx.arc(9.4 * s, 15.0 * s, 3.8 * s, 0.18 * Math.PI, 0.96 * Math.PI, false)
      ctx.stroke()
    }
  }
}
