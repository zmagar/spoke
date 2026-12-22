import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;

class SpokeData {
    var use24 = true;
    var weekday = "";
    var day = "";
    var weatherLabel = "WX";
    var temperature = "--";
    var notifications = 0;
    var stepsText = "--";
    var stepSegments = 0;
    var battery = null;
    var batteryText = "--";
    var heartText = "--";
    var body = null;
    var bodyText = "--";
    var sunLabel = "SUN";
    var sunTime = "--:--";

    private var lastSecond = null;
    private var lastMinute = null;
    private var lastUnits = null;
    private var lastSteps = null;
    private var lastHeart = null;
    private var liveAt = null;
    private var lastHistory = null;
    private var bodyOptions = { :period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST };

    // Temporary labels indexed by Weather.Condition.
    private const CONDITIONS = [
        "CLR", "PCL", "CLD", "RAIN", "SNOW", "WIND", "TSTM", "MIX", "FOG", "HAZE",
        "HAIL", "SHW", "TSTM", "WET", "RAIN", "RAIN", "SNOW", "SNOW", "MIX", "MIX",
        "CLD", "MIX", "PCL", "CLR", "SHW", "SHW", "SHW", "SHW", "TSTM", "MIST",
        "DUST", "DRZ", "TOR", "SMK", "ICE", "SAND", "SQL", "SAND", "ASH", "HAZE",
        "FAIR", "HUR", "TS", "SNOW", "MIX", "RAIN", "SNOW", "MIX", "FLRY", "ICE",
        "SLT", "MIX", "CLD"
    ];

    function refresh(force) as Void {
        var now = Time.now();
        var stamp = now.value();
        if (!force && stamp == lastSecond) {
            return;
        }
        lastSecond = stamp;
        var settings = System.getDeviceSettings();
        var count = settings.notificationCount;
        notifications = count == null ? 0 : count;
        var minute = stamp / 60;
        if (force || minute != lastMinute || use24 != settings.is24Hour ||
                lastUnits != settings.temperatureUnits) {
            lastMinute = minute;
            use24 = settings.is24Hour;
            lastUnits = settings.temperatureUnits;
            var date = Gregorian.info(now, Time.FORMAT_MEDIUM);
            weekday = date.day_of_week.toUpper();
            day = date.day.toString();

            var conditions = Weather.getCurrentConditions();
            readWeather(conditions);
            readSun(conditions, now);
            var stats = System.getSystemStats();
            battery = stats == null ? null : stats.battery;
            batteryText = battery == null ? "--" : Math.round(battery).toNumber().toString() + "%";
            readBody();
        }

        var info = ActivityMonitor.getInfo();
        var steps = info == null ? null : info.steps;
        var goal = info == null ? null : info.stepGoal;
        stepSegments = 0;
        if (steps != null && steps > 0 && goal != null && goal > 0) {
            stepSegments = steps >= goal ? 10 : (steps * 10) / goal;
        }
        if (steps != lastSteps) {
            lastSteps = steps;
            stepsText = steps == null ? "--" : steps.toString();
        }
        readHeart(stamp, force);
    }

    private function readBody() as Void {
        var history = SensorHistory.getBodyBatteryHistory(bodyOptions);
        var sample = history == null ? null : history.next();
        var level = sample == null ? null : sample.data;
        body = level != null && level >= 0 && level <= 100 ? level.toNumber() : null;
        bodyText = body == null ? "--" : body.toString();
    }

    private function readWeather(conditions) as Void {
        weatherLabel = "WX";
        temperature = "--";
        if (conditions == null || conditions.temperature == null) {
            return;
        }
        var code = conditions.condition;
        if (code != null && code >= 0 && code < CONDITIONS.size()) {
            weatherLabel = CONDITIONS[code];
        }
        var temp = conditions.temperature;
        if (lastUnits == System.UNIT_STATUTE) {
            temp = temp * 1.8 + 32;
        }
        temperature = Math.round(temp).toNumber().toString() + "°";
    }

    private function readSun(conditions, now) as Void {
        sunLabel = "SUN";
        sunTime = "--:--";
        var location = conditions == null ? null : conditions.observationLocationPosition;
        if (location == null) {
            return;
        }
        var event = Weather.getSunrise(location, now);
        var label = "RISE";
        if (event == null || event.value() <= now.value()) {
            event = Weather.getSunset(location, now);
            label = "SET";
        }
        if (event != null && event.value() <= now.value()) {
            // Aim near local noon tomorrow, even across a daylight saving change.
            var tomorrow = Time.today().add(new Time.Duration(Gregorian.SECONDS_PER_DAY * 3 / 2));
            event = Weather.getSunrise(location, tomorrow);
            label = "RISE";
        }
        if (event != null && event.value() > now.value()) {
            var t = Gregorian.info(event, Time.FORMAT_SHORT);
            var hour = use24 ? t.hour : (t.hour + 11) % 12 + 1;
            sunLabel = label;
            sunTime = hour.format(use24 ? "%02d" : "%d") + ":" + t.min.format("%02d");
        }
    }

    private function readHeart(stamp, force) {
        var activity = Activity.getActivityInfo();
        var bpm = activity == null ? null : activity.currentHeartRate;
        if (validHeart(bpm)) {
            liveAt = stamp;
            lastHistory = null;
            if (lastHeart != bpm) {
                heartText = bpm.toString();
                lastHeart = bpm;
            }
            return;
        }
        // Keep a recent live reading, then look for newer samples once per minute.
        if (liveAt != null && stamp >= liveAt && stamp - liveAt < 60) {
            return;
        }
        var minute = stamp / 60;
        if (!force && lastHistory == minute) {
            return;
        }
        lastHistory = minute;
        var history = ActivityMonitor.getHeartRateHistory(null, true);
        if (history != null) {
            for (var sample = history.next(); sample != null; sample = history.next()) {
                if (sample.when != null && liveAt != null && sample.when.value() <= liveAt) {
                    break;
                }
                if (validHeart(sample.heartRate)) {
                    lastHeart = sample.heartRate;
                    heartText = sample.heartRate.toString();
                    return;
                }
            }
        }
        // With no newer sample, retain the last known value (initially "--").
    }

    private function validHeart(bpm) {
        return bpm != null && bpm > 0 && bpm != ActivityMonitor.INVALID_HR_SAMPLE;
    }
}
