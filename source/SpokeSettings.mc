import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Lang;
import Toybox.WatchUi;

class SpokeSettingsMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({ :title => Rez.Strings.AppName });
        // Option indices are the same numbers stored by settings.xml.
        addItem(new SpokeChoice(Rez.Strings.AccentTitle, "AccentColor", [
            Rez.Strings.Amber, Rez.Strings.Teal, Rez.Strings.Lime,
            Rez.Strings.IceBlue, Rez.Strings.Rose
        ]));
        addItem(new SpokeChoice(Rez.Strings.HoursTitle, "HoursStyle", [
            Rez.Strings.Gradient, Rez.Strings.Accent, Rez.Strings.White
        ]));
        addItem(new WatchUi.ToggleMenuItem(Rez.Strings.SecondsTitle, null,
            "ShowSeconds", Properties.getValue("ShowSeconds") as Boolean, null));
    }
}

// Each choice owns its property key and ordered labels. A slot picker can
// use another instance without changing either delegate.
class SpokeChoice extends WatchUi.MenuItem {
    var labels as Array<ResourceId>;

    function initialize(title, key, options as Array<ResourceId>) {
        labels = options;
        var index = Properties.getValue(key) as Number;
        MenuItem.initialize(title, labels[index], key, null);
    }

    function open() as Void {
        var menu = new WatchUi.Menu2({ :title => getLabel() });
        for (var i = 0; i < labels.size(); i++) {
            menu.addItem(new WatchUi.MenuItem(labels[i], null, i, null));
        }
        menu.setFocus(Properties.getValue(getId() as String) as Number);
        WatchUi.pushView(menu, new SpokeChoiceDelegate(self), WatchUi.SLIDE_LEFT);
    }
}

class SpokeSettingsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    static function save(item as WatchUi.MenuItem, value) as Void {
        Properties.setValue(item.getId() as String, value);
        Application.getApp().onSettingsChanged();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        if (item instanceof WatchUi.ToggleMenuItem) {
            save(item, item.isEnabled());
        } else if (item instanceof SpokeChoice) {
            item.open();
        }
    }
}

class SpokeChoiceDelegate extends WatchUi.Menu2InputDelegate {
    private var parent as SpokeChoice;

    function initialize(choice as SpokeChoice) {
        Menu2InputDelegate.initialize();
        parent = choice;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var index = item.getId() as Number;
        SpokeSettingsDelegate.save(parent, index);
        parent.setSubLabel(parent.labels[index]);
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
