using Toybox.Graphics;
using Toybox.Lang;
using Toybox.Time;

// Rolling 6-hour heart-rate area chart, newest on the right. The plot is
// rendered into a cached BufferedBitmap and rebuilt at most every
// REBUILD_SECONDS, so the per-minute redraw only blits one bitmap and two
// labels. Data comes from HeartRateHistoryStore.
class HeartRateGraph {
    private const PERIOD_SECONDS = 6 * 60 * 60;
    private const REBUILD_SECONDS = 5 * 60;
    private const STEP = 2;          // pixels per plotted point
    private const PAD_TOP = 8;       // headroom above the maximum
    private const PAD_BOTTOM = 12;   // space below the minimum

    private const COLOR_LINE = 0xFF8A1E;
    private const COLOR_FILL_TOP = 0xC2600F;
    private const COLOR_FILL_BOTTOM = 0x241003;
    private const COLOR_GRID = 0x3C3C3C;
    private const COLOR_AXIS = 0xD8D8D8;

    private var _width as Lang.Number;
    private var _height as Lang.Number;
    private var _bitmap = null;
    private var _builtAt as Lang.Number = -REBUILD_SECONDS;
    private var _min = null;
    private var _max = null;
    private var _store as HeartRateHistoryStore;

    function initialize(width as Lang.Number, height as Lang.Number) {
        _width = width;
        _height = height;
        _store = new HeartRateHistoryStore(width / STEP + 1, PERIOD_SECONDS);
    }

    // Pulls new samples into the store without drawing, so history keeps
    // accumulating while the face is in low-power mode.
    function collectIfOlderThan(seconds as Lang.Number) {
        var now = Time.now().value();
        if (now - _builtAt >= seconds) {
            _store.update(now);
            _builtAt = now;
            _bitmap = null;    // redraw from fresh data on the next full update
        }
    }

    function save() {
        _store.save(Time.now().value());
    }

    // Draws the plot with its top-left corner at (left, top) and the min/max
    // labels right-aligned at labelRight.
    function draw(dc, left, top, labelRight, labelFont) {
        var now = Time.now().value();
        if (_bitmap == null || now - _builtAt >= REBUILD_SECONDS) {
            rebuild(now);
        }
        if (_bitmap != null) {
            dc.drawBitmap(left, top, _bitmap);
        }

        dc.setColor(COLOR_AXIS, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(left, top, left, top + _height);
        dc.drawLine(left, top + _height, left + _width - 4, top + _height);

        if (_max != null) {
            var half = dc.getFontHeight(labelFont) / 2;
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(labelRight, top + PAD_TOP - half + 2, labelFont,
                _max.toString(), Graphics.TEXT_JUSTIFY_RIGHT);
            dc.drawText(labelRight, top + _height - PAD_BOTTOM - half + 2, labelFont,
                _min.toString(), Graphics.TEXT_JUSTIFY_RIGHT);
        }
    }

    // Forces a rebuild on the next draw, e.g. after leaving low-power mode.
    function invalidate() {
        _builtAt = -REBUILD_SECONDS;
    }

    private function rebuild(now as Lang.Number) {
        _builtAt = now;
        if (_bitmap == null) {
            var ref = Graphics.createBufferedBitmap({ :width => _width, :height => _height });
            _bitmap = ref.get();
            if (_bitmap == null) { return; }
        }

        var points = samplePoints(now);
        var dc = _bitmap.getDc();
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var plotBottom = _height - 1;
        var ys = [] as Lang.Array;
        if (_max != null) {
            var span = _max - _min;
            if (span == 0) { span = 1; }
            var usable = _height - PAD_TOP - PAD_BOTTOM;
            for (var i = 0; i < points.size(); i += 1) {
                var v = points[i];
                ys.add(v == null ? null : PAD_TOP + ((_max - v) * usable) / span);
            }
            drawFill(dc, ys, plotBottom);
        }

        // Grid lines on top of the fill.
        dc.setColor(COLOR_GRID, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawLine(0, 0, _width, 0);
        for (var g = 1; g < 6; g += 1) {     // one line per hour
            var gx = (_width * g) / 6;
            dc.drawLine(gx, 0, gx, plotBottom);
        }

        if (_max != null) { drawLine(dc, ys); }
    }

    // Vertical gradient under the curve, masked to black above it.
    private function drawFill(dc, ys, plotBottom) {
        var bands = 12;
        for (var b = 0; b < bands; b += 1) {
            dc.setColor(blend(COLOR_FILL_TOP, COLOR_FILL_BOTTOM, b, bands - 1),
                Graphics.COLOR_TRANSPARENT);
            var y0 = (plotBottom * b) / bands;
            var y1 = (plotBottom * (b + 1)) / bands;
            dc.fillRectangle(0, y0, _width, y1 - y0 + 1);
        }

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        for (var x = 0; x < _width; x += 1) {
            var y = interpolatedY(ys, x);
            var maskTo = y == null ? plotBottom + 1 : y;
            if (maskTo > 0) { dc.drawLine(x, 0, x, maskTo); }
        }
    }

    private function drawLine(dc, ys) {
        dc.setAntiAlias(true);
        dc.setColor(COLOR_LINE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        for (var i = 1; i < ys.size(); i += 1) {
            if (ys[i - 1] != null && ys[i] != null) {
                dc.drawLine((i - 1) * STEP, ys[i - 1], i * STEP, ys[i]);
            }
        }
        dc.setAntiAlias(false);
    }

    private function interpolatedY(ys, x) {
        var i = x / STEP;
        if (i >= ys.size()) { i = ys.size() - 1; }
        var a = ys[i];
        if (a == null) { return null; }
        if (i + 1 >= ys.size() || ys[i + 1] == null) { return a; }
        return a + ((ys[i + 1] - a) * (x - i * STEP)) / STEP;
    }

    // One average per plotted point from the rolling store, oldest on the
    // left; null where there is no data. Also records the min and max.
    private function samplePoints(now as Lang.Number) as Lang.Array {
        var points = _store.update(now);
        _min = null;
        _max = null;
        for (var j = 0; j < points.size(); j += 1) {
            var v = points[j];
            if (v == null) { continue; }
            if (_min == null || v < _min) { _min = v; }
            if (_max == null || v > _max) { _max = v; }
        }
        return points;
    }

    private function blend(from, to, step, steps) {
        var r = ((from >> 16) & 0xFF) + ((((to >> 16) & 0xFF) - ((from >> 16) & 0xFF)) * step) / steps;
        var g = ((from >> 8) & 0xFF) + ((((to >> 8) & 0xFF) - ((from >> 8) & 0xFF)) * step) / steps;
        var b = (from & 0xFF) + (((to & 0xFF) - (from & 0xFF)) * step) / steps;
        return (r << 16) | (g << 8) | b;
    }
}
