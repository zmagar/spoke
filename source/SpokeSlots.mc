import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

class SpokeSlots {
    // Unit directions clockwise from noon, independent of field selection.
    private const POSITIONS = [
        [0, -1], [1, -1], [1, 0], [1, 1],
        [0, 1], [-1, 1], [-1, 0], [-1, -1]
    ];
    private var fields as Array<Number> = SlotConfig.DEFAULTS;

    // Key by field, never by position. The sun field follows the displayed event.
    private const TYPES = {
        DATE => [Complications.COMPLICATION_TYPE_DATE],
        WEATHER => [Complications.COMPLICATION_TYPE_CURRENT_WEATHER],
        NOTIFICATIONS => [Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT],
        RECOVERY => [Complications.COMPLICATION_TYPE_RECOVERY_TIME],
        STEPS => [Complications.COMPLICATION_TYPE_STEPS],
        BATTERY => [Complications.COMPLICATION_TYPE_BATTERY],
        HEART => [Complications.COMPLICATION_TYPE_HEART_RATE],
        BODY => [Complications.COMPLICATION_TYPE_BODY_BATTERY],
        STRESS => [Complications.COMPLICATION_TYPE_STRESS],
        WEEKLY_RUN => [Complications.COMPLICATION_TYPE_WEEKLY_RUN_DISTANCE],
        FLOORS => [Complications.COMPLICATION_TYPE_FLOORS_CLIMBED],
        CALORIES => [Complications.COMPLICATION_TYPE_CALORIES],
        SUN => [Complications.COMPLICATION_TYPE_SUNRISE, Complications.COMPLICATION_TYPE_SUNSET]
    };
    private var ids = {};
    private var ringStart;

    private const GREY = 0x9CA4AD;
    private const WHITE = Graphics.COLOR_WHITE;
    private const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private var radius;
    private var dividers as Array<Array<Numeric>> = [];
    private var accent;
    private var slotRadius;
    private var diagonal;
    private var icons = new SpokeIcons();
    private var weekdayFont;
    private var fonts as Array<Graphics.FontType> = [];
    private var outerLimit;

    function initialize() {
        if (!(Toybox has :Complications) || !(Complications has :exitTo)) {
            return;
        }
        var groups = TYPES.values();
        for (var i = 0; i < groups.size(); i++) {
            var types = groups[i] as Array;
            for (var j = 0; j < types.size(); j++) {
                ids.put(types[j], null);
            }
        }
        try {
            var entries = Complications.getComplications();
            for (var entry = entries.next(); entry != null; entry = entries.next()) {
                var id = entry.complicationId;
                if (id != null && ids.hasKey(id.getType())) {
                    ids.put(id.getType(), id);
                }
            }
        } catch (e instanceof Lang.Exception) {
            // The face still runs with whatever native targets were discovered.
        }
    }

    function loadSettings(data) as Void {
        var selected = [] as Array<Number>;
        for (var i = 0; i < POSITIONS.size(); i++) {
            selected.add(SlotConfig.selection(SlotConfig.KEYS[i], EMPTY + 1, SlotConfig.DEFAULTS[i]));
        }
        applyFields(selected, data);
    }

    function applyFields(selected as Array<Number>, data) as Void {
        fields = selected;
        data.configureExtras(fields.indexOf(RESTING) >= 0, fields.indexOf(WEEKLY_RUN) >= 0 ?
            ids.get(Complications.COMPLICATION_TYPE_WEEKLY_RUN_DISTANCE) : null);
    }

    function targetAt(x, y, nextIsRise) {
        if (radius == null) {
            return null;
        }
        var dx = x - radius;
        var dy = y - radius;
        var distanceSquared = dx * dx + dy * dy;
        if (distanceSquared < ringStart * ringStart || distanceSquared > radius * radius) {
            return null;
        }
        // Measure clockwise from noon and round to the nearest slot center.
        var count = POSITIONS.size();
        var sector = Math.atan2(dx, -dy) * count / (2 * Math.PI);
        var index = (sector + count + 0.5).toNumber() % count;
        var field = fields[index];
        var types = TYPES.get(field) as Array or Null;
        if (types == null) {
            return null;
        }
        var choice = field == SUN && nextIsRise == false ? 1 : 0;
        return ids.get(types[choice]);
    }

    function layout(r) as Void {
        radius = r;
        dividers = [];
        slotRadius = r * 79 / 100;
        diagonal = Math.round(slotRadius / Math.sqrt(2)).toNumber();
        outerLimit = r - (r * 60 / 1000);
        ringStart = r * 70 / 100;
        var outer = r;
        weekdayFont = font(r * 75 / 1000);
        fonts = [font(r * 116 / 1000), font(r * 97 / 1000),
                 font(r * 82 / 1000), font(r * 68 / 1000), font(r * 58 / 1000)];
        for (var i = 0; i < POSITIONS.size(); i++) {
            var angle = (i + 0.5) * 2 * Math.PI / POSITIONS.size();
            var dx = Math.sin(angle);
            var dy = -Math.cos(angle);
            dividers.add([r + ringStart * dx, r + ringStart * dy, r + outer * dx, r + outer * dy]);
        }
    }

    function draw(dc, data, color) as Void {
        accent = color;
        dc.setColor(0x41474E, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(radius / 200);
        dc.setAntiAlias(true);
        for (var i = 0; i < dividers.size(); i++) {
            var line = dividers[i];
            dc.drawLine(line[0], line[1], line[2], line[3]);
        }
        dc.setAntiAlias(false);

        for (var j = 0; j < POSITIONS.size(); j++) {
            var pos = POSITIONS[j];
            var offset = pos[0] != 0 && pos[1] != 0 ? diagonal : slotRadius;
            var x = radius + pos[0] * offset;
            var y = radius + pos[1] * offset;
            switch (fields[j]) {
                case DATE: drawDate(dc, data, x, y); break;
                case WEATHER: drawWeather(dc, data, x, y); break;
                case NOTIFICATIONS: drawNotifications(dc, data, x, y); break;
                case RECOVERY: drawRecovery(dc, data, x, y); break;
                case STEPS: drawSteps(dc, data, x, y); break;
                case BATTERY: drawBattery(dc, data, x, y); break;
                case HEART: drawHeart(dc, data, x, y); break;
                case BODY: drawBody(dc, data, x, y); break;
                case SUN: drawSun(dc, data, x, y); break;
                case RESTING: pair(dc, x, y, Rez.Drawables.Resting, GREY, data.restingText, WHITE, null); break;
                case STRESS: pair(dc, x, y, Rez.Drawables.Stress, GREY, data.stressText, WHITE, null); break;
                case WEEKLY_RUN: pair(dc, x, y, Rez.Drawables.WeeklyRun, GREY, data.weeklyText, WHITE, null); break;
                case TODAY_DISTANCE: pair(dc, x, y, Rez.Drawables.TodayDistance, GREY, data.distanceText, WHITE, null); break;
                case FLOORS: pair(dc, x, y, Rez.Drawables.Floors, GREY, data.floorsText, WHITE, null); break;
                case CALORIES: pair(dc, x, y, Rez.Drawables.Calories, GREY, data.caloriesText, WHITE, null); break;
                case EMPTY: break;
            }
        }
    }

    private function font(size) {
        if (Graphics has :getVectorFont) {
            var face = Graphics.getVectorFont({ :face => "Swiss721Bold", :size => size });
            if (face != null) {
                return face;
            }
        }
        return Graphics.FONT_XTINY;
    }

    private function drawDate(dc, d, x, y) {
        pair(dc, x, y, :day, GREY, d.day, accent, d.weekday);
    }

    private function drawWeather(dc, d, x, y) {
        var icon = icons.weather(d.condition, d.nextIsRise);
        pair(dc, x, y, icon, GREY, d.temperature, WHITE, null);
    }

    private function drawNotifications(dc, d, x, y) {
        pair(dc, x, y, :bell, d.notifications > 0 ? accent : GREY, SpokeData.countText(d.notifications), WHITE, null);
    }

    private function drawRecovery(dc, d, x, y) {
        pair(dc, x, y, Rez.Drawables.Recovery, GREY, d.recoveryText, WHITE, null);
    }

    private function drawSteps(dc, d, x, y) {
        pair(dc, x, y, Rez.Drawables.Steps, GREY, d.stepsText, WHITE, null);
    }

    private function drawBattery(dc, d, x, y) {
        var low = d.battery != null && d.battery < 20;
        pair(dc, x, y, :battery, low ? LOW_BATTERY_RED : GREY, d.batteryText, WHITE, d.battery);
    }

    private function drawHeart(dc, d, x, y) {
        pair(dc, x, y, Rez.Drawables.Heart, GREY, d.heartText, WHITE, null);
    }

    private function drawBody(dc, d, x, y) {
        var color = SpokeGauges.bodyColor(d.body, accent);
        pair(dc, x, y, Rez.Drawables.Energy, GREY, d.bodyText, color, null);
    }

    private function drawSun(dc, d, x, y) {
        var icon = d.nextIsRise == null ? null :
            (d.nextIsRise ? Rez.Drawables.Sunrise : Rez.Drawables.Sunset);
        pair(dc, x, y, icon, GREY, d.sunTime, WHITE, null);
    }

    private function pair(dc, x, y, icon, iconColor, value, valueColor, detail) {
        var half = radius / 20;
        var above = radius * 7 / 100;
        var below = radius * 6 / 100;
        if (y < radius && x != radius) {
            // Keep the upper values clear of the tips of both gauges.
            above += radius / 40;
            below -= radius / 40;
        }
        var labelWidth = icon == :day ? (dc.getTextWidthInPixels(detail, weekdayFont) + 1) / 2 : half;
        var labelHeight = icon == :day ? (dc.getFontHeight(weekdayFont) + 1) / 2 : half;
        var face = valueFace(dc, value, x == radius || y < radius);
        var diagonalSlot = x != radius && y != radius;
        var maxShift = diagonalSlot ? radius * 27 / 1000 : radius / 25;
        var dx = x == radius ? 0 : (x > radius ? -1 : 1);
        var dy = y == radius ? 0 : (y > radius ? -1 : 1);

        var valueWidth = (dc.getTextWidthInPixels(value, face) + 1) / 2;
        var valueHeight = (dc.getFontHeight(face) + 1) / 2;
        for (var i = 0; i < maxShift; i++) {
            if (fits(x, y - above, labelWidth, labelHeight) &&
                    fits(x, y + below, valueWidth, valueHeight)) {
                break;
            }
            x += dx;
            y += dy;
        }
        if (icon == :day) {
            dc.setColor(iconColor, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, y - above, weekdayFont, detail, CENTER);
        } else {
            icons.draw(dc, icon, x, y - above, half, iconColor, detail);
        }
        dc.setColor(valueColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + below, face, value, CENTER);
    }

    // A 60 x 24 box at the innermost lower diagonal has its far corner
    // at (141,135) relative to center, just inside the 196 px safe radius.
    function valueFace(dc, value, wide) {
        // Upper diagonals and the vertical axis have room for 68 px.
        var maxWidth = radius * (wide ? 33 : 29) / 100;
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getTextWidthInPixels(value, fonts[i]) <= maxWidth &&
                    dc.getFontHeight(fonts[i]) <= radius * 116 / 1000) {
                return fonts[i];
            }
        }
        return fonts[fonts.size() - 1];
    }

    private function fits(x, y, halfWidth, halfHeight) {
        var dx = (x > radius ? x - radius : radius - x) + halfWidth;
        var dy = (y > radius ? y - radius : radius - y) + halfHeight;
        return dx * dx + dy * dy <= outerLimit * outerLimit;
    }
}
