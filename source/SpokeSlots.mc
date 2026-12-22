import Toybox.Graphics;
import Toybox.Lang;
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
    private var fonts as Array<Graphics.FontType> = [];
    private var innerLimit;
    private var outerLimit;

    function layout(r) as Void {
        radius = r;
        dividers = [];
        slotRadius = r * 79 / 100;
        diagonal = Math.round(slotRadius / Math.sqrt(2)).toNumber();
        innerLimit = r * 68 / 100;
        outerLimit = r * 91 / 100;
        var inner = r * 70 / 100;
        var outer = r;
        fonts = [];
        if (Graphics has :getVectorFont) {
            var sizes = [115, 100, 90, 80, 70, 60];
            for (var f = 0; f < sizes.size(); f++) {
                var font = Graphics.getVectorFont({
                    :face => "RobotoCondensedBold", :size => r * sizes[f] / 1000
                });
                if (font != null) {
                    fonts.add(font);
                }
            }
        }
        if (fonts.size() == 0) {
            fonts = [Graphics.FONT_TINY, Graphics.FONT_XTINY];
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
        var color = d.body == null ? GREY :
            (d.body >= 60 ? accent : (d.body >= 25 ? 0xD6DADE : LOW));
        pair(dc, x, y, "BB", GREY, d.bodyText, color);
    }

    private function drawSun(dc, d, x, y) {
        pair(dc, x, y, d.sunLabel, GREY, d.sunTime, WHITE);
    }

    private function pair(dc, x, y, label, labelColor, value, valueColor) {
        // Stagger diagonal rows along the tangent so both stay in the ring.
        var dy = radius / 20;
        var dx = 0;
        if (x != radius && y != radius) {
            dx = (x > radius) == (y > radius) ? dy : -dy;
        }
        text(dc, x + dx, y - dy, label, labelColor, 1);
        text(dc, x - dx, y + dy, value, valueColor, 0);
    }

    private function text(dc, x, y, str, color, first) {
        var dx = x > radius ? x - radius : radius - x;
        var dy = y > radius ? y - radius : radius - y;
        if (first >= fonts.size()) {
            first = 0;
        }
        var font = fonts[first];
        for (var i = first; i < fonts.size(); i++) {
            font = fonts[i];
            var w = (dc.getTextWidthInPixels(str, font) + 1) / 2;
            var h = (dc.getFontHeight(font) + 1) / 2;
            var nearX = dx > w ? dx - w : 0;
            var nearY = dy > h ? dy - h : 0;
            if (nearX * nearX + nearY * nearY >= innerLimit * innerLimit &&
                    (dx+w)*(dx+w) + (dy+h)*(dy+h) <= outerLimit * outerLimit) {
                break;
            }
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, str, CENTER);
    }
}
