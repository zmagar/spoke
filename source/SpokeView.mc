import Toybox.Graphics;
import Toybox.System;
import Toybox.WatchUi;

class SpokeView extends WatchUi.WatchFace {
    private const AMBER = 0xFFAA00;
    private var solid;
    private var outline;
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
        slots.layout(dc.getWidth() / 2);
        gauges.layout(dc.getWidth() / 2);
    }

    function onEnterSleep() as Void {
        sleeping = true;
    }

    function onExitSleep() as Void {
        sleeping = false;
        refreshOnWake = true;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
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
        if (!sleeping) {
            slots.draw(dc, data, AMBER);
            gauges.draw(dc, data, AMBER);
        }
        drawHours(dc, hour.format(use24 ? "%02d" : "%d"), center, center - gap - height, height);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(center, center + gap, outline, minutes, Graphics.TEXT_JUSTIFY_CENTER);

        if (!sleeping) {
            var x = center + dc.getTextWidthInPixels(minutes, outline) / 2 + gap;
            // Keep the seconds inside the right gauge's inner edge.
            var secondsY = center + center / 6;
            dc.setColor(AMBER, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, secondsY, Graphics.FONT_XTINY, clock.sec.format("%02d"),
                        Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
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
