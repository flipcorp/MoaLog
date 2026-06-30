# MoaLog

Personal iOS app for tracking medication compliance, neuropathic and muscular pain, and mood.

## Requirements

- Xcode 16+ (tested with Xcode 26.5)
- iOS 18+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) for project generation

## Setup

```bash
cd ~/Projects/MoaLog
xcodegen generate
open MoaLog.xcodeproj
```

Select a development team in the MoaLog target signing settings, then build and run on a simulator or device.

## Features

- **Today** — medication compliance summary, next dose, recent logs, quick-log shortcuts
- **Log** — neuropathic/muscular pain (0–10) and mood (1–5)
- **History** — filterable chronological feed with swipe-to-delete
- **Medications** — CRUD, daily schedules, local reminder notifications with Taken/Skipped actions
- **Settings** — notification status, HealthKit placeholder for future integration

## Data

All data is stored locally with SwiftData. No cloud sync in v1.

## Regenerate Xcode project

After editing `project.yml` or adding files:

```bash
xcodegen generate
```
