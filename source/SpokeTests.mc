import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Test;
import Toybox.Time;
import Toybox.WatchUi;

// Run No Evil excludes these checks from the normal watch face build.
(:test)
function testSlotPicker(logger as Test.Logger) as Boolean {
    var saved = [] as Array<Number>;
    var labels = SlotConfig.labels();
    Test.assertEqual(16, labels.size());
    var menu = new SpokeSlotMenu();
    var root = new SpokeSettingsMenu();
    Test.assertEqual(:slots, root.getItem(3).getId());
    Test.assertEqual(:resetSlots, menu.getItem(8).getId());
    var previousColor = Properties.getValue("AccentColor");
    for (var i = 0; i < 8; i++) {
        saved.add(Properties.getValue(SlotConfig.KEYS[i]) as Number);
        Test.assertEqual(SlotConfig.TIMES[i], menu.getItem(i).getLabel());
    }
    try {
        for (var n = 0; n < 8; n++) {
            Properties.setValue(SlotConfig.KEYS[n], n % 2 == 0 ? -1 : labels.size());
        }
        menu = new SpokeSlotMenu();
        for (var j = 0; j < 8; j++) {
            Test.assertEqual(WatchUi.loadResource(labels[SlotConfig.DEFAULTS[j]]), menu.getItem(j).getSubLabel());
            SpokeSettingsDelegate.save(menu.getItem(j), RESTING + (j % 7));
        }
        menu = new SpokeSlotMenu();
        for (var k = 0; k < 8; k++) {
            Test.assertEqual(WatchUi.loadResource(labels[RESTING + (k % 7)]), menu.getItem(k).getSubLabel());
        }
        var data = new SpokeData();
        var slots = new SpokeSlots();
        var r = System.getDeviceSettings().screenWidth / 2;
        slots.layout(r);
        slots.loadSettings(data);
        data.refresh(true);
        Test.assert(slots.targetAt(r, 1, true) == null);
        Test.assertEqual(Complications.COMPLICATION_TYPE_WEEKLY_RUN_DISTANCE, slots.targetAt(r+164, r, true).getType());
        menu.restoreDefaults();
        slots.loadSettings(data);
        Test.assertEqual(Complications.COMPLICATION_TYPE_DATE, slots.targetAt(r, 1, true).getType());
        for (var p = 0; p < 8; p++) {
            Test.assertEqual(SlotConfig.DEFAULTS[p], Properties.getValue(SlotConfig.KEYS[p]));
            Test.assertEqual(WatchUi.loadResource(labels[SlotConfig.DEFAULTS[p]]), menu.getItem(p).getSubLabel());
        }
        Test.assertEqual(previousColor, Properties.getValue("AccentColor"));
    } finally {
        for (var s = 0; s < 8; s++) {
            Properties.setValue(SlotConfig.KEYS[s], saved[s]);
        }
        Application.getApp().onSettingsChanged();
    }
    return true;
}

(:test)
function testSlotUnits(logger as Test.Logger) as Boolean {
    Test.assertEqual("--", SpokeData.formatDistance(null, System.UNIT_METRIC));
    Test.assertEqual("0.0km", SpokeData.formatDistance(0, System.UNIT_METRIC));
    Test.assertEqual("12.3km", SpokeData.formatDistance(12300, System.UNIT_METRIC));
    Test.assertEqual("1.0mi", SpokeData.formatDistance(1609.344, System.UNIT_STATUTE));
    Test.assertEqual("125km", SpokeData.formatDistance(125000, System.UNIT_METRIC));
    Test.assertEqual("9999+km", SpokeData.formatDistance(10000000, System.UNIT_METRIC));
    Test.assertEqual("--", SpokeData.countText(null));
    Test.assertEqual("0", SpokeData.countText(0));
    Test.assertEqual("999k+", SpokeData.countText(1000000));
    return true;
}

(:test)
function testEverySlot(logger as Test.Logger) as Boolean {
    var settings = System.getDeviceSettings();
    var buffer = Graphics.createBufferedBitmap({
        :width => settings.screenWidth, :height => settings.screenHeight
    });
    var dc = (buffer.get() as Graphics.BufferedBitmap).getDc();
    var r = dc.getWidth() / 2;
    var slots = new SpokeSlots();
    slots.layout(r);
    var d = new SpokeData();
    d.weekday = "WED";
    d.day = "28";
    d.temperature = "-100°";
    d.condition = Toybox.Weather.CONDITION_CLEAR;
    d.notifications = 999999;
    d.stepsText = "999999";
    d.battery = 100;
    d.batteryText = "100%";
    d.heartText = "255";
    d.body = 100;
    d.bodyText = "100";
    d.sunTime = "23:58";
    d.nextIsRise = false;
    d.recoveryText = "999h";
    d.restingText = "100";
    d.stressText = "100";
    d.weeklyText = "9999+km";
    d.distanceText = "99.9mi";
    d.caloriesText = "999999";
    d.floorsText = "999999";
    var values = ["28", "-100°", "999999", "999k+", "100%", "255", "100", "23:58",
                  "999h", "9999+km", "9999+mi", "99.9mi", "99.9km", "--", "--:--"];
    for (var v = 0; v < values.size(); v++) {
        for (var size = 0; size < 2; size++) {
            var face = slots.valueFace(dc, values[v], size == 1);
            var w = dc.getTextWidthInPixels(values[v], face);
            var h = dc.getFontHeight(face);
            Test.assert(w <= (size == 1 ? 68 : 60) && h <= 24);
        }
    }
    var expected = [null, null, Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT,
        null, null, null, null, null, null, null, Complications.COMPLICATION_TYPE_STRESS,
        Complications.COMPLICATION_TYPE_WEEKLY_RUN_DISTANCE, null,
        Complications.COMPLICATION_TYPE_FLOORS_CLIMBED, Complications.COMPLICATION_TYPE_CALORIES, null];
    for (var f = 0; f <= EMPTY; f++) {
        var fields = [] as Array<Number>;
        for (var j = 0; j < 8; j++) {
            fields.add((f + j) % (EMPTY + 1));
        }
        slots.applyFields(fields, d);
        slots.draw(dc, d, 0xFFAA00);
        var id = slots.targetAt(r, 1, false);
        if (expected[f] != null) {
            Test.assertEqual(expected[f], id.getType());
        } else if (f == EMPTY || f == RESTING || f == TODAY_DISTANCE) {
            Test.assert(id == null);
        }
    }
    return true;
}

(:test)
function testSpokeRecovery(logger as Test.Logger) as Boolean {
    var data = new SpokeData();
    data.updateRecovery(null);
    Test.assertEqual("--", data.recoveryText);
    data.updateRecovery(14);
    Test.assertEqual("14h", data.recoveryText);
    data.updateRecovery(0);
    Test.assertEqual("0h", data.recoveryText);
    data.updateRecovery(null);
    Test.assertEqual("--", data.recoveryText);
    return true;
}

(:test)
function testSpokePressTargets(logger as Test.Logger) as Boolean {
    var slots = new SpokeSlots();
    var r = System.getDeviceSettings().screenWidth / 2;
    Test.assert(slots.targetAt(r, 1, true) == null);
    slots.layout(r);
    var offsets = [[0,-164], [116,-116], [164,0], [116,116],
                   [0,164], [-116,116], [-164,0], [-116,-116]];
    var expected = [
        Complications.COMPLICATION_TYPE_DATE,
        Complications.COMPLICATION_TYPE_CURRENT_WEATHER,
        Complications.COMPLICATION_TYPE_RECOVERY_TIME,
        Complications.COMPLICATION_TYPE_STEPS,
        Complications.COMPLICATION_TYPE_BATTERY,
        Complications.COMPLICATION_TYPE_HEART_RATE,
        Complications.COMPLICATION_TYPE_BODY_BATTERY,
        Complications.COMPLICATION_TYPE_SUNRISE
    ];
    for (var i = 0; i < offsets.size(); i++) {
        var id = slots.targetAt(r + offsets[i][0], r + offsets[i][1], true);
        Test.assert(id != null);
        Test.assertEqual(expected[i], id.getType());
    }
    Test.assertEqual(Complications.COMPLICATION_TYPE_SUNSET,
        slots.targetAt(r - 116, r - 116, false).getType());
    // Center, gauges, inner boundary, corners and either side of a divider.
    Test.assert(slots.targetAt(r, r, true) == null);
    Test.assert(slots.targetAt(r + 125, r, true) == null);
    Test.assert(slots.targetAt(r, r - 144, true) == null);
    Test.assert(slots.targetAt(r, r - 145, true) != null);
    Test.assert(slots.targetAt(0, 0, true) == null);
    Test.assertEqual(expected[0], slots.targetAt(r - 62, r - 150, true).getType());
    Test.assertEqual(expected[7], slots.targetAt(r - 63, r - 150, true).getType());
    var initial = Application.getApp().getInitialView() as [WatchUi.Views, WatchUi.InputDelegates];
    Test.assert(initial[1] instanceof SpokePressDelegate);
    return true;
}

(:test)
class SpokeUnavailableTarget extends SpokePressDelegate {
    var attempts = 0;

    function initialize() {
        SpokePressDelegate.initialize(new SpokeView());
    }

    protected function launch(id as Complications.Id) as Void {
        attempts++;
        throw new Lang.InvalidValueException("Target removed");
    }
}

(:test)
function testSpokeUnavailableTarget(logger as Test.Logger) as Boolean {
    var delegate = new SpokeUnavailableTarget();
    Test.assert(!delegate.openTarget(null));
    Test.assertEqual(0, delegate.attempts);
    var slots = new SpokeSlots();
    var r = System.getDeviceSettings().screenWidth / 2;
    slots.layout(r);
    Test.assert(!delegate.openTarget(slots.targetAt(r, r - 164, true)));
    Test.assertEqual(1, delegate.attempts);
    return true;
}

(:test)
function testSpokeSettings(logger as Test.Logger) as Boolean {
    var app = Application.getApp();
    var settings = app.getSettingsView() as [WatchUi.Views, WatchUi.InputDelegates];
    var menu = settings[0] as SpokeSettingsMenu;
    var delegate = settings[1] as SpokeSettingsDelegate;
    var keys = ["AccentColor", "HoursStyle"];
    for (var n = 0; n < keys.size(); n++) {
        var key = keys[n];
        var row = menu.getItem(n) as SpokeChoice;
        Test.assertEqual(key, row.getId());
        var saved = Properties.getValue(key) as Number;
        try {
            for (var i = 0; i < row.labels.size(); i++) {
                SpokeSettingsDelegate.save(row, i);
                var reopened = new SpokeSettingsMenu();
                Test.assertEqual(i, Properties.getValue(key));
                Test.assertEqual(WatchUi.loadResource(row.labels[i]), reopened.getItem(n).getSubLabel());
            }
        } finally {
            SpokeSettingsDelegate.save(row, saved);
        }
    }
    var toggle = menu.getItem(2) as WatchUi.ToggleMenuItem;
    var original = toggle.isEnabled();
    try {
        toggle.setEnabled(!original);
        delegate.onSelect(toggle);
        Test.assertEqual(!original, Properties.getValue("ShowSeconds"));
    } finally {
        toggle.setEnabled(original);
        delegate.onSelect(toggle);
    }
    return true;
}

(:test)
function testSpokePowerTransitions(logger as Test.Logger) as Boolean {
    var settings = System.getDeviceSettings();
    var buffer = Graphics.createBufferedBitmap({
        :width => settings.screenWidth, :height => settings.screenHeight
    });
    var dc = (buffer.get() as Graphics.BufferedBitmap).getDc();
    var view = new SpokeView();
    view.onLayout(dc);
    view.onUpdate(dc);
    for (var i = 0; i < 10; i++) {
        view.onEnterSleep();
        view.onUpdate(dc);
        view.onExitSleep();
        view.onUpdate(dc);
        view.onUpdate(dc);
    }
    view.onHide();
    return true;
}

(:test)
function testSpokeLowColor(logger as Test.Logger) as Boolean {
    Test.assertEqual(0xEF2020, SpokeGauges.bodyColor(24, 0xFF789D));
    Test.assertEqual(0xD6DADE, SpokeGauges.bodyColor(25, 0xFF789D));
    Test.assertEqual(0xFF789D, SpokeGauges.bodyColor(60, 0xFF789D));
    return true;
}

(:test)
class SpokeWeatherSample {
    var temperature = 10;
    var condition = null;
    var observationLocationPosition = null;
}

(:test)
function testSpokeConditions(logger as Test.Logger) as Boolean {
    var data = new SpokeData();
    var sample = new SpokeWeatherSample();
    var now = Time.now();
    data.updateConditions(sample, now, System.UNIT_METRIC);
    Test.assertEqual("10°", data.temperature);
    Test.assertEqual("--:--", data.sunTime);
    data.updateConditions(sample, now, System.UNIT_STATUTE);
    Test.assertEqual("50°", data.temperature);
    sample.temperature = null;
    data.updateConditions(sample, now, System.UNIT_METRIC);
    Test.assertEqual("--", data.temperature);
    data.sunTime = "10:08";
    data.nextIsRise = true;
    data.updateConditions(null, now, System.UNIT_METRIC);
    Test.assertEqual("--", data.temperature);
    Test.assertEqual("--:--", data.sunTime);
    Test.assert(data.nextIsRise == null);
    return true;
}

(:test)
function testSpokeHours(logger as Test.Logger) as Boolean {
    var expected = ["12", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11"];
    for (var h = 0; h < 24; h++) {
        Test.assertEqual(expected[h % 12], SpokeData.formatHour(h, false));
        Test.assertEqual(h.format("%02d"), SpokeData.formatHour(h, true));
    }
    return true;
}

(:test)
function testSpokeWideTimes(logger as Test.Logger) as Boolean {
    var settings = System.getDeviceSettings();
    var buffer = Graphics.createBufferedBitmap({
        :width => settings.screenWidth, :height => settings.screenHeight
    });
    var dc = (buffer.get() as Graphics.BufferedBitmap).getDc();
    var hours = WatchUi.loadResource(Rez.Fonts.SpokeSolid) as Graphics.FontType;
    var minutes = WatchUi.loadResource(Rez.Fonts.SpokeOutline) as Graphics.FontType;
    var r = dc.getWidth() / 2;
    var widestSecond = 0;
    for (var i = 0; i < 60; i++) {
        var width = dc.getTextWidthInPixels(i.format("%02d"), Graphics.FONT_XTINY);
        if (width > widestSecond) { widestSecond = width; }
    }
    // The gauge ends at 44.3 degrees and its inner radius exceeds 57% of r.
    // These conservative bounds include a margin for antialiasing.
    var gaugeX = r * 40 / 100;
    var inner = r * 57 / 100;
    var pairs = [["10", "08"], ["23", "58"]];
    for (var j = 0; j < pairs.size(); j++) {
        var half = dc.getTextWidthInPixels(pairs[j][1], minutes) / 2;
        Test.assert(half < gaugeX);
        Test.assert(dc.getTextWidthInPixels(pairs[j][0], hours) / 2 < gaugeX);
        var right = half + r / 100 + widestSecond;
        var bottom = r / 6 + (dc.getFontHeight(Graphics.FONT_XTINY) + 1) / 2;
        Test.assert(right * right + bottom * bottom < inner * inner);
    }
    return true;
}
