import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Math;

class SpokeSlots {
    enum Field {
        DATE, WEATHER, NOTIFICATIONS, STEPS, BATTERY, HEART, BODY, SUN
    }

    // Unit directions clockwise from noon, independent of field selection.
    private const POSITIONS = [
        [0, -1], [1, -1], [1, 0], [1, 1],
        [0, 1], [-1, 1], [-1, 0], [-1, -1]
    ];
    private const FIELDS = [
        DATE, WEATHER, NOTIFICATIONS, STEPS, BATTERY, HEART, BODY, SUN
    ];

    private const GREY = 0x9CA4AD;
    private const LOW = 0xFF817C;
    private const WHITE = Graphics.COLOR_WHITE;
    private const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private var radius;
    private var dividers as Array<Array<Numeric>> = [];
    private var accent;
    private var slotRadius;
    private var diagonal;
    private var labelFont;
    private var valueFont;
    private var outerLimit;

    function layout(r) as Void {
        radius = r;
        dividers = [];
        slotRadius = r * 79 / 100;
        diagonal = Math.round(slotRadius / Math.sqrt(2)).toNumber();
        outerLimit = r - (r * 87 / 1000);
        var inner = r * 70 / 100;
        var outer = r;
        valueFont = WatchUi.loadResource(Rez.Fonts.SpokeValues) as Graphics.FontType;
        labelFont = null;
        if (Graphics has :getVectorFont) {
            labelFont = Graphics.getVectorFont({
                :face => "RobotoCondensedBold", :size => r * 70 / 1000
            });
        }
        if (labelFont == null) {
            labelFont = Graphics.FONT_XTINY;
        }
        for (var i = 0; i < POSITIONS.size(); i++) {
            var angle = (i + 0.5) * 2 * Math.PI / POSITIONS.size();
            var dx = Math.sin(angle);
            var dy = -Math.cos(angle);
            dividers.add([r + inner * dx, r + inner * dy, r + outer * dx, r + outer * dy]);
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
            switch (FIELDS[j]) {
                case DATE: drawDate(dc, data, x, y); break;
                case WEATHER: drawWeather(dc, data, x, y); break;
                case NOTIFICATIONS: drawNotifications(dc, data, x, y); break;
                case STEPS: drawSteps(dc, data, x, y); break;
                case BATTERY: drawBattery(dc, data, x, y); break;
                case HEART: drawHeart(dc, data, x, y); break;
                case BODY: drawBody(dc, data, x, y); break;
                case SUN: drawSun(dc, data, x, y); break;
            }
        }
    }

    private function drawDate(dc, d, x, y) {
        pair(dc, x, y, d.weekday, GREY, d.day, accent);
    }

    private function drawWeather(dc, d, x, y) {
        pair(dc, x, y, d.weatherLabel, GREY, d.temperature, WHITE);
    }

    private function drawNotifications(dc, d, x, y) {
        pair(dc, x, y, "MSG", d.notifications > 0 ? accent : GREY, d.notifications.toString(), WHITE);
    }

    private function drawSteps(dc, d, x, y) {
        pair(dc, x, y, "STP", GREY, d.stepsText, WHITE);
    }

    private function drawBattery(dc, d, x, y) {
        var low = d.battery != null && d.battery < 20;
        pair(dc, x, y, "BAT", low ? LOW : GREY, d.batteryText, WHITE);
    }

    private function drawHeart(dc, d, x, y) {
        pair(dc, x, y, "HR", GREY, d.heartText, WHITE);
    }

    private function drawBody(dc, d, x, y) {
        var color = SpokeGauges.bodyColor(d.body, accent);
        pair(dc, x, y, "BB", GREY, d.bodyText, color);
    }

    private function drawSun(dc, d, x, y) {
        pair(dc, x, y, d.sunLabel, GREY, d.sunTime, WHITE);
    }

    private function pair(dc, x, y, label, labelColor, value, valueColor) {
        var above = radius * 7 / 100;
        var below = radius / 40;
        var labelWidth = (dc.getTextWidthInPixels(label, labelFont) + 1) / 2;
        var valueWidth = (dc.getTextWidthInPixels(value, valueFont) + 1) / 2;
        var labelHeight = (dc.getFontHeight(labelFont) + 1) / 2;
        var valueHeight = (dc.getFontHeight(valueFont) + 1) / 2;

        // Move the whole pair radially, one pixel per axis at a time.
        var diagonalSlot = x != radius && y != radius;
        var maxShift = diagonalSlot ? radius * 27 / 1000 : radius / 25;
        var dx = x == radius ? 0 : (x > radius ? -1 : 1);
        var dy = y == radius ? 0 : (y > radius ? -1 : 1);
        for (var i = 0; i < maxShift; i++) {
            if (fits(x, y - above, labelWidth, labelHeight) &&
                    fits(x, y + below, valueWidth, valueHeight)) {
                break;
            }
            x += dx;
            y += dy;
        }
        dc.setColor(labelColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - above, labelFont, label, CENTER);
        dc.setColor(valueColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + below, valueFont, value, CENTER);
    }

    private function fits(x, y, halfWidth, halfHeight) {
        var dx = (x > radius ? x - radius : radius - x) + halfWidth;
        var dy = (y > radius ? y - radius : radius - y) + halfHeight;
        return dx * dx + dy * dy <= outerLimit * outerLimit;
    }
}
