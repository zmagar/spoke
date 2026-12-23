import Toybox.Graphics;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class SpokeView extends WatchUi.WatchFace {
    private const AMBER = 0xFFAA00;
    private var solid;
    private var outline;
    private var sleepFont;
    private var sleeping = false;
    private var data = new SpokeData();
    private var slots = new SpokeSlots();
    private var gauges = new SpokeGauges();
    private var refreshOnWake = true;

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc as Graphics.Dc) as Void {
        solid = WatchUi.loadResource(Rez.Fonts.SpokeSolid) as Graphics.FontType;
        outline = WatchUi.loadResource(Rez.Fonts.SpokeOutline) as Graphics.FontType;
        sleepFont = WatchUi.loadResource(Rez.Fonts.SpokeSleep) as Graphics.FontType;
        slots.layout(dc.getWidth() / 2);
        gauges.layout(dc.getWidth() / 2);
    }

    function onEnterSleep() as Void {
        sleeping = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        sleeping = false;
        refreshOnWake = true;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        // Protect every sleeping frame on epix2, including simulator sleep.
        if (sleeping) {
            drawAlwaysOn(dc);
            return;
        }
        var clock = System.getClockTime();
        data.refresh(refreshOnWake);
        refreshOnWake = false;
        var use24 = data.use24;
        var hour = use24 ? clock.hour : (clock.hour + 11) % 12 + 1;
        var minutes = clock.min.format("%02d");
        var center = dc.getWidth() / 2;
        var gap = center / 100;
        var height = dc.getFontHeight(solid);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        slots.draw(dc, data, AMBER);
        gauges.draw(dc, data, AMBER);
        drawHours(dc, hour.format(use24 ? "%02d" : "%d"), center, center - gap - height, height);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(center, center + gap, outline, minutes, Graphics.TEXT_JUSTIFY_CENTER);

        var x = center + dc.getTextWidthInPixels(minutes, outline) / 2 + gap;
        // Keep the seconds inside the right gauge's inner edge.
        var secondsY = center + center / 6;
        dc.setColor(AMBER, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, secondsY, Graphics.FONT_XTINY, clock.sec.format("%02d"),
                    Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawAlwaysOn(dc) {
        var now = Time.now();
        var phase = (now.value() / 60) % 4;
        var date = Gregorian.info(now, Time.FORMAT_MEDIUM);
        var use24 = System.getDeviceSettings().is24Hour;
        var hour = use24 ? date.hour : (date.hour + 11) % 12 + 1;
        var shortDate = (date.day.toString() + " " + date.month).toUpper();

        var width = dc.getWidth();
        var center = width / 2;
        var shift = width / 100;
        var x = center + ((phase == 0 || phase == 3) ? -shift : shift);
        var y = center + (phase < 2 ? -shift : shift);
        var height = dc.getFontHeight(sleepFont);
        var gap = width / 100;
        var dateGap = width / 40;
        var top = y - height - (gap + dateGap + dc.getFontHeight(Graphics.FONT_TINY)) / 2;
        var minuteTop = top + height + gap;

        dc.setAntiAlias(false);
        dc.setColor(0xC0C4C8, Graphics.COLOR_BLACK);
        dc.clear();
        dc.drawText(x, top, sleepFont, hour.format(use24 ? "%02d" : "%d"), Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(x, minuteTop, sleepFont, date.min.format("%02d"), Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(0x9CA4AD, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, minuteTop + height + dateGap, Graphics.FONT_TINY, shortDate, Graphics.TEXT_JUSTIFY_CENTER);

        // Use physical screen rows, independent of the glyph and its shift.
        // In any four consecutive minutes every row is black at least once.
        dc.setPenWidth(1);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        for (var row = phase; row < width; row += 4) {
            dc.drawLine(0, row, width - 1, row);
        }
    }

    private function drawHours(dc, hours, cx, top, height) {
        // Keep the glyphs fixed and tint successive horizontal strips toward white.
        var band = height / 52;
        for (var y = 0; y < height; y += band) {
            var tint = 200 * y / (height - band);
            var color = AMBER + ((tint / 3) << 8) + tint;
            dc.setClip(0, top + y, cx * 2, band);
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, top, solid, hours, Graphics.TEXT_JUSTIFY_CENTER);
        }
        dc.clearClip();
    }
}
