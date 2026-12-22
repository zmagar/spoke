import Toybox.Graphics;
import Toybox.System;
import Toybox.WatchUi;

class SpokeView extends WatchUi.WatchFace {
    private const AMBER = 0xFFAA00;
    // Bits run clockwise from the top bar, with the middle bar last.
    private const DIGITS = [0x3f, 0x06, 0x5b, 0x4f, 0x66, 0x6d, 0x7d, 0x07, 0x7f, 0x6f];
    private var sleeping = false;

    function initialize() {
        WatchFace.initialize();
    }

    function onEnterSleep() as Void {
        sleeping = true;
    }

    function onExitSleep() as Void {
        sleeping = false;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var clock = System.getClockTime();
        var use24 = System.getDeviceSettings().is24Hour;
        var hour = use24 ? clock.hour : (clock.hour + 11) % 12 + 1;
        var center = dc.getWidth() / 2;
        var height = center * 48 / 100;
        var gap = center / 50;
        var pitch = height * 7 / 10;
        var bottom = center + gap + height;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        drawRow(dc, hour, center, center - gap - height, height, use24, true);
        drawRow(dc, clock.min, center, center + gap, height, true, false);
        if (!sleeping) {
            dc.setColor(AMBER, Graphics.COLOR_TRANSPARENT);
            dc.drawText(center + pitch + gap, bottom - height / 10, Graphics.FONT_XTINY,
                        clock.sec.format("%02d"), Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    private function drawRow(dc, value, cx, y, h, pad, hours) {
        var pitch = h * 7 / 10;
        var pair = pad || value >= 10;
        if (pair) {
            drawDigit(dc, value / 10, cx - pitch / 2, y, h, hours);
        }
        drawDigit(dc, value % 10, pair ? cx + pitch / 2 : cx, y, h, hours);
    }

    private function drawDigit(dc, digit, cx, y, h, hours) {
        var half = h * 31 / 100;
        var r = h * 8 / 100;
        var left = cx - half + r;
        var right = cx + half - r;
        if (digit == 1) {
            right = cx;
        }
        var top = y + r;
        var mid = y + h / 2;
        var base = y + h - r;
        var mask = DIGITS[digit];
        var gap = h / 50;
        for (var i = 0; i < 7; i++) {
            if ((mask & (1 << i)) == 0) {
                continue;
            }
            var horizontal = i == 0 || i == 3 || i == 6;
            var upper = i == 1 || i == 5;
            var x = (i == 1 || i == 2) ? right : left;
            var lineY = i == 0 ? top : (i == 3 ? base : mid);
            var start = (horizontal ? left : (upper ? top : mid)) + gap;
            var end = (horizontal ? right : (upper ? mid : base)) - gap;
            var axis = horizontal ? lineY : x;
            var outer = segment(horizontal, axis, start, end, r);
            if (hours) {
                // Clip each bar into bands so the tint follows the entire row.
                var first = horizontal ? axis - r : start;
                var last = horizontal ? axis + r : end;
                var band = h / 24;
                for (var row = first; row <= last; row += band) {
                    var tint = (row - y) * 48 / h;
                    dc.setClip(cx - half, row, half * 2 + 1, band);
                    dc.setColor(AMBER + tint * 0x0103, Graphics.COLOR_BLACK);
                    dc.fillPolygon(outer);
                }
                dc.clearClip();
            } else {
                dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
                dc.fillPolygon(outer);
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
                var stroke = h / 40;
                dc.fillPolygon(segment(horizontal, axis, start + stroke * 2,
                                       end - stroke * 2, r - stroke));
            }
        }
    }

    // A tapered bar, transposed for the vertical strokes.
    private function segment(horizontal, axis, a, b, r) {
        if (horizontal) {
            return [[a,axis], [a+r,axis-r], [b-r,axis-r], [b,axis],
                    [b-r,axis+r], [a+r,axis+r]];
        }
        return [[axis,a], [axis-r,a+r], [axis-r,b-r], [axis,b],
                [axis+r,b-r], [axis+r,a+r]];
    }
}
