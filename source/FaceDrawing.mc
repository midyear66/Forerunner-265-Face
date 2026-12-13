using Toybox.Graphics;
using Toybox.Math;

// Stateless drawing helpers: gradient bezel arcs and the small vector icons.
module FaceDrawing {
    const ARC_STEP_DEG = 3;

    // Draws a ring segment from startDeg to endDeg (counter-clockwise, 0° at
    // 3 o'clock) with a color gradient through `colors` and round end caps.
    function gradientArc(dc, cx, cy, radius, width, startDeg, endDeg, colors) {
        dc.setPenWidth(width);
        var sweep = endDeg - startDeg;
        var stops = colors.size() - 1;
        var deg = startDeg;
        while (deg < endDeg) {
            var next = deg + ARC_STEP_DEG;
            if (next > endDeg) { next = endDeg; }
            var t = ((deg - startDeg) * 1000) / sweep;   // 0..1000
            dc.setColor(colorAt(colors, stops, t), Graphics.COLOR_TRANSPARENT);
            // Overlap one degree so anti-aliased segments don't show seams.
            var to = next + 1 > endDeg ? endDeg : next + 1;
            dc.drawArc(cx, cy, radius, Graphics.ARC_COUNTER_CLOCKWISE, deg, to);
            deg = next;
        }
        capAt(dc, cx, cy, radius, width, startDeg, colors[0]);
        capAt(dc, cx, cy, radius, width, endDeg, colors[stops]);
    }

    function capAt(dc, cx, cy, radius, width, deg, color) {
        var rad = Math.toRadians(deg);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx + radius * Math.cos(rad), cy - radius * Math.sin(rad), width / 2);
    }

    function colorAt(colors, stops, t) {
        var scaled = t * stops;
        var i = scaled / 1000;
        if (i >= stops) { return colors[stops]; }
        return blend(colors[i], colors[i + 1], scaled - i * 1000, 1000);
    }

    function blend(from, to, step, steps) {
        var r = ((from >> 16) & 0xFF) + ((((to >> 16) & 0xFF) - ((from >> 16) & 0xFF)) * step) / steps;
        var g = ((from >> 8) & 0xFF) + ((((to >> 8) & 0xFF) - ((from >> 8) & 0xFF)) * step) / steps;
        var b = (from & 0xFF) + (((to & 0xFF) - (from & 0xFF)) * step) / steps;
        return (r << 16) | (g << 8) | b;
    }

    // MARK: - Icons (each positioned by its center)

    function bluetooth(dc, x, y) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawLine(x, y - 16, x, y + 16);
        dc.drawLine(x, y - 16, x + 9, y - 8);
        dc.drawLine(x + 9, y - 8, x - 9, y + 8);
        dc.drawLine(x, y + 16, x + 9, y + 8);
        dc.drawLine(x + 9, y + 8, x - 9, y - 8);
    }

    function messageBubble(dc, x, y, count, badgeFont) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawRoundedRectangle(x - 15, y - 13, 32, 24, 5);
        // Tail at the lower left, cut into the bubble's bottom edge.
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - 8, y + 9, 8, 4);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(x - 8, y + 10, x - 8, y + 19);
        dc.drawLine(x - 8, y + 19, x + 1, y + 10);

        if (count > 0) {
            var bx = x + 16;
            var by = y - 13;
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(bx, by, 13);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(bx, by, 11);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            var label = count > 9 ? "9+" : count.toString();
            dc.drawText(bx, by - dc.getFontHeight(badgeFont) / 2, badgeFont, label,
                Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    // 40×20 battery outline with up to three fill bars.
    function battery(dc, x, y, percent, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawRoundedRectangle(x, y, 36, 21, 3);
        dc.fillRoundedRectangle(x + 36, y + 6, 5, 9, 1);
        var bars = percent >= 67 ? 3 : (percent >= 34 ? 2 : 1);
        for (var i = 0; i < bars; i += 1) {
            dc.fillRectangle(x + 5 + i * 9, y + 5, 7, 11);
        }
    }

    function heart(dc, x, y, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - 8, y - 5, 9);
        dc.fillCircle(x + 8, y - 5, 9);
        dc.fillPolygon([[x - 16, y - 1], [x + 16, y - 1], [x, y + 15]]);
    }

    // Clock face with a counter-clockwise "history" arrow.
    function recovery(dc, x, y, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawArc(x, y, 14, Graphics.ARC_COUNTER_CLOCKWISE, 245, 195);
        dc.fillPolygon([[x - 20, y + 3], [x - 7, y + 4], [x - 15, y + 14]]);
        dc.drawLine(x, y - 8, x, y);
        dc.drawLine(x, y, x + 7, y + 6);
    }
}
