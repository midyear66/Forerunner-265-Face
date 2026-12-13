using Toybox.Activity;
using Toybox.ActivityMonitor;
using Toybox.Graphics;
using Toybox.Math;
using Toybox.System;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.WatchUi;
using Toybox.Weather;

class ForerunnerFaceView extends WatchUi.WatchFace {
    // MARK: - Palette

    private const CYAN = 0x1EE3F8;
    private const DIVIDER = 0x7A8C9A;
    private const CAPTION = 0xB4B4B4;
    private const ORANGE = 0xFF8A1E;
    private const RED = 0xF0233C;
    private const GREEN = 0x4CDC2A;
    private const WEATHER_MAX_AGE = 2 * 60 * 60;   // seconds
    private const STEP_TEAL = 0x12D6C0;
    private const STEP_BLUE = 0x1E5CFF;
    private const STEP_TRACK = 0x1C2830;

    // MARK: - Layout (416×416 Forerunner 265)

    private const ARC_RADIUS = 196;
    private const ARC_WIDTH = 8;
    private const ICON_Y = 56;
    private const DATE_Y = 77;
    private const TIME_Y = 120;
    private const RULE_Y = 216;
    private const ROW_Y = 245;           // vertical center of the metric row
    private const GRAPH_LEFT = 91;
    private const GRAPH_TOP = 280;
    private const GRAPH_WIDTH = 262;
    private const GRAPH_HEIGHT = 62;
    private const CAPTION_Y = 351;

    private var _timeFont;
    private var _mediumFont;
    private var _tempFont;
    private var _smallFont;
    private var _badgeFont;
    private var _graph as HeartRateGraph;
    private var _isAsleep = false;

    function initialize() {
        WatchFace.initialize();
        _graph = new HeartRateGraph(GRAPH_WIDTH, GRAPH_HEIGHT);
    }

    function onLayout(dc) {
        _timeFont = WatchUi.loadResource(Rez.Fonts.Time);
        _mediumFont = WatchUi.loadResource(Rez.Fonts.Medium);
        _tempFont = WatchUi.loadResource(Rez.Fonts.Temp);
        _smallFont = WatchUi.loadResource(Rez.Fonts.Small);
        _badgeFont = WatchUi.loadResource(Rez.Fonts.Badge);
    }

    // Persists the heart-rate history when the face goes off screen.
    function onHide() {
        _graph.save();
    }

    function onEnterSleep() {
        _isAsleep = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() {
        _isAsleep = false;
        _graph.invalidate();
        WatchUi.requestUpdate();
    }

    function onUpdate(dc) {
        var cx = dc.getWidth() / 2;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        if (_isAsleep) {
            _graph.collectIfOlderThan(30 * 60);
            drawLowPower(dc, cx);
            return;
        }

        dc.setAntiAlias(true);
        drawArcs(dc, cx, dc.getHeight() / 2);
        drawStatusIcons(dc, cx);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, DATE_Y, _mediumFont, dateText(), Graphics.TEXT_JUSTIFY_CENTER);
        drawTimeAndTemperature(dc, cx);

        dc.setColor(DIVIDER, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(46, RULE_Y, dc.getWidth() - 46, RULE_Y);

        drawMetricRow(dc, cx);
        dc.setAntiAlias(false);

        _graph.draw(dc, GRAPH_LEFT, GRAPH_TOP, GRAPH_LEFT - 9, _smallFont);
        dc.setColor(CAPTION, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, CAPTION_Y, _smallFont, "Heart Rate (6h)", Graphics.TEXT_JUSTIFY_CENTER);
    }

    // MARK: - Sections

    // Step-goal arc across the top, 10 o'clock to 2 o'clock. It fills
    // clockwise from 10 o'clock, shading from teal toward blue as the
    // wearer approaches the goal; the unfilled remainder is a dim track.
    private function drawArcs(dc, cx, cy) {
        var r = ARC_RADIUS;
        var w = ARC_WIDTH;
        var start = 30;    // 2 o'clock
        var end = 150;     // 10 o'clock
        var sweep = end - start;

        var progressDeg = 0;
        var info = ActivityMonitor.getInfo();
        if (info.steps != null && info.stepGoal != null && info.stepGoal > 0) {
            var done = (info.steps * sweep) / info.stepGoal;
            progressDeg = done > sweep ? sweep : done;
        }

        if (progressDeg < sweep) {
            FaceDrawing.gradientArc(dc, cx, cy, r, w, start, end - progressDeg,
                [STEP_TRACK, STEP_TRACK]);
        }
        if (progressDeg > 0) {
            var tip = FaceDrawing.blend(STEP_TEAL, STEP_BLUE, progressDeg, sweep);
            FaceDrawing.gradientArc(dc, cx, cy, r, w, end - progressDeg, end, [tip, STEP_TEAL]);
        }
    }

    private function drawStatusIcons(dc, cx) {
        var settings = System.getDeviceSettings();
        var connected = settings.phoneConnected;
        var count = settings.notificationCount;
        if (connected && count > 0) {
            FaceDrawing.bluetooth(dc, cx - 29, ICON_Y);
            FaceDrawing.messageBubble(dc, cx + 21, ICON_Y + 2, count, _badgeFont);
        } else if (connected) {
            FaceDrawing.bluetooth(dc, cx, ICON_Y);
        } else if (count > 0) {
            FaceDrawing.messageBubble(dc, cx, ICON_Y + 2, count, _badgeFont);
        }
    }

    // Clock, divider and temperature, centered as one group.
    private function drawTimeAndTemperature(dc, cx) {
        var time = timeText();
        var temp = temperatureText();
        var unit = temp == null ? "" : unitText();
        if (temp == null) { temp = "--"; }

        var timeW = dc.getTextWidthInPixels(time, _timeFont);
        var tempW = dc.getTextWidthInPixels(temp, _tempFont)
            + dc.getTextWidthInPixels(unit, _smallFont) + 2;
        var gap = 16;
        var x = cx - (timeW + gap * 2 + tempW) / 2;

        dc.setColor(CYAN, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, TIME_Y, _timeFont, time, Graphics.TEXT_JUSTIFY_LEFT);
        x += timeW + gap;

        dc.setColor(DIVIDER, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(x, TIME_Y + 10, x, TIME_Y + 72);
        x += gap;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var tempTop = TIME_Y + 27;
        dc.drawText(x, tempTop, _tempFont, temp, Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(x + dc.getTextWidthInPixels(temp, _tempFont) - 1, tempTop - 1,
            _smallFont, unit, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // Battery | heart rate | recovery, each cell centered on its column.
    private function drawMetricRow(dc, cx) {
        dc.setColor(DIVIDER, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(cx - 62, ROW_Y - 19, cx - 62, ROW_Y + 19);
        dc.drawLine(cx + 58, ROW_Y - 19, cx + 58, ROW_Y + 19);

        var stats = System.getSystemStats();
        var battery = stats.batteryInDays != null
            ? stats.batteryInDays.toNumber().toString() + "d"
            : stats.battery.toNumber().toString() + "%";
        var x = cellStart(dc, cx - 119, 41, battery);
        FaceDrawing.battery(dc, x, ROW_Y - 10, stats.battery, ORANGE);
        drawValue(dc, x + 50, battery);

        var hr = heartRateText();
        x = cellStart(dc, cx - 4, 34, hr);
        FaceDrawing.heart(dc, x + 17, ROW_Y - 1, RED);
        drawValue(dc, x + 43, hr);

        var recovery = ActivityMonitor.getInfo().timeToRecovery;
        var rec = recovery == null ? "--" : recovery.toString() + "h";
        x = cellStart(dc, cx + 117, 34, rec);
        FaceDrawing.recovery(dc, x + 19, ROW_Y, GREEN);
        drawValue(dc, x + 44, rec);
    }

    private function cellStart(dc, center, iconW, text) {
        return center - (iconW + 9 + dc.getTextWidthInPixels(text, _mediumFont)) / 2;
    }

    private function drawValue(dc, x, text) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, ROW_Y - 15, _mediumFont, text, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // AMOLED always-on: only the time and date, dimmed, nudged each minute to
    // spread pixel wear.
    private function drawLowPower(dc, cx) {
        var minute = System.getClockTime().min;
        var dx = (minute % 5) * 2 - 4;
        var dy = ((minute / 5) % 3) * 3 - 3;
        dc.setColor(0x0B6E78, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx + dx, TIME_Y + dy, _timeFont, timeText(), Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(0x707070, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx + dx, DATE_Y + dy, _mediumFont, dateText(), Graphics.TEXT_JUSTIFY_CENTER);
    }

    // MARK: - Data

    private function timeText() {
        var clock = System.getClockTime();
        var hour = clock.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12 == 0 ? 12 : hour % 12;
            return hour.toString() + ":" + clock.min.format("%02d");
        }
        return hour.format("%02d") + ":" + clock.min.format("%02d");
    }

    private function dateText() {
        var date = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        return date.day_of_week + ", " + date.month + " " + date.day;
    }

    private function heartRateText() {
        var info = Activity.getActivityInfo();
        if (info != null && info.currentHeartRate != null) {
            return info.currentHeartRate.toString();
        }
        var sample = ActivityMonitor.getHeartRateHistory(1, true).next();
        if (sample != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
            return sample.heartRate.toString();
        }
        return "--";
    }

    // Current temperature in the user's units, without the unit suffix.
    // Returns null (shown as "--") when there is no reading or the reading is
    // older than WEATHER_MAX_AGE, e.g. after hours away from the phone.
    private function temperatureText() {
        var conditions = Weather.getCurrentConditions();
        if (conditions == null || conditions.temperature == null) { return null; }
        var observed = conditions.observationTime;
        if (observed == null || Time.now().value() - observed.value() > WEATHER_MAX_AGE) {
            return null;
        }
        var value = conditions.temperature;
        if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
            value = (value * 9) / 5.0 + 32;
        }
        return Math.round(value).toNumber().toString();
    }

    private function unitText() {
        return System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE
            ? "°F" : "°C";
    }
}
