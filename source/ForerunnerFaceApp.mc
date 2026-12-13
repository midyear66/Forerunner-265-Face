using Toybox.Application;
using Toybox.WatchUi;

class ForerunnerFaceApp extends Application.AppBase {
    private var _view = null;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        _view = new ForerunnerFaceView();
        return [ _view, new ForerunnerFaceDelegate() ];
    }

    function onStop(state) {
        if (_view != null) { _view.onHide(); }
    }
}
