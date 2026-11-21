# ByteWatch

Free, open-source **macOS menu-bar traffic monitor** by KaleoTechSolutions.

See **today’s** download/upload, **which apps** used the most data, and keep **historical** day reports — without a paid subscription.

Built for Mac users on **phone hotspots** and other metered connections.

## Features (v0.1)

- Menu-bar live rates + today’s total
- Today view: per-app breakdown
- History view: previous days + per-app detail
- CSV export
- Launch at Login on by default (first-run consent)

## Requirements

- macOS 14 or later
- Xcode 15+ (to build)

## Build & run (recommended)

```bash
git clone https://github.com/etopeojo/ByteWatch.git
cd ByteWatch
open ByteWatch.xcodeproj
```

In Xcode: select the **ByteWatch** scheme → **Run** (⌘R).

Or from the terminal:

```bash
xcodebuild -scheme ByteWatch -configuration Debug -derivedDataPath ./build CODE_SIGNING_ALLOWED=NO build
open ./build/Build/Products/Debug/ByteWatch.app
```

### First open tip

Unsigned / locally built apps may be blocked once by Gatekeeper. If macOS refuses to open ByteWatch:

1. **Right-click** the app → **Open** → **Open**, or  
2. `xattr -dr com.apple.quarantine /path/to/ByteWatch.app`

## How it works

ByteWatch samples:

1. **Interface counters** (Wi‑Fi / Ethernet `en*`) for absolute totals  
2. **Per-process bytes** via `nettop` every few seconds  

Deltas are stored locally in:

`~/Library/Application Support/ByteWatch/usage.sqlite`

**Privacy:** data stays on your Mac. No telemetry in v0.1.

## Limitations

- Usage is only recorded **while ByteWatch is running** (use Launch at Login)
- Short-lived processes between samples may be under-counted
- This is an accounting tool, **not** a firewall (it does not block apps)
- Notarized “double-click install” builds are planned when an Apple Developer account is available

## Roadmap

See [docs/DISTRIBUTION_PLAN.md](docs/DISTRIBUTION_PLAN.md) for the public launch path (GitHub → community → notarization later).

## License

MIT © 2026 KaleoTechSolutions
