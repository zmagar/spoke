import Toybox.Application.Properties;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Timer;
import Toybox.WatchUi;

class SpokeView extends WatchUi.WatchFace {
    // Indices match the list entries in settings.xml.
    private const COLORS = [0xFFAA00, 0x28DAC6, 0xBAF548, 0x86D8FF, 0xFF789D];
    private const ACCENT_HOURS = 1;
    private const WHITE_HOURS = 2;
    private var accent;
    private var hoursStyle;
    private var showSeconds;
    private var gradient as Array<Number> = [];
    private var solid;
    private var outline;
    private var sleepFont;
    private var sleeping = false;
    private var data = new SpokeData();
    private var slots = new SpokeSlots();
    private var gauges = new SpokeGauges();
    private const WAKE_MS = 600;
    private var wakeTimer = new Timer.Timer();
    private var wakePending = false;
    private var wakeStart = null;
    private var previousFrame = 0;
    private var shownSecond = null;

    function initialize() {
        WatchFace.initialize();
        loadSettings();
    }

    function loadSettings() as Void {
        slots.loadSettings(data);
        var index = Properties.getValue("AccentColor");
        accent = index >= 0 && index < COLORS.size() ? COLORS[index] : COLORS[0];
        hoursStyle = Properties.getValue("HoursStyle");
        showSeconds = Properties.getValue("ShowSeconds");
        // Mix each channel independently so any accent can fade toward white.
        gradient = [];
        for (var i = 0; i < 52; i++) {
            var tint = i * 200 / 51;
            var color = accent;
            for (var bit = 0; bit <= 16; bit += 8) {
                var channel = (accent >> bit) & 255;
                color += ((255 - channel) * tint / 255) << bit;
            }
            gradient.add(color);
        }
        shownSecond = null;
    }

    function onLayout(dc as Graphics.Dc) as Void {
        solid = WatchUi.loadResource(Rez.Fonts.SpokeSolid) as Graphics.FontType;
        outline = WatchUi.loadResource(Rez.Fonts.SpokeOutline) as Graphics.FontType;
        sleepFont = WatchUi.loadResource(Rez.Fonts.SpokeSleep) as Graphics.FontType;
        slots.layout(dc.getWidth() / 2);
        gauges.layout(dc.getWidth() / 2);
    }

    function onEnterSleep() as Void {
        stopWake();
        sleeping = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        stopWake();
        sleeping = false;
        wakePending = true;
        WatchUi.requestUpdate();
    }

    function onHide() as Void {
        stopWake();
    }

    function targetAt(x, y) {
        return sleeping ? null : slots.targetAt(x, y, data.nextIsRise);
    }

    private function stopWake() as Void {
        wakePending = false;
        if (wakeStart != null) {
            wakeTimer.stop();
            wakeStart = null;
        }
    }

    function wakeTick() as Void {
        if (wakeStart != null && !sleeping) {
            WatchUi.requestUpdate();
        }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        // Protect every sleeping frame on epix2, including simulator sleep.
        if (sleeping) {
            drawAlwaysOn(dc);
            return;
        }
        var clock = System.getClockTime();
        var elapsed = WAKE_MS;
        if (wakeStart != null) {
            elapsed = System.getTimer() - wakeStart;
            if (elapsed >= WAKE_MS || elapsed < 0) {
                elapsed = WAKE_MS;
                stopWake();
            }
            // A settings change or second rollover needs a full repaint,
            // but still uses the readings taken at wake.
            if (clock.sec == shownSecond) {
                gauges.draw(dc, data, accent, previousFrame, elapsed, WAKE_MS);
                previousFrame = elapsed;
                return;
            }
        } else {
            data.refresh(wakePending);
            if (wakePending) {
                elapsed = 0;
            }
        }
        previousFrame = elapsed;
        shownSecond = clock.sec;
        var hour = SpokeData.formatHour(clock.hour, data.use24);
        var minutes = clock.min.format("%02d");
        var center = dc.getWidth() / 2;
        var gap = center / 100;
        var height = dc.getFontHeight(solid);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        slots.draw(dc, data, accent);
        gauges.draw(dc, data, accent, -1, elapsed, WAKE_MS);
        drawHours(dc, hour, center, center - gap - height, height);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(center, center + gap, outline, minutes, Graphics.TEXT_JUSTIFY_CENTER);

        if (showSeconds) {
            var x = center + dc.getTextWidthInPixels(minutes, outline) / 2 + gap;
            // Keep the seconds inside the right gauge's inner edge.
            var secondsY = center + center / 6;
            dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, secondsY, Graphics.FONT_XTINY, clock.sec.format("%02d"),
                        Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        if (wakePending) {
            wakePending = false;
            wakeStart = System.getTimer();
            wakeTimer.start(method(:wakeTick), 50, true);
        }
    }

    private function drawAlwaysOn(dc) {
        var now = Time.now();
        var phase = (now.value() / 60) % 4;
        var date = Gregorian.info(now, Time.FORMAT_MEDIUM);
        var use24 = System.getDeviceSettings().is24Hour;
        var hour = SpokeData.formatHour(date.hour, use24);
        var shortDate = (date.day.toString() + " " + date.month).toUpper();

        var width = dc.getWidth();
        var center = width / 2;
        var shift = width / 100;
        var x = center + ((phase == 0 || phase == 3) ? -shift : shift);
        var y = center + (phase < 2 ? -shift : shift);
        var height = dc.getFontHeight(sleepFont);
        var gap = center / 100;
        var dateGap = width / 40;
        var top = y - gap - height;
        var minuteTop = y + gap;

        dc.setAntiAlias(false);
        dc.setColor(0xC0C4C8, Graphics.COLOR_BLACK);
        dc.clear();
        dc.drawText(x, top, sleepFont, hour, Graphics.TEXT_JUSTIFY_CENTER);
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
        if (hoursStyle == ACCENT_HOURS || hoursStyle == WHITE_HOURS) {
            dc.setColor(hoursStyle == WHITE_HOURS ? Graphics.COLOR_WHITE : accent, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, top, solid, hours, Graphics.TEXT_JUSTIFY_CENTER);
            return;
        }
        // Keep the glyphs fixed and tint successive horizontal strips toward white.
        var bands = gradient.size();
        for (var i = 0; i < bands; i++) {
            var y = height * i / bands;
            dc.setClip(0, top + y, cx * 2, height * (i + 1) / bands - y);
            dc.setColor(gradient[i], Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, top, solid, hours, Graphics.TEXT_JUSTIFY_CENTER);
        }
        dc.clearClip();
    }
}
