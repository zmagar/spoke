import Toybox.Application;
import Toybox.WatchUi;

class SpokeApp extends Application.AppBase {
    private var face;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        face = new SpokeView();
        return [face];
    }

    function onSettingsChanged() as Void {
        if (face != null) {
            face.loadSettings();
            WatchUi.requestUpdate();
        }
    }
}
