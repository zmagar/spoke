# Watch face spec: "Spoke" (dense digital), v1

A second Connect IQ watch face for the Garmin epix (Gen 2), separate from Ridge. A stacked digital time in the center, two side gauges hugging it, and eight data slots arranged radially around the edge. The design is original: do not copy any existing store face's artwork, icons or exact layout.

## 1. Target and toolchain

Same as Ridge.
- **Device:** epix (Gen 2), Connect IQ device id `epix2`. Round 416×416 AMOLED.
- **Language:** Monkey C, Connect IQ SDK on PATH. Build with `monkeyc`, test in the simulator.
- **App type:** `watchface`, its own app id (not Ridge's). Sideloaded as `Spoke.prg`.
- **Reuse allowed:** the data-reading and formatting code, the always-on technique and `run.ps1` from `../ridge` may be copied and adapted. Do not modify `../ridge`.

## 2. Look and feel

- Pure black background. No filled wedges or panels behind the slots.
- **Hairline radial dividers** (1–2 px, dark grey) separate the eight slots in the outer ring. They don't reach the center.
- One accent color from settings (same five as Ridge: Amber default, Teal, Lime, Ice blue, Rose). Everything else is white or grey at two levels.
- Icons are original 20 px line drawings with a 2 px stroke. Use grey unless a field specifies a different color.

## 3. Layout (high-power mode)

Center at (208, 208). Radii are approximate. Derive everything from `dc.getWidth()`; hard-code nothing for a smaller canvas.

### Center: time

| Element | Look |
|---|---|
| **Hours** | Large, solid. Style is a setting (§6): accent, white, or a vertical gradient from accent to a lighter tint. Cap height about 95–105 px. Sits above center. |
| **Minutes** | Same size, **outline only** (2–3 px stroke), white. Sits below center, directly under the hours. |
| **Seconds** | Small, accent, to the right of the minutes, aligned to their bottom. High-power only, and off when the setting says so. |
| 12/24 h | Follows the device. 12-hour shows no leading zero on the hours. Minutes always have two digits. |

### Side gauges (inner ring, radius about 125 px)

- **Left: Body Battery.** An arc from about 7:30 to 10:30 o'clock, made of 10 short segments with small gaps. Lit segments use level colors: ≥60 accent, 25–59 grey-white, <25 soft red. Unlit segments are dark grey.
- **Right: steps toward goal.** A mirrored arc from about 1:30 to 4:30, with 10 segments in the accent color. When the goal is reached, all segments are lit plus a small check mark at the top end.
- The gauges carry no numbers; the numbers live in the slots.

### Outer ring: eight slots (radius about 165 px to the slot center)

The table gives the defaults, clockwise from the top. Center the icon or weekday above the value. Start values at 24 px and measure the rendered text before choosing a smaller size. Keep a 12 px edge inset and clear the gauges, icons and dividers in every position. On epix2 the upper diagonals and vertical axis allow 68 × 24 px for the value, and the other four positions allow 60 × 24 px.

| # | Position | Field | Value shown | Missing data |
|---|---|---|---|---|
| 1 | 12 o'clock | Day and date | `TUE` above `22` (day of month in accent) | (always present) |
| 2 | 1:30 | Weather | Condition icon plus temperature, e.g. `3°` | slot shows `--` |
| 3 | 3 o'clock | Recovery time | Grey circular arrow above white whole hours, e.g. `14h` or `0h` when fully recovered | `--` |
| 4 | 4:30 | Steps | Number, e.g. `3936` | `--` |
| 5 | 6 o'clock | Watch battery | Battery icon plus `83%`; icon turns soft red below 20% | `--` |
| 6 | 7:30 | Heart rate | Heart icon plus current or last known value | `--` |
| 7 | 9 o'clock | Body Battery | Number, with level color as in the gauge | `--` |
| 8 | 10:30 | Sun | Next event: a sunrise icon plus time before sunrise, a sunset icon plus time after it | `--:--` |

### Additional choices

| Field | Icon and value | Missing data | Native hold target |
|---|---|---|---|
| Notifications | Bell in accent when positive, grey otherwise. Show the count in white. | `0` | Notification count |
| Resting heart rate | Bed, configured resting rate in bpm | `--` | None |
| Stress | Dial, current score from 0 to 100 | `--` | Stress |
| Weekly running distance | Runner, weekly total in km or mi | `--` | Weekly run distance |
| Distance today | Route, distance since midnight in km or mi | `--` | None |
| Floors climbed | Stairs, daily floors | `--` | Floors climbed |
| Calories | Flame, total daily kcal | `--` | Calories |
| Empty | Leave the sector blank and retain the dividers | Blank | None |

Keep the eight positions independent of the field IDs. Draw and handle presses from the same saved mapping. A hold in the outer ring opens the assigned field's native complication when available. The default targets are date, current weather, recovery time, steps, battery, heart rate, Body Battery and the displayed sun event. Missing targets and launch failures do nothing. The gauges always show Body Battery and step progress.

## 4. Wrist-raise moment (high-power, about 10 s)

- On wake, both side gauges light up segment by segment from empty to their current value over about 600 ms.
- Timers stop on `onEnterSleep`, on completion and when hidden. Data is read at most once per second plus once at wake; animation frames reuse the last readings.

## 5. Always-on mode

Same rules as Ridge, and they're mandatory:
- When `requiresBurnInProtection` is true and the face sleeps: draw **hours and minutes stacked, both as thin outlines**, grey, at about 80% of high-power size, plus a small date below. No gauges, slots, dividers, icons or seconds.
- At most 10% of pixels lit, shifting every minute (interlacing as in Ridge is fine), with no pixel lit for more than 3 minutes.
- Must pass the simulator's 24-hour heat map.

## 6. Settings (v1)

- Accent color: Amber (default), Teal, Lime, Ice blue, Rose.
- Hours style: Gradient (default), Accent, White.
- Show seconds: on/off (default on).
- On the watch, **Slots** lists eight positions from 12:00 to 10:30 with the current field under each. Choose any of the 16 fields, including duplicates or Empty. Persist each choice independently in `Slot1` through `Slot8`. Invalid values use that position's default. **Reset slots** restores all eight defaults and preserves the other settings.

Changes apply without restarting.

## 7. Data sources

Use Ridge's data sources and check them against the SDK docs.
- Recovery time uses `ActivityMonitor.getInfo().timeToRecovery` in whole hours. Press and hold to open `COMPLICATION_TYPE_RECOVERY_TIME` when available.
- Notifications use `System.getDeviceSettings().notificationCount`. Resting heart rate uses `UserProfile.getProfile().restingHeartRate` with the UserProfile permission.
- Reuse `ActivityMonitor.getInfo()` for `stressScore` (30-second average), `distance` (cm), `floorsClimbed` and `calories` (kcal). These reads need no additional permission.
- Weekly running distance uses the discovered `COMPLICATION_TYPE_WEEKLY_RUN_DISTANCE` ID and `Complications.getComplication(id).value` in meters, with ComplicationSubscriber permission. Read it and the profile only when selected.
- Follow `System.getDeviceSettings().distanceUnits`. Use 1,000 meters per km or 1,609.344 meters per mile. Show one decimal below 100 and whole units thereafter. Bound distances at `9999+km` or `9999+mi` and counts above six digits at `999k+`.

## 8. Acceptance tests

1. Builds for `epix2` with no errors and no warnings.
2. Runs 10 simulated minutes, switching always-on and high power, with no runtime errors.
3. The 24-hour heat map passes in always-on mode.
4. With weather and position removed, slots show their fallbacks and nothing crashes.
5. 12/24 h and metric/statute switch correctly without a restart. The widest times (`10:08`, `23:58`) don't collide with the seconds or gauges.
6. Every setting in §6 works.
7. On the real watch: readable at a glance, always-on face visible while worn, all eight slots show real data after a sync.
8. Rotate all 16 choices through all eight positions. Check the widest values, placement, empty slots and press targets. Verify a duplicate selection, reopening the menu, invalid property fallback, and resetting only the eight slot properties.
