import Toybox.Graphics;
import Toybox.Math;
import Toybox.WatchUi;
import Toybox.Weather;

class SpokeIcons {
    private var cache = {};

    function weather(code, nextIsRise) {
        switch (code) {
            case Weather.CONDITION_CLEAR:
            case Weather.CONDITION_MOSTLY_CLEAR:
            case Weather.CONDITION_FAIR:
                return nextIsRise == true ? Rez.Drawables.ClearMoon : Rez.Drawables.ClearSun;
            case Weather.CONDITION_PARTLY_CLOUDY:
            case Weather.CONDITION_PARTLY_CLEAR:
            case Weather.CONDITION_THIN_CLOUDS:
                return Rez.Drawables.PartCloud;
            case Weather.CONDITION_MOSTLY_CLOUDY:
            case Weather.CONDITION_CLOUDY:
            case Weather.CONDITION_WINDY:
                return Rez.Drawables.Cloud;
            case Weather.CONDITION_RAIN:
            case Weather.CONDITION_SCATTERED_SHOWERS:
            case Weather.CONDITION_UNKNOWN_PRECIPITATION:
            case Weather.CONDITION_LIGHT_RAIN:
            case Weather.CONDITION_HEAVY_RAIN:
            case Weather.CONDITION_LIGHT_SHOWERS:
            case Weather.CONDITION_SHOWERS:
            case Weather.CONDITION_HEAVY_SHOWERS:
            case Weather.CONDITION_CHANCE_OF_SHOWERS:
            case Weather.CONDITION_DRIZZLE:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN:
                return Rez.Drawables.Rain;
            case Weather.CONDITION_SNOW:
            case Weather.CONDITION_WINTRY_MIX:
            case Weather.CONDITION_HAIL:
            case Weather.CONDITION_LIGHT_SNOW:
            case Weather.CONDITION_HEAVY_SNOW:
            case Weather.CONDITION_LIGHT_RAIN_SNOW:
            case Weather.CONDITION_HEAVY_RAIN_SNOW:
            case Weather.CONDITION_RAIN_SNOW:
            case Weather.CONDITION_ICE:
            case Weather.CONDITION_CHANCE_OF_SNOW:
            case Weather.CONDITION_CHANCE_OF_RAIN_SNOW:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_SNOW:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN_SNOW:
            case Weather.CONDITION_FLURRIES:
            case Weather.CONDITION_FREEZING_RAIN:
            case Weather.CONDITION_SLEET:
            case Weather.CONDITION_ICE_SNOW:
                return Rez.Drawables.Snow;
            case Weather.CONDITION_FOG:
            case Weather.CONDITION_HAZY:
            case Weather.CONDITION_MIST:
            case Weather.CONDITION_DUST:
            case Weather.CONDITION_SMOKE:
            case Weather.CONDITION_SAND:
            case Weather.CONDITION_SANDSTORM:
            case Weather.CONDITION_VOLCANIC_ASH:
            case Weather.CONDITION_HAZE:
                return Rez.Drawables.Fog;
            case Weather.CONDITION_THUNDERSTORMS:
            case Weather.CONDITION_SCATTERED_THUNDERSTORMS:
            case Weather.CONDITION_CHANCE_OF_THUNDERSTORMS:
            case Weather.CONDITION_TORNADO:
            case Weather.CONDITION_SQUALL:
            case Weather.CONDITION_HURRICANE:
            case Weather.CONDITION_TROPICAL_STORM:
                return Rez.Drawables.Storm;
        }
        return null;
    }

    function draw(dc, id, x, y, half, color, level) as Void {
        if (id == null) {
            return;
        }
        if (id == :bell || id == :battery) {
            dc.setAntiAlias(true);
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(half / 5);
            if (id == :bell) {
                drawBell(dc, x, y, half);
            } else {
                drawBattery(dc, x, y, half, level);
            }
            dc.setAntiAlias(false);
            return;
        }
        var image = cache.get(id);
        if (image == null) {
            image = WatchUi.loadResource(id) as Graphics.BitmapType;
            cache.put(id, image);
        }
        dc.drawScaledBitmap(x - half, y - half, half * 2, half * 2, image);
    }

    private function drawBell(dc, x, y, h) {
        var dome = h * 3 / 5;
        var top = y - h / 5;
        var lip = y + h / 2;
        var edge = h * 4 / 5;
        dc.drawArc(x, top, dome, Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        dc.drawLine(x - dome, top, x - edge, lip);
        dc.drawLine(x + dome, top, x + edge, lip);
        dc.drawLine(x - edge, lip, x + edge, lip);
        dc.drawLine(x - h / 5, y + edge, x + h / 5, y + edge);
    }

    private function drawBattery(dc, x, y, h, level) {
        var left = x - h + h / 10;
        var right = x + h * 7 / 10;
        var top = y - h / 2;
        var inset = h * 3 / 10;
        dc.drawRoundedRectangle(left, top, right - left, h, h / 5);
        dc.drawLine(x + h - h / 10, y - h / 5, x + h - h / 10, y + h / 5);
        if (level != null && level > 0) {
            var width = Math.round((right - left - 2 * inset) * level / 100).toNumber();
            dc.fillRectangle(left + inset, top + inset, width > 0 ? width : 1, h - 2 * inset);
        }
    }
}
