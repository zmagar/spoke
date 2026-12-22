# AGENTS.md — Spoke watch face

Build the Connect IQ watch face described in `SPEC.md`. SPEC.md is the source of truth; if this file and SPEC.md disagree, SPEC.md wins.

## Environment

- Windows 11, PowerShell. Connect IQ SDK installed; `monkeyc`, `monkeydo` and `connectiq` are on PATH.
- Target device id: `epix2`. Device files are already downloaded.
- Developer key: `developer_key.der` in this folder (the same key as Ridge, copied in). It is git-ignored. Never print, copy elsewhere or regenerate it.
- A finished sibling face lives in `..\ridge`. You may read it and copy code from it (data reads, formatting, always-on technique, run.ps1). Never modify anything in `..\ridge`.

## Build

```
monkeyc -d epix2 -f monkey.jungle -o bin\Spoke.prg -y developer_key.der -w
```

A task is not done until this command exits 0 with no warnings. Paste the actual final lines of its output in your summary.

## Run in the simulator

Use `run.ps1` (adapted from Ridge): build, copy `bin\Spoke-settings.json` to `%TEMP%\com.garmin.connectiq\GARMIN\Settings\SPOKE-settings.json`, then `monkeydo bin\Spoke.prg epix2`. You may run it, but you cannot see the simulator; the human checks visuals.

## Rules

- Work in small steps. After each step: build, then stop and summarize the files changed, the build output, and what to check in the simulator.
- Check every Toybox API against the SDK docs before using it. Don't guess.
- Every sensor read can return null. Show the fallbacks from SPEC.md §3.
- Derive all positions and sizes from the screen size. No hard-coded smaller canvas.
- Keep `onUpdate` cheap. Read data at most once per second, plus once at wake.
- Always-on mode (§5) is a hard requirement.
- Icons and artwork must be original. Do not copy icons or images from other watch faces, Garmin, or the web.
- Do not commit or push; the human does that. Do not add dependencies.

## Order of work

1. Skeleton: manifest (new app id, epix2, watchface, permissions), jungle, run.ps1, the stacked time only. Build and launch.
2. Data layer and the data-driven slot structure (§3, architecture), with all eight slots rendering real values and fallbacks, plus the hairline dividers.
3. Side gauges.
4. Icons.
5. Always-on layout (§5).
6. Wake animation (§4) and settings (§6).
7. Acceptance tests (§8): what you verified, and what the human must check, with exact steps.
