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
        ], 0));
        addItem(new SpokeChoice(Rez.Strings.HoursTitle, "HoursStyle", [
            Rez.Strings.Gradient, Rez.Strings.Accent, Rez.Strings.White
        ], 0));
        addItem(new WatchUi.ToggleMenuItem(Rez.Strings.SecondsTitle, null,
            "ShowSeconds", Properties.getValue("ShowSeconds") as Boolean, null));
        addItem(new WatchUi.MenuItem(Rez.Strings.SlotsTitle, null, :slots, null));
    }
}

// The numeric indices are persisted. Append new fields without renumbering.
enum SpokeField {
    DATE, WEATHER, NOTIFICATIONS, STEPS, BATTERY, HEART, BODY, SUN, RECOVERY,
    RESTING, STRESS, WEEKLY_RUN, TODAY_DISTANCE, FLOORS, CALORIES, EMPTY
}

module SlotConfig {
    const KEYS = ["Slot1", "Slot2", "Slot3", "Slot4", "Slot5", "Slot6", "Slot7", "Slot8"];
    const TIMES = ["12:00", "1:30", "3:00", "4:30", "6:00", "7:30", "9:00", "10:30"];
    const DEFAULTS = [DATE, WEATHER, RECOVERY, STEPS, BATTERY, HEART, BODY, SUN];

    function labels() as Array<ResourceId> {
        return [
            Rez.Strings.FieldDayDate, Rez.Strings.FieldWeather,
            Rez.Strings.FieldNotifications, Rez.Strings.FieldSteps,
            Rez.Strings.FieldWatchBattery, Rez.Strings.FieldHeartRate,
            Rez.Strings.FieldBodyBattery, Rez.Strings.FieldSunEvent,
            Rez.Strings.FieldRecovery, Rez.Strings.FieldResting,
            Rez.Strings.FieldStress, Rez.Strings.FieldWeeklyRun,
            Rez.Strings.FieldTodayDistance, Rez.Strings.FieldFloors,
            Rez.Strings.FieldCalories, Rez.Strings.FieldEmpty
        ];
    }

    function selection(key, count, fallback) as Number {
        var value = Properties.getValue(key);
        return value instanceof Number && value >= 0 && value < count ? value : fallback;
    }
}

class SpokeSlotMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({ :title => Rez.Strings.SlotsTitle });
        var fields = SlotConfig.labels();
        for (var i = 0; i < SlotConfig.KEYS.size(); i++) {
            addItem(new SpokeChoice(SlotConfig.TIMES[i], SlotConfig.KEYS[i], fields, SlotConfig.DEFAULTS[i]));
        }
        addItem(new WatchUi.MenuItem(Rez.Strings.ResetSlots, null, :resetSlots, null));
    }

    function restoreDefaults() as Void {
        for (var i = 0; i < SlotConfig.KEYS.size(); i++) {
            var index = SlotConfig.DEFAULTS[i];
            Properties.setValue(SlotConfig.KEYS[i], index);
            var row = getItem(i) as SpokeChoice;
            row.setSubLabel(row.labels[index]);
        }
        Application.getApp().onSettingsChanged();
    }
}

class SpokeChoice extends WatchUi.MenuItem {
    var labels as Array<ResourceId>;
    private var fallback;

    function initialize(title, key, options as Array<ResourceId>, defaultIndex) {
        labels = options;
        fallback = defaultIndex;
        var index = SlotConfig.selection(key, labels.size(), fallback);
        MenuItem.initialize(title, labels[index], key, null);
    }

    function open() as Void {
        var menu = new WatchUi.Menu2({ :title => getLabel() });
        for (var i = 0; i < labels.size(); i++) {
            menu.addItem(new WatchUi.MenuItem(labels[i], null, i, null));
        }
        menu.setFocus(SlotConfig.selection(getId() as String, labels.size(), fallback));
        WatchUi.pushView(menu, new SpokeChoiceDelegate(self), WatchUi.SLIDE_LEFT);
    }
}

class SpokeSettingsDelegate extends WatchUi.Menu2InputDelegate {
    var slotMenu as SpokeSlotMenu or Null;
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
        } else if (item.getId() == :slots) {
            var delegate = new SpokeSettingsDelegate();
            var menu = new SpokeSlotMenu();
            delegate.slotMenu = menu;
            WatchUi.pushView(menu, delegate, WatchUi.SLIDE_LEFT);
        } else if (item.getId() == :resetSlots && slotMenu != null) {
            slotMenu.restoreDefaults();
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
