import QtQuick

// AeroResearch: attitude (horizon) drawing shared by the compact instrument styles.
// shape: "circle" | "rect" | "capsule" | "semi"   mode: "flat" | "real" | "ball" | "line"
Canvas {
    id: canvas

    property real   roll:           0       // deg, right wing down = positive
    property real   pitch:          0       // deg, nose up = positive
    property real   heading:        NaN     // deg, drawn on the horizon in "ball" mode
    property string shape:          "circle"
    property string mode:           "flat"
    property real   degSpan:        50      // pitch degrees across the full height
    property bool   ladder:         true
    property bool   rollScale:      false
    property bool   bezel:          false   // analog instrument case (metal frame + screws)
    property string symbol:         "bar"   // "bar" | "orange" | "dot" | "chevron"
    property color  lineColor:      "#7CFFB2"
    property color  symbolColor:    "#F5C518"
    property real   cornerRadius:   height * 0.1
    property real   overlay:        0       // dark wash over the horizon (0..1), for text on top
    property bool   valid:          true    // false: no attitude data, draw a grey "no data" face

    function _num(v) { return isNaN(v) ? 0 : v }

    onRollChanged:      requestPaint()
    onPitchChanged:     requestPaint()
    onHeadingChanged:   if (mode === "ball") requestPaint()
    onWidthChanged:     requestPaint()
    onHeightChanged:    requestPaint()
    onModeChanged:      requestPaint()
    onShapeChanged:     requestPaint()
    onValidChanged:     requestPaint()

    function _clipPath(ctx, w, h, r, inset) {
        ctx.beginPath()
        if (shape === "circle") {
            ctx.arc(w / 2, h / 2, r, 0, Math.PI * 2, false)
        } else if (shape === "capsule") {
            ctx.roundedRect(inset, inset, w - inset * 2, h - inset * 2, (h - inset * 2) / 2, (h - inset * 2) / 2)
        } else if (shape === "semi") {
            // upper half circle with a short skirt below the centre line
            var cy = h * 0.62
            ctx.moveTo(w / 2 - r, cy + h * 0.16)
            ctx.lineTo(w / 2 - r, cy)
            ctx.arc(w / 2, cy, r, Math.PI, Math.PI * 2, false)
            ctx.lineTo(w / 2 + r, cy + h * 0.16)
            ctx.closePath()
        } else {
            ctx.roundedRect(inset, inset, w - inset * 2, h - inset * 2, cornerRadius, cornerRadius)
        }
    }

    onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        var w = width, h = height
        if (w <= 0 || h <= 0) {
            return
        }
        var rollRad = -_num(roll) * Math.PI / 180
        var inset = 0
        var r = Math.min(w, h) / 2

        if (bezel) {
            // metal case with four screws
            var bz = ctx.createRadialGradient(w * 0.35, h * 0.3, 0, w / 2, h / 2, w * 0.75)
            bz.addColorStop(0, "#5B6066")
            bz.addColorStop(0.55, "#26292D")
            bz.addColorStop(1, "#0C0D0F")
            ctx.fillStyle = bz
            ctx.beginPath()
            ctx.roundedRect(0, 0, w, h, w * 0.09, w * 0.09)
            ctx.fill()
            var sr = w * 0.026
            var sp = [[0.075, 0.075], [0.925, 0.075], [0.075, 0.925], [0.925, 0.925]]
            for (var s = 0; s < sp.length; s++) {
                ctx.fillStyle = "#111111"
                ctx.strokeStyle = "#666666"
                ctx.lineWidth = 1
                ctx.beginPath()
                ctx.arc(sp[s][0] * w, sp[s][1] * h, sr, 0, Math.PI * 2, false)
                ctx.fill()
                ctx.stroke()
                ctx.beginPath()
                ctx.moveTo(sp[s][0] * w - sr * 0.7, sp[s][1] * h - sr * 0.3 * (s - 1.5))
                ctx.lineTo(sp[s][0] * w + sr * 0.7, sp[s][1] * h + sr * 0.3 * (s - 1.5))
                ctx.stroke()
            }
            ctx.fillStyle = "#0A0B0C"
            ctx.beginPath()
            ctx.arc(w / 2, h / 2, r * 0.88, 0, Math.PI * 2, false)
            ctx.fill()
            r = r * 0.74
        } else if (rollScale && shape === "circle") {
            r = r * 0.84
        } else if (shape === "semi") {
            r = Math.min(w / 2, h * 0.62) * 0.86
        } else if (shape === "circle") {
            r = r - 1
        }

        var cx = w / 2
        var cy = shape === "semi" ? h * 0.62 : h / 2
        var span = shape === "semi" ? r * 2.2 : (shape === "circle" ? r * 2 : h)
        var ppd = span / degSpan
        var big = Math.max(w, h) * 3

        if (!valid) {
            ctx.save()
            _clipPath(ctx, w, h, r, inset)
            ctx.fillStyle = mode === "line" ? "rgba(0,0,0,0.45)" : "#2A2D31"
            ctx.fill()
            ctx.restore()
            ctx.fillStyle = "#C9CDD1"
            ctx.font = "bold " + Math.max(10, Math.round(Math.min(w, h) * 0.13)) + "px sans-serif"
            ctx.textAlign = "center"
            ctx.textBaseline = "middle"
            ctx.fillText(qsTr("자세 없음"), cx, cy)
            return
        }

        // ---- moving part ----
        ctx.save()
        _clipPath(ctx, w, h, r, inset)
        ctx.clip()
        ctx.translate(cx, cy)
        ctx.rotate(rollRad)
        ctx.translate(0, _num(pitch) * ppd)

        if (mode === "line") {
            ctx.strokeStyle = lineColor
            ctx.lineWidth = Math.max(1.5, h * 0.012)
            var gap = w * 0.09
            ctx.beginPath()
            ctx.moveTo(-w * 0.32, 0); ctx.lineTo(-gap, 0)
            ctx.moveTo(gap, 0); ctx.lineTo(w * 0.32, 0)
            ctx.stroke()
            if (ladder) {
                ctx.lineWidth = Math.max(1, h * 0.006)
                for (var lp = -20; lp <= 20; lp += 10) {
                    if (lp === 0) continue
                    var ly = -lp * ppd
                    if (lp > 0) {
                        ctx.setLineDash([])
                    } else {
                        ctx.setLineDash([4, 3])
                    }
                    ctx.beginPath()
                    ctx.moveTo(-w * 0.12, ly); ctx.lineTo(-w * 0.05, ly)
                    ctx.moveTo(w * 0.05, ly); ctx.lineTo(w * 0.12, ly)
                    ctx.stroke()
                }
                ctx.setLineDash([])
            }
        } else {
            var real = mode === "real" || mode === "ball"
            if (real) {
                var sky = ctx.createLinearGradient(0, -span, 0, 0)
                sky.addColorStop(0, "#0B3F78")
                sky.addColorStop(1, "#4FA3E0")
                ctx.fillStyle = sky
            } else {
                ctx.fillStyle = "#2F6FA8"
            }
            ctx.fillRect(-big, -big, big * 2, big)
            if (real) {
                var gnd = ctx.createLinearGradient(0, 0, 0, span)
                gnd.addColorStop(0, "#9B6633")
                gnd.addColorStop(1, "#3E2610")
                ctx.fillStyle = gnd
            } else {
                ctx.fillStyle = "#7A5432"
            }
            ctx.fillRect(-big, 0, big * 2, big)

            ctx.strokeStyle = "#FFFFFF"
            ctx.lineWidth = Math.max(1.2, span * 0.01)
            ctx.beginPath()
            ctx.moveTo(-big, 0); ctx.lineTo(big, 0)
            ctx.stroke()

            if (ladder) {
                ctx.lineWidth = Math.max(1, span * 0.007)
                ctx.fillStyle = "#FFFFFF"
                ctx.font = Math.max(8, Math.round(span * 0.055)) + "px sans-serif"
                var squash = mode === "ball" ? Math.cos(Math.min(60, Math.abs(_num(pitch))) * Math.PI / 180) : 1
                for (var p = -20; p <= 20; p += 5) {
                    if (p === 0) continue
                    var major = p % 10 === 0
                    var half = (major ? span * 0.16 : span * 0.08) * squash
                    var y = -p * ppd
                    ctx.beginPath()
                    ctx.moveTo(-half, y); ctx.lineTo(half, y)
                    ctx.stroke()
                    if (major && span > 60) {
                        ctx.fillText(Math.abs(p), half + 3, y + span * 0.02)
                    }
                }
            }

            if (mode === "ball" && !isNaN(heading)) {
                // heading marks running along the horizon, like an attitude sphere
                var names = ["N", "030", "060", "E", "120", "150", "S", "210", "240", "W", "300", "330"]
                var pxPerHdg = span * 0.022
                ctx.fillStyle = "rgba(255,255,255,0.8)"
                ctx.font = "bold " + Math.max(10, Math.round(span * 0.09)) + "px sans-serif"
                ctx.textAlign = "center"
                var base = Math.round(heading / 30) * 30
                for (var k = -2; k <= 2; k++) {
                    var hv = base + k * 30
                    var hx = (hv - heading) * pxPerHdg
                    ctx.fillText(names[((hv / 30) % 12 + 12) % 12], hx, -span * 0.025)
                }
                ctx.textAlign = "start"
            }
        }
        ctx.restore()

        if (overlay > 0) {
            ctx.save()
            _clipPath(ctx, w, h, r, inset)
            ctx.fillStyle = Qt.rgba(0.04, 0.05, 0.06, overlay)
            ctx.fill()
            ctx.restore()
        }

        if (mode === "ball") {
            var sh = ctx.createRadialGradient(cx - r * 0.25, cy - r * 0.3, 0, cx, cy, r)
            sh.addColorStop(0, "rgba(255,255,255,0.32)")
            sh.addColorStop(0.6, "rgba(255,255,255,0)")
            sh.addColorStop(1, "rgba(0,0,0,0.55)")
            ctx.fillStyle = sh
            ctx.beginPath()
            ctx.arc(cx, cy, r, 0, Math.PI * 2, false)
            ctx.fill()
        }

        // ---- roll scale (fixed) + pointer (turns with roll) ----
        if (rollScale && (shape === "circle" || shape === "semi")) {
            ctx.save()
            ctx.translate(cx, cy)
            if (bezel) {
                ctx.strokeStyle = "#1D1F22"
                ctx.lineWidth = r * 0.2
                ctx.beginPath()
                ctx.arc(0, 0, r * 1.1, 0, Math.PI * 2, false)
                ctx.stroke()
            }
            ctx.strokeStyle = "#E8ECEF"
            var ticks = [-60, -45, -30, -20, -10, 0, 10, 20, 30, 45, 60]
            for (var t = 0; t < ticks.length; t++) {
                var a = ticks[t]
                var len = (a % 30 === 0) ? r * 0.16 : r * 0.09
                ctx.lineWidth = (a % 30 === 0) ? 2 : 1.3
                ctx.save()
                ctx.rotate((bezel ? rollRad : 0) + a * Math.PI / 180)
                ctx.beginPath()
                ctx.moveTo(0, -r * 1.02); ctx.lineTo(0, -r * 1.02 - len)
                ctx.stroke()
                ctx.restore()
            }
            // pointer: analog instruments move the scale, others move the pointer
            ctx.save()
            ctx.rotate(bezel ? 0 : -rollRad)
            ctx.fillStyle = bezel ? "#FF8A1C" : symbolColor
            ctx.beginPath()
            ctx.moveTo(0, -r * 0.99)
            ctx.lineTo(-r * 0.07, -r * 0.86)
            ctx.lineTo(r * 0.07, -r * 0.86)
            ctx.closePath()
            ctx.fill()
            ctx.restore()
            ctx.restore()
        }

        // ---- fixed aircraft symbol ----
        ctx.save()
        ctx.translate(cx, cy)
        var sw = Math.min(r, w / 2) * 0.55
        if (symbol === "orange") {
            ctx.fillStyle = "#FF8A1C"
            ctx.strokeStyle = "#5A2A00"
            ctx.lineWidth = 1
            var bw = sw * 0.12
            ctx.beginPath()
            ctx.moveTo(-sw * 1.15, -bw / 2); ctx.lineTo(-sw * 0.42, -bw / 2); ctx.lineTo(-sw * 0.3, bw * 1.6)
            ctx.lineTo(-sw * 0.38, bw * 1.6); ctx.lineTo(-sw * 0.48, bw / 2); ctx.lineTo(-sw * 1.15, bw / 2)
            ctx.closePath(); ctx.fill(); ctx.stroke()
            ctx.beginPath()
            ctx.moveTo(sw * 1.15, -bw / 2); ctx.lineTo(sw * 0.42, -bw / 2); ctx.lineTo(sw * 0.3, bw * 1.6)
            ctx.lineTo(sw * 0.38, bw * 1.6); ctx.lineTo(sw * 0.48, bw / 2); ctx.lineTo(sw * 1.15, bw / 2)
            ctx.closePath(); ctx.fill(); ctx.stroke()
            ctx.beginPath(); ctx.arc(0, 0, bw * 0.8, 0, Math.PI * 2, false); ctx.fill()
        } else if (symbol === "dot") {
            ctx.strokeStyle = symbolColor
            ctx.lineWidth = 2
            ctx.beginPath(); ctx.arc(0, 0, sw * 0.12, 0, Math.PI * 2, false); ctx.stroke()
            ctx.beginPath()
            ctx.moveTo(-sw * 0.7, 0); ctx.lineTo(-sw * 0.22, 0)
            ctx.moveTo(sw * 0.22, 0); ctx.lineTo(sw * 0.7, 0)
            ctx.stroke()
        } else {
            ctx.strokeStyle = symbolColor
            ctx.lineWidth = Math.max(2, sw * 0.09)
            ctx.lineJoin = "round"
            ctx.beginPath()
            ctx.moveTo(-sw, 0); ctx.lineTo(-sw * 0.35, 0); ctx.lineTo(-sw * 0.17, sw * 0.22)
            ctx.lineTo(0, 0); ctx.lineTo(sw * 0.17, sw * 0.22); ctx.lineTo(sw * 0.35, 0); ctx.lineTo(sw, 0)
            ctx.stroke()
        }
        ctx.restore()

        // ---- glass + rim ----
        if (bezel) {
            var gl = ctx.createRadialGradient(w * 0.3, h * 0.2, 0, w * 0.3, h * 0.2, w * 0.6)
            gl.addColorStop(0, "rgba(255,255,255,0.20)")
            gl.addColorStop(0.5, "rgba(255,255,255,0)")
            ctx.fillStyle = gl
            ctx.beginPath()
            ctx.arc(w / 2, h / 2, Math.min(w, h) / 2 * 0.88, 0, Math.PI * 2, false)
            ctx.fill()
        }
        if (mode !== "line") {
            ctx.strokeStyle = bezel ? "#000000" : "rgba(255,255,255,0.22)"
            ctx.lineWidth = 1.5
            _clipPath(ctx, w, h, r, inset)
            ctx.stroke()
        }
    }
}
