import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.ActivityMonitor;
import Toybox.Activity;
import Toybox.Weather;
import Toybox.SensorHistory;

//! Main watch face view for the Pulse watch face.
//! Renders time, date, weather, heart rate, steps, battery,
//! calories, distance, and SpO2 on a dark AMOLED background.
class PulseWatchFaceView extends WatchUi.WatchFace {

    // Screen dimensions (390x390 for Epix Pro Gen 2 42mm)
    private var _screenWidth as Number = 0;
    private var _screenHeight as Number = 0;
    private var _centerX as Number = 0;
    private var _centerY as Number = 0;

    // User-configurable accent color
    private var _accentColor as Number = 0x448AFF;

    // Low-power mode flag
    private var _isLowPower as Boolean = false;

    // Day-of-week abbreviations
    private var _dayNames as Array<String> = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];

    // Month abbreviations
    private var _monthNames as Array<String> = [
        "JAN", "FEB", "MAR", "APR", "MAY", "JUN",
        "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"
    ];

    // Weather condition icons (text-based for simplicity)
    private var _weatherIcons as Dictionary<Number, String> = {
        0 => "☀",    // Clear
        1 => "⛅",   // Partly Cloudy
        2 => "☁",    // Mostly Cloudy
        3 => "🌧",   // Rain
        4 => "❄",    // Snow
        5 => "🌩",   // Thunderstorms
        6 => "🌫",   // Fog
        20 => "☀",   // Fair (clear)
        40 => "☁",   // Cloudy
        51 => "🌧",  // Light Rain
        52 => "🌧",  // Heavy Rain
        60 => "❄",   // Light Snow
        75 => "🌩",  // Scattered Thunderstorms
    };

    //! Constructor
    function initialize() {
        WatchFace.initialize();
    }

    //! Called when the view is brought into the foreground.
    //! Load user settings and screen dimensions.
    function onLayout(dc as Dc) as Void {
        _screenWidth = dc.getWidth();
        _screenHeight = dc.getHeight();
        _centerX = _screenWidth / 2;
        _centerY = _screenHeight / 2;

        loadSettings();
    }

    //! Load user-configurable settings from properties.
    private function loadSettings() as Void {
        try {
            var color = Application.Properties.getValue("AccentColor");
            if (color != null && color instanceof Number) {
                _accentColor = color as Number;
            }
        } catch (ex) {
            _accentColor = 0x448AFF; // Default blue
        }
    }

    //! Main update function — draws the entire watch face.
    //! @param dc The device context for drawing
    function onUpdate(dc as Dc) as Void {
        // Reload settings each update (in case of settings change)
        loadSettings();

        // Clear the screen with black background (AMOLED-friendly)
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        if (_isLowPower) {
            drawLowPowerMode(dc);
        } else {
            drawFullMode(dc);
        }
    }

    //! Draw the full watch face with all data fields.
    //! @param dc The device context
    private function drawFullMode(dc as Dc) as Void {
        // Layout vertical spacing (390px height)
        // Top area:     Weather + Day/Date     (~y: 70-95)
        // Center:       Time (large)           (~y: 130-200)
        //               Month                  (~y: 205-225)
        // Middle row:   HR · Calories · Dist   (~y: 245-275)
        // Steps bar:    Progress bar + count   (~y: 290-330)
        // Bottom row:   SpO2 · Battery         (~y: 345-370)

        drawWeatherAndDate(dc);
        drawTime(dc);
        drawMonth(dc);
        drawDataRow(dc);
        drawStepsBar(dc);
        drawBottomRow(dc);
    }

    //! Draw minimal watch face for low-power/always-on mode.
    //! @param dc The device context
    private function drawLowPowerMode(dc as Dc) as Void {
        var clockTime = System.getClockTime();
        var hours = clockTime.hour;
        var minutes = clockTime.min;

        // Handle 12/24 hour format
        var deviceSettings = System.getDeviceSettings();
        if (!deviceSettings.is24Hour) {
            hours = hours % 12;
            if (hours == 0) { hours = 12; }
        }

        var timeStr = hours.format("%02d") + ":" + minutes.format("%02d");

        // Draw time in dim white, centered
        dc.setColor(0x999999, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            _centerX, _centerY - 20,
            Graphics.FONT_NUMBER_THAI_HOT,
            timeStr,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        // Draw date below time
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var dateStr = _dayNames[now.day_of_week - 1] + " " + now.day.format("%d");
        dc.setColor(0x666666, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            _centerX, _centerY + 40,
            Graphics.FONT_TINY,
            dateStr,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    // =========================================================================
    // SECTION: Weather & Date (Top area)
    // =========================================================================

    //! Draw weather condition, temperature, day of week, and date.
    //! @param dc The device context
    private function drawWeatherAndDate(dc as Dc) as Void {
        var yPos = 75;

        // --- Weather ---
        var weatherStr = getWeatherString();

        // --- Day & Date ---
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var dayStr = _dayNames[now.day_of_week - 1];
        var dateNum = now.day.format("%d");

        // Compose the top line: "☀ 24°  ·  THU 19"
        var topLine = weatherStr + "  ·  " + dayStr + " " + dateNum;

        dc.setColor(_accentColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            _centerX, yPos,
            Graphics.FONT_SMALL,
            topLine,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    //! Get the weather string with icon and temperature.
    //! Follows system settings for °C/°F.
    //! @return Formatted weather string like "☀ 24°"
    private function getWeatherString() as String {
        try {
            var conditions = Weather.getCurrentConditions();
            if (conditions != null) {
                var temp = conditions.temperature;
                var conditionCode = conditions.condition;

                if (temp != null) {
                    // Convert to Fahrenheit if system setting requires it
                    var deviceSettings = System.getDeviceSettings();
                    var tempUnit = deviceSettings.temperatureUnits;
                    var tempValue = temp;

                    if (tempUnit == System.UNIT_STATUTE) {
                        // Convert Celsius to Fahrenheit
                        tempValue = (temp * 9.0 / 5.0 + 32).toNumber();
                    }

                    // Get weather icon
                    var icon = "·";
                    if (conditionCode != null && _weatherIcons.hasKey(conditionCode)) {
                        icon = _weatherIcons[conditionCode] as String;
                    }

                    return icon + " " + tempValue.format("%d") + "°";
                }
            }
        } catch (ex) {
            // Weather not available
        }

        return "--°";
    }

    // =========================================================================
    // SECTION: Time (Center)
    // =========================================================================

    //! Draw the large time display centered on screen.
    //! @param dc The device context
    private function drawTime(dc as Dc) as Void {
        var clockTime = System.getClockTime();
        var hours = clockTime.hour;
        var minutes = clockTime.min;

        // Handle 12/24 hour format based on system settings
        var deviceSettings = System.getDeviceSettings();
        if (!deviceSettings.is24Hour) {
            hours = hours % 12;
            if (hours == 0) { hours = 12; }
        }

        var timeStr = hours.format("%02d") + ":" + minutes.format("%02d");

        // Draw time with large font
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            _centerX, _centerY - 40,
            Graphics.FONT_NUMBER_THAI_HOT,
            timeStr,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    // =========================================================================
    // SECTION: Month (Below time)
    // =========================================================================

    //! Draw the month abbreviation below the time.
    //! @param dc The device context
    private function drawMonth(dc as Dc) as Void {
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var monthStr = _monthNames[now.month - 1];

        dc.setColor(0x888888, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            _centerX, _centerY + 20,
            Graphics.FONT_TINY,
            monthStr,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    // =========================================================================
    // SECTION: Data Row (HR, Calories, Distance)
    // =========================================================================

    //! Draw the middle data row with heart rate, calories, and distance.
    //! @param dc The device context
    private function drawDataRow(dc as Dc) as Void {
        var yPos = _centerY + 60;
        var columnWidth = _screenWidth / 3;

        // --- Heart Rate ---
        drawDataItem(dc, columnWidth * 0 + columnWidth / 2, yPos,
            "♥", getHeartRate(), getHrColor());

        // --- Calories ---
        drawDataItem(dc, columnWidth * 1 + columnWidth / 2, yPos,
            "CAL", getCalories(), _accentColor);

        // --- Distance ---
        drawDataItem(dc, columnWidth * 2 + columnWidth / 2, yPos,
            "DIST", getDistance(), _accentColor);
    }

    //! Draw a single data item (icon + value).
    //! @param dc The device context
    //! @param x X position (center)
    //! @param y Y position (center)
    //! @param label Label text
    //! @param value Value text
    //! @param color Label color
    private function drawDataItem(dc as Dc, x as Number, y as Number,
            label as String, value as String, color as Number) as Void {
        // Draw label
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            x, y - 12,
            Graphics.FONT_XTINY,
            label,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        // Draw value
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            x, y + 8,
            Graphics.FONT_SMALL,
            value,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    //! Get the current heart rate.
    //! Tries Activity info first, falls back to HR history.
    //! @return Heart rate as string, or "--"
    private function getHeartRate() as String {
        try {
            // Try current activity heart rate first
            var activityInfo = Activity.getActivityInfo();
            if (activityInfo != null && activityInfo.currentHeartRate != null) {
                return activityInfo.currentHeartRate.format("%d");
            }

            // Fallback: get from heart rate history
            var hrHistory = ActivityMonitor.getHeartRateHistory(1, true);
            if (hrHistory != null) {
                var sample = hrHistory.next();
                if (sample != null && sample.heartRate != null &&
                    sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                    return sample.heartRate.format("%d");
                }
            }
        } catch (ex) {
            // HR not available
        }

        return "--";
    }

    //! Get heart rate zone color.
    //! Blue (rest) → Green (fat burn) → Yellow (cardio) → Orange (threshold) → Red (peak)
    //! @return Color value based on current HR
    private function getHrColor() as Number {
        try {
            var hr = null;
            var activityInfo = Activity.getActivityInfo();
            if (activityInfo != null && activityInfo.currentHeartRate != null) {
                hr = activityInfo.currentHeartRate;
            } else {
                var hrHistory = ActivityMonitor.getHeartRateHistory(1, true);
                if (hrHistory != null) {
                    var sample = hrHistory.next();
                    if (sample != null && sample.heartRate != null &&
                        sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                        hr = sample.heartRate;
                    }
                }
            }

            if (hr != null) {
                if (hr < 100) {
                    return 0x448AFF; // Blue - resting
                } else if (hr < 130) {
                    return 0x00E676; // Green - fat burn
                } else if (hr < 155) {
                    return 0xFFEA00; // Yellow - cardio
                } else if (hr < 175) {
                    return 0xFF6D00; // Orange - threshold
                } else {
                    return 0xFF1744; // Red - peak
                }
            }
        } catch (ex) {
            // Default to accent
        }

        return _accentColor;
    }

    //! Get total calories burned today.
    //! @return Calories as string, or "--"
    private function getCalories() as String {
        try {
            var info = ActivityMonitor.getInfo();
            if (info != null && info.calories != null) {
                return info.calories.format("%d");
            }
        } catch (ex) {
            // Calories not available
        }

        return "--";
    }

    //! Get total distance today.
    //! Distance is returned in cm from the API, convert to km or mi.
    //! @return Distance as formatted string, or "--"
    private function getDistance() as String {
        try {
            var info = ActivityMonitor.getInfo();
            if (info != null && info.distance != null) {
                var distanceCm = info.distance;
                var deviceSettings = System.getDeviceSettings();

                if (deviceSettings.distanceUnits == System.UNIT_STATUTE) {
                    // Convert cm to miles
                    var miles = distanceCm / 160934.0;
                    if (miles >= 10.0) {
                        return miles.format("%.0f") + "mi";
                    } else {
                        return miles.format("%.1f") + "mi";
                    }
                } else {
                    // Convert cm to km
                    var km = distanceCm / 100000.0;
                    if (km >= 10.0) {
                        return km.format("%.0f") + "km";
                    } else {
                        return km.format("%.1f") + "km";
                    }
                }
            }
        } catch (ex) {
            // Distance not available
        }

        return "--";
    }

    // =========================================================================
    // SECTION: Steps Progress Bar
    // =========================================================================

    //! Draw the steps progress bar with step count and goal.
    //! @param dc The device context
    private function drawStepsBar(dc as Dc) as Void {
        var yPos = _centerY + 105;
        var barWidth = 220;
        var barHeight = 10;
        var barX = _centerX - barWidth / 2;
        var barY = yPos;
        var cornerRadius = 5;

        var steps = 0;
        var stepGoal = 10000;

        try {
            var info = ActivityMonitor.getInfo();
            if (info != null) {
                if (info.steps != null) {
                    steps = info.steps;
                }
                if (info.stepGoal != null) {
                    stepGoal = info.stepGoal;
                }
            }
        } catch (ex) {
            // Use defaults
        }

        // Clamp progress to 100%
        var progress = steps.toFloat() / stepGoal.toFloat();
        if (progress > 1.0) { progress = 1.0; }

        // Draw background bar (dark gray)
        dc.setColor(0x333333, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(barX, barY, barWidth, barHeight, cornerRadius);

        // Draw progress fill (accent color)
        var fillWidth = (barWidth * progress).toNumber();
        if (fillWidth > 0) {
            dc.setColor(_accentColor, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(barX, barY, fillWidth, barHeight, cornerRadius);
        }

        // Draw step count text below bar
        var stepsStr = formatNumber(steps) + " / " + formatNumber(stepGoal);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            _centerX, yPos + barHeight + 14,
            Graphics.FONT_XTINY,
            stepsStr,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        // Draw step icon / label above bar
        dc.setColor(_accentColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            _centerX, yPos - 14,
            Graphics.FONT_XTINY,
            "STEPS",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    //! Format a number with K suffix for thousands (e.g., 6842 → "6.8K").
    //! Numbers below 1000 are shown as-is.
    //! @param num The number to format
    //! @return Formatted string
    private function formatNumber(num as Number) as String {
        if (num >= 10000) {
            var k = num / 1000.0;
            return k.format("%.1f") + "K";
        } else {
            return num.format("%d");
        }
    }

    // =========================================================================
    // SECTION: Bottom Row (SpO2, Battery)
    // =========================================================================

    //! Draw the bottom row with Pulse Ox and battery indicators.
    //! @param dc The device context
    private function drawBottomRow(dc as Dc) as Void {
        var yPos = _centerY + 155;
        var leftX = _centerX - 70;
        var rightX = _centerX + 70;

        // --- SpO2 / Pulse Ox ---
        var spo2Str = getSpO2();
        dc.setColor(_accentColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            leftX, yPos - 10,
            Graphics.FONT_XTINY,
            "SpO2",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            leftX, yPos + 10,
            Graphics.FONT_SMALL,
            spo2Str,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        // --- Battery ---
        var battery = getBattery();
        var batteryColor = getBatteryColor(battery);
        dc.setColor(batteryColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            rightX, yPos - 10,
            Graphics.FONT_XTINY,
            "BAT",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            rightX, yPos + 10,
            Graphics.FONT_SMALL,
            battery.format("%d") + "%",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        // Draw a small battery bar indicator
        drawBatteryBar(dc, rightX, yPos + 26, battery, batteryColor);
    }

    //! Draw a mini battery bar indicator.
    //! @param dc The device context
    //! @param x Center X position
    //! @param y Center Y position
    //! @param level Battery percentage (0-100)
    //! @param color Fill color
    private function drawBatteryBar(dc as Dc, x as Number, y as Number,
            level as Number, color as Number) as Void {
        var barWidth = 40;
        var barHeight = 4;
        var barX = x - barWidth / 2;

        // Background
        dc.setColor(0x333333, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(barX, y, barWidth, barHeight, 2);

        // Fill
        var fillWidth = (barWidth * level / 100.0).toNumber();
        if (fillWidth > 0) {
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(barX, y, fillWidth, barHeight, 2);
        }
    }

    //! Get the current SpO2 (Pulse Ox) reading from sensor history.
    //! @return SpO2 as percentage string, or "--"
    private function getSpO2() as String {
        try {
            if (Toybox has :SensorHistory && SensorHistory has :getOxygenSaturationHistory) {
                var oxHistory = SensorHistory.getOxygenSaturationHistory({
                    :period => 1,
                    :order => SensorHistory.ORDER_NEWEST_FIRST
                });
                if (oxHistory != null) {
                    var sample = oxHistory.next();
                    if (sample != null && sample.data != null) {
                        return sample.data.format("%d") + "%";
                    }
                }
            }
        } catch (ex) {
            // SpO2 not available
        }

        return "--%";
    }

    //! Get the current battery level.
    //! @return Battery percentage (0-100)
    private function getBattery() as Number {
        var stats = System.getSystemStats();
        return stats.battery.toNumber();
    }

    //! Get battery color based on level.
    //! Green > 50%, Yellow 20-50%, Red < 20%
    //! @param level Battery percentage
    //! @return Color value
    private function getBatteryColor(level as Number) as Number {
        if (level > 50) {
            return 0x00E676; // Green
        } else if (level > 20) {
            return 0xFFEA00; // Yellow
        } else {
            return 0xFF1744; // Red
        }
    }

    // =========================================================================
    // SECTION: Power mode callbacks
    // =========================================================================

    //! Called when the watch enters low-power (always-on) mode.
    function onEnterSleep() as Void {
        _isLowPower = true;
        WatchUi.requestUpdate();
    }

    //! Called when the watch exits low-power mode (wrist raise).
    function onExitSleep() as Void {
        _isLowPower = false;
        WatchUi.requestUpdate();
    }

    //! Called once per minute in low-power mode.
    function onPartialUpdate(dc as Dc) as Void {
        // In low-power mode, just redraw the time
        drawLowPowerMode(dc);
    }

    //! Called when the view is shown.
    function onShow() as Void {
        // Nothing specific needed
    }

    //! Called when the view is hidden.
    function onHide() as Void {
        // Nothing specific needed
    }
}
