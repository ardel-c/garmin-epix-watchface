# Pulse — Garmin Watch Face

A feature-rich, AMOLED-optimized watch face for the **Garmin Epix Pro (Gen 2) 42mm**.

## Features

- **Large digital time** — 12/24hr follows system setting
- **Weather** — Current temperature & condition icon (follows system °C/°F)
- **Day & Date** — Day of week abbreviation + date number
- **Heart Rate** — Live HR with zone-based color indicator
- **Steps** — Daily steps with animated progress bar toward goal
- **Calories** — Total calories burned today
- **Distance** — Daily distance (km/mi follows system setting)
- **SpO2 / Pulse Ox** — Latest blood oxygen reading from sensor history
- **Battery** — Color-coded battery level with mini progress bar
- **Configurable Accent Color** — Choose from 8 vibrant colors via Garmin Connect settings
- **Low-power / Always-on mode** — Minimal display for burn-in protection

## Accent Colors

Configurable in the Garmin Connect app:

| Color | Hex |
|-------|-----|
| Blue (default) | `#448AFF` |
| Navy Blue | `#1A237E` |
| Cyan | `#00E5FF` |
| Orange | `#FF6D00` |
| Purple | `#D500F9` |
| Green | `#00E676` |
| Red | `#FF1744` |
| White | `#FFFFFF` |
| Yellow | `#FFEA00` |

## Requirements

- **Watch:** Garmin Epix Pro (Gen 2) 42mm
- **SDK:** Connect IQ SDK 4.2.0+
- **IDE:** VS Code with [Monkey C Extension](https://marketplace.visualstudio.com/items?itemName=garmin.monkey-c)

## Getting Started

### 1. Install the Connect IQ SDK

Download from the [Garmin Developer site](https://developer.garmin.com/connect-iq/sdk/).

### 2. Open in VS Code

```bash
code garmin-epix-watchface/
```

### 3. Build & Run

1. Open the Command Palette (`Cmd+Shift+P`)
2. Run **"Monkey C: Build for Device"**
3. Select **"epix Pro (Gen 2) 42mm"** as the target
4. The simulator will launch with your watch face

### 4. Side-load to Watch

1. Build the `.iq` package via **"Monkey C: Export Project"**
2. Connect your Epix Pro via USB
3. Copy the `.iq` file to `GARMIN/Apps/` on the watch
4. Eject and the watch face will appear in your watch face list

## Project Structure

```
garmin-epix-watchface/
├── manifest.xml                  # App identity, device, permissions
├── monkey.jungle                 # Build configuration
├── resources/
│   ├── drawables/
│   │   └── drawables.xml         # Launcher icon
│   ├── strings/
│   │   └── strings.xml           # Localized strings
│   ├── properties.xml            # Default settings values
│   └── settings/
│       └── settings.xml          # User-configurable settings
├── source/
│   ├── PulseWatchFaceApp.mc      # App entry point
│   ├── PulseWatchFaceView.mc     # Main watch face rendering
│   └── PulseWatchFaceDelegate.mc # Input delegate
├── .gitignore
└── README.md
```

## API Reference

| Data Field | API Used |
|-----------|----------|
| Time | `System.getClockTime()` |
| Date | `Time.Gregorian.info()` |
| Heart Rate | `Activity.getActivityInfo().currentHeartRate` / `ActivityMonitor.getHeartRateHistory()` |
| Steps | `ActivityMonitor.getInfo().steps` |
| Battery | `System.getSystemStats().battery` |
| Calories | `ActivityMonitor.getInfo().calories` |
| Distance | `ActivityMonitor.getInfo().distance` |
| Weather | `Weather.getCurrentConditions()` |
| SpO2 | `SensorHistory.getOxygenSaturationHistory()` |

## License

MIT
