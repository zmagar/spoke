import Toybox.Complications;
import Toybox.Lang;
import Toybox.WatchUi;

class SpokePressDelegate extends WatchUi.WatchFaceDelegate {
    private var face as SpokeView;

    function initialize(view as SpokeView) {
        WatchFaceDelegate.initialize();
        face = view;
    }

    function onPress(clickEvent as WatchUi.ClickEvent) as Boolean {
        var point = clickEvent.getCoordinates();
        return openTarget(face.targetAt(point[0], point[1]));
    }

    function openTarget(id as Complications.Id or Null) as Boolean {
        if (id == null) {
            return false;
        }
        try {
            launch(id);
            return true;
        } catch (e instanceof Lang.Exception) {
            // An advertised target can become unavailable before the press.
            return false;
        }
    }

    protected function launch(id as Complications.Id) as Void {
        Complications.exitTo(id);
    }
}
