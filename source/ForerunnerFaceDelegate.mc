using Toybox.Complications;
using Toybox.Lang;
using Toybox.WatchUi;

// Touch-and-hold on the heart-rate graph opens the watch's native heart-rate
// page. Connect IQ cannot open the Broadcast Heart Rate screen directly; the
// heart-rate complication's page is the closest system screen it can reach.
class ForerunnerFaceDelegate extends WatchUi.WatchFaceDelegate {
    // Graph, its min/max labels and caption (416×416 coordinates).
    private const HIT_LEFT = 50;
    private const HIT_RIGHT = 366;
    private const HIT_TOP = 270;
    private const HIT_BOTTOM = 380;

    function initialize() {
        WatchFaceDelegate.initialize();
    }

    function onPress(clickEvent as WatchUi.ClickEvent) as Lang.Boolean {
        var point = clickEvent.getCoordinates();
        var x = point[0];
        var y = point[1];
        if (x < HIT_LEFT || x > HIT_RIGHT || y < HIT_TOP || y > HIT_BOTTOM) {
            return false;
        }
        Complications.exitTo(new Complications.Id(Complications.COMPLICATION_TYPE_HEART_RATE));
        return true;
    }
}
