# Spoke

A dense digital watch face for the Garmin epix (Gen 2), written in Monkey C for Connect IQ. It has eight data slots around a large stacked time, and you can change what each slot shows from the watch itself.

<p>
  <img src="docs/spoke.png" width="300" alt="Spoke with the wrist raised">
  <img src="docs/spoke-always-on.png" width="300" alt="Spoke in always-on mode">
</p>

*Simulator screenshots: wrist raised (left) and always-on mode (right).*

## Features

- **Eight configurable slots.** Choose from 15 fields, including steps, heart rate, recovery time, weather, weekly running distance and the next sunrise or sunset, or leave a slot empty.
- **Two side gauges** for Body Battery and progress toward the daily step goal. They fill when you raise your wrist.
- **Press and hold** a slot to open the matching Garmin screen, where the watch has one.
- **Always-on mode** with outline digits that shift every minute to protect the AMOLED display.
- **Settings on the watch:** five accent colors, three hour styles, seconds on or off, and the slot picker.

## How it works

| File | Role |
|---|---|
| `source/SpokeView.mc` | Drawing, wake animation and always-on layout |
| `source/SpokeSlots.mc` | Slot positions, field types and one renderer per field |
| `source/SpokeData.mc` | Sensor and weather reads, caching and formatting |
| `source/SpokeGauges.mc` | Side gauges |
| `source/SpokeIcons.mc` | Icons and weather mapping |
| `source/SpokeSettings.mc` | On-watch settings menu |
| `source/SpokePressDelegate.mc` | Press and hold |
| `source/SpokeTests.mc` | Automated tests |

Two design choices did most of the work:

- **Slots are data, not code.** Positions and field types are kept separate, so the slot picker could be added later without restructuring the face.
- **Sensors are read at most once a second.** Animation frames reuse the last reading, which keeps the animation smooth without extra sensor reads.

## Testing

- **Twelve automated tests** cover data fallbacks, formatting, saved settings, press targets and layout clearance, including all 128 combinations of field and slot.
- **Burn-in:** Garmin's 24-hour simulator test passes with peak luminance of 1.76%. The limit is 10%.
- **Missing data:** a field without data shows `--` or `--:--`.
- **On the watch:** I wear it on my own epix, where I checked readability, battery life, settings and press and hold.

## How it was built

This was an AI-assisted project. I worked from a written spec ([SPEC.md](SPEC.md)) and a set of rules for the coding agent ([AGENTS.md](AGENTS.md)). I used Claude to draft the spec and review results, and OpenAI Codex to write the code in small steps.

I decided what the face should do, checked each step in the simulator, tested it on my wrist and controlled every commit. Real use changed the design: slot values got larger, recovery time replaced a notifications slot I never needed, and I added press and hold.

## Build

You need the [Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/), the epix (Gen 2) device files and your own developer key, saved as `developer_key.der` in this folder. The key is git-ignored.

```powershell
monkeyc -d epix2 -f monkey.jungle -o bin\Spoke.prg -y developer_key.der -w
```

`run.ps1` builds the face and loads it into a running simulator. To install it on a watch, connect the watch by USB and copy `bin\Spoke.prg` to `GARMIN\Apps`.

Only the epix (Gen 2) is supported.

## Related

[Ridge](https://github.com/zmagar/ridge) is my first face: simpler, with a sun arc across the top.

---

Not affiliated with or endorsed by Garmin.
