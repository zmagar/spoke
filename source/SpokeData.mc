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
    var condition = null;
    var temperature = "--";
    var notifications = 0;
    var recoveryText = "--";
    var stepsText = "--";
    var stepSegments = 0;
    var battery = null;
    var batteryText = "--";
    var heartText = "--";
    var body = null;
    var bodyText = "--";
    var nextIsRise = null;
    var sunTime = "--:--";

    private var lastSecond = null;
    private var lastMinute = null;
    private var lastUnits = null;
    private var lastSteps = null;
    private var lastRecovery = null;
    private var lastHeart = null;
    private var liveAt = null;
    private var lastHistory = null;
    private var bodyOptions = { :period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST };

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

            updateConditions(Weather.getCurrentConditions(), now, lastUnits);
            var stats = System.getSystemStats();
            battery = stats == null ? null : stats.battery;
            batteryText = battery == null ? "--" : Math.round(battery).toNumber().toString() + "%";
            readBody();
        }

        var info = ActivityMonitor.getInfo();
        updateRecovery(info == null ? null : info.timeToRecovery);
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

    // ActivityMonitor.Info supplies whole hours. The complication is for navigation only.
    function updateRecovery(hours) as Void {
        if (hours != lastRecovery) {
            lastRecovery = hours;
            recoveryText = hours == null ? "--" : hours.toString() + "h";
        }
    }

    private function readBody() as Void {
        var history = SensorHistory.getBodyBatteryHistory(bodyOptions);
        var sample = history == null ? null : history.next();
        var level = sample == null ? null : sample.data;
        body = level != null && level >= 0 && level <= 100 ? level.toNumber() : null;
        bodyText = body == null ? "--" : body.toString();
    }

    function updateConditions(conditions, now, units) as Void {
        readSun(conditions, now);
        condition = null;
        temperature = "--";
        if (conditions == null || conditions.temperature == null) {
            return;
        }
        condition = conditions.condition;
        var temp = conditions.temperature;
        if (units == System.UNIT_STATUTE) {
            temp = temp * 1.8 + 32;
        }
        temperature = Math.round(temp).toNumber().toString() + "°";
    }

    static function formatHour(hour, military) {
        return military ? hour.format("%02d") : ((hour + 11) % 12 + 1).format("%d");
    }

    private function readSun(conditions, now) as Void {
        nextIsRise = null;
        sunTime = "--:--";
        var location = conditions == null ? null : conditions.observationLocationPosition;
        if (location == null) {
            return;
        }
        var event = Weather.getSunrise(location, now);
        var rise = true;
        if (event == null || event.value() <= now.value()) {
            event = Weather.getSunset(location, now);
            rise = false;
        }
        if (event != null && event.value() <= now.value()) {
            // Aim near local noon tomorrow, even across a daylight saving change.
            var tomorrow = Time.today().add(new Time.Duration(Gregorian.SECONDS_PER_DAY * 3 / 2));
            event = Weather.getSunrise(location, tomorrow);
            rise = true;
        }
        if (event != null && event.value() > now.value()) {
            var t = Gregorian.info(event, Time.FORMAT_SHORT);
            nextIsRise = rise;
            sunTime = formatHour(t.hour, use24) + ":" + t.min.format("%02d");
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
