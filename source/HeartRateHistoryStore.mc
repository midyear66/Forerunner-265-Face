using Toybox.ActivityMonitor;
using Toybox.Application;
using Toybox.Lang;
using Toybox.Time;

// Rolling heart-rate history in fixed time bins, kept across restarts.
//
// The system history that Connect IQ exposes holds only a few hours of samples
// and is cleared on a power cycle, so it alone can't fill the graph window.
// Each update averages the system samples into absolute-time bins and merges
// them into this store; bins the system has already dropped are kept from
// earlier updates, and bins older than the window are pruned.
class HeartRateHistoryStore {
    private const STORAGE_KEY = "hrBins";
    private const SAVE_INTERVAL = 30 * 60;
    private const MAX_BRIDGED_GAP = 6;     // bins; short gaps are interpolated

    private var _count as Lang.Number;
    private var _binSeconds as Lang.Number;
    private var _bins as Lang.Dictionary;
    private var _savedAt as Lang.Number = 0;
    private var _dirty = false;

    // `count` bins spanning `windowSeconds`; the newest bin is the current one.
    function initialize(count as Lang.Number, windowSeconds as Lang.Number) {
        _count = count;
        _binSeconds = windowSeconds / (count - 1);
        var stored = Application.Storage.getValue(STORAGE_KEY);
        _bins = stored instanceof Lang.Dictionary ? stored : {};
    }

    // Merges the latest system samples and returns `count` averages, oldest
    // first, with null where there is no data.
    function update(now as Lang.Number) as Lang.Array {
        var firstBin = now / _binSeconds - (_count - 1);
        var sums = new [_count];
        var counts = new [_count];
        for (var i = 0; i < _count; i += 1) { sums[i] = 0; counts[i] = 0; }

        var iterator = ActivityMonitor.getHeartRateHistory(
            new Time.Duration(_count * _binSeconds), false);
        var sample = iterator.next();
        while (sample != null) {
            var hr = sample.heartRate;
            if (hr != ActivityMonitor.INVALID_HR_SAMPLE && sample.when != null) {
                var index = sample.when.value() / _binSeconds - firstBin;
                if (index >= 0 && index < _count) {
                    sums[index] += hr;
                    counts[index] += 1;
                }
            }
            sample = iterator.next();
        }

        var points = new [_count];
        for (var j = 0; j < _count; j += 1) {
            var bin = firstBin + j;
            if (counts[j] > 0) {
                var avg = sums[j] / counts[j];
                points[j] = avg;
                if (_bins[bin] != avg) {
                    _bins[bin] = avg;
                    _dirty = true;
                }
            } else {
                points[j] = _bins[bin];
            }
        }

        prune(firstBin);
        bridgeGaps(points);
        if (_dirty && now - _savedAt >= SAVE_INTERVAL) { save(now); }
        return points;
    }

    // Writes the bins to storage if anything changed since the last save.
    function save(now as Lang.Number) {
        if (!_dirty) { return; }
        Application.Storage.setValue(STORAGE_KEY, _bins);
        _savedAt = now;
        _dirty = false;
    }

    private function prune(firstBin as Lang.Number) {
        var keys = _bins.keys();
        for (var i = 0; i < keys.size(); i += 1) {
            var key = keys[i] as Lang.Number;
            if (key < firstBin) {
                _bins.remove(key);
                _dirty = true;
            }
        }
    }

    // Linearly fills runs of up to MAX_BRIDGED_GAP empty bins between two
    // known values, so sparse sampling doesn't break the line.
    private function bridgeGaps(points as Lang.Array) {
        var last = -1;
        for (var i = 0; i < points.size(); i += 1) {
            if (points[i] == null) { continue; }
            var gap = i - last - 1;
            if (last >= 0 && gap > 0 && gap <= MAX_BRIDGED_GAP) {
                for (var k = 1; k <= gap; k += 1) {
                    points[last + k] = points[last] + ((points[i] - points[last]) * k) / (gap + 1);
                }
            }
            last = i;
        }
    }
}
