import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

const LOW_BATTERY_RED = 0xEF2020;

class SpokeGauges {
    private const UNLIT = 0x41474E;
    private var left as Array<Array<Graphics.Point2D>> = [];
    private var right as Array<Array<Graphics.Point2D>> = [];
    private var center;

    static function bodyColor(level, accent) {
        if (level == null) { return 0x9CA4AD; }
        if (level >= 60) { return accent; }
        return level >= 25 ? 0xD6DADE : LOW_BATTERY_RED;
    }

    function layout(r) as Void {
        center = r;
        left = [];
        right = [];
        // Each 9-degree interval leaves a 1.4-degree gap. Mirroring X
        // preserves bottom-to-top order on both sides of the face.
        var radius = r * 0.601;
        var half = r * 0.0216;
        for (var i = 0; i < 10; i++) {
            var angle = (40.5 - 9 * i) * Math.PI / 180;
            left.add(segment(-1, angle, radius - half, radius + half));
            right.add(segment(1, angle, radius - half, radius + half));
        }
    }

    private function segment(side, angle, inner, outer) as Array<Graphics.Point2D> {
        var delta = 3.8 * Math.PI / 180;
        var points = [] as Array<Graphics.Point2D>;
        for (var i = -1; i <= 1; i++) {
            points.add(point(side, angle + i * delta, outer));
        }
        for (var j = 1; j >= -1; j--) {
            points.add(point(side, angle + j * delta, inner));
        }
        return points;
    }

    private function point(side, angle, radius) as Graphics.Point2D {
        return [center + side * radius * Math.cos(angle), center + radius * Math.sin(angle)];
    }

    // A negative previous time means the canvas was cleared. Otherwise
    // only paint segments that changed since the preceding wake frame.
    function draw(dc, data, accent, previous, elapsed, duration) as Void {
        var bodyCount = data.body == null ? 0 : (data.body + 5) / 10;
        var bodyLit = bodyCount * elapsed / duration;
        var stepsLit = data.stepSegments * elapsed / duration;
        var oldBody = bodyCount * previous / duration;
        var oldSteps = data.stepSegments * previous / duration;
        var color = bodyColor(data.body, accent);
        dc.setAntiAlias(true);
        for (var i = 0; i < 10; i++) {
            if (previous < 0 || (i >= oldBody && i < bodyLit)) {
                dc.setColor(i < bodyLit ? color : UNLIT, Graphics.COLOR_TRANSPARENT);
                dc.fillPolygon(left[i]);
            }
            if (previous < 0 || (i >= oldSteps && i < stepsLit)) {
                dc.setColor(i < stepsLit ? accent : UNLIT, Graphics.COLOR_TRANSPARENT);
                dc.fillPolygon(right[i]);
            }
        }
        if (stepsLit == 10) {
            // Inside the top segment, clear of the hours and weather.
            var x = center + center * 41 / 100;
            var y = center - center * 29 / 100;
            var unit = center / 50;
            dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(center / 65);
            dc.drawLine(x - unit, y, x, y + unit);
            dc.drawLine(x, y + unit, x + 2 * unit, y - unit);
            dc.setPenWidth(center / 200);
        }
        dc.setAntiAlias(false);
    }
}
