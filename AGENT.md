# MoleApp — Agent Context

## What This Project Is

**MoleApp** is a native macOS GUI application that wraps [Mole](https://github.com/tw93/Mole) — an open-source CLI tool that combines CleanMyMac, AppCleaner, DaisyDisk, and iStat Menus into a single binary. The goal is to give Mole a beautiful, premium, native SwiftUI frontend so non-terminal users can access its full power through a polished macOS app.

This is a **frontend-only project**. We do not modify Mole's backend. Mole's CLI (`mo`) is the engine — MoleApp is the dashboard.

---

## What Mole's Backend Does

Mole is a hybrid CLI tool written in **Go + Bash**:

- **Bash scripts** (`bin/`, `lib/`) — handle all macOS system operations: cleaning caches, removing apps, optimizing services, purging project artifacts. Shell is used because it orchestrates macOS-native tools (`launchctl`, `mdutil`, `defaults`, `osascript`).
- **Go binaries** (`cmd/analyze/`, `cmd/status/`) — power the two performance-critical commands: disk analysis (parallel file scanning with worker pools) and live system monitoring (CPU, memory, disk, network at ~80ms tick rate).

### Key CLI Commands We Wrap

| Command | Description | Output |
|---|---|---|
| `mo status --json` | Live system metrics | JSON |
| `mo analyze --json <path>` | Disk usage breakdown | JSON |
| `mo clean` | Deep cache cleanup | Streamed text |
| `mo clean --dry-run` | Preview what would be cleaned | Streamed text |
| `mo uninstall` | Remove apps + hidden remnants | Interactive |
| `mo optimize` | Rebuild caches, reset services | Streamed text |
| `mo purge` | Remove project build artifacts | Interactive |
| `mo installer` | Find and remove installer files | Interactive |

`mo status` and `mo analyze` support `--json` — use these for structured data in the UI. All other commands stream human-readable text line-by-line to stdout.

---

## Repo Structure

```
MoleApp/                              ← This repo (your GUI)
├── AGENT.md                          ← This file
├── README.md
├── MoleApp.xcodeproj/
├── MoleApp/
│   ├── MoleAppApp.swift              ← Entry point, WindowGroup + MenuBarExtra
│   ├── Views/
│   │   ├── SidebarView.swift         ← Navigation sidebar
│   │   ├── StatusView.swift          ← mo status --json → live dashboard
│   │   ├── CleanView.swift           ← mo clean --dry-run → confirm → run
│   │   ├── UninstallView.swift       ← App picker list
│   │   ├── AnalyzeView.swift         ← mo analyze --json → treemap
│   │   ├── OptimizeView.swift        ← mo optimize
│   │   ├── PurgeView.swift           ← mo purge
│   │   └── InstallerView.swift       ← mo installer
│   ├── Services/
│   │   └── MoleRunner.swift          ← Core: spawns `mo` as subprocess
│   ├── Models/
│   │   ├── SystemStatus.swift        ← Codable structs for mo status --json
│   │   └── DiskEntry.swift           ← Codable structs for mo analyze --json
│   └── Resources/
│       └── Assets.xcassets
└── mole/                             ← Git submodule → github.com/tw93/Mole
    ├── bin/                          ← Shell entry points (clean.sh, etc.)
    ├── cmd/
    │   ├── analyze/                  ← Go: disk analyzer
    │   └── status/                   ← Go: system monitor
    ├── lib/                          ← Shared shell logic
    └── install.sh
```

---

## Architecture

```
User clicks "Deep Clean" in SwiftUI
         ↓
CleanView.swift calls MoleRunner
         ↓
MoleRunner spawns: Process() → /Contents/MacOS/mo clean --dry-run
         ↓
stdout streams line by line via Pipe + AsyncStream
         ↓
@Published var logLines: [String] updates
         ↓
SwiftUI log view re-renders each line in real time
         ↓
User confirms → MoleRunner runs: mo clean (for real)
```

For `mo status --json` and `mo analyze --json`, the flow is:

```
MoleRunner.status() → runs mo status --json → collects full stdout
         ↓
JSONDecoder().decode(SystemStatus.self, from: data)
         ↓
@Published var status: SystemStatus drives SwiftUI views
         ↓
Timer.publish(every: 2) triggers refresh loop
```

---

## MoleRunner.swift — Core Service

This is the most important file. It is an `actor` that wraps all subprocess calls.

```swift
import Foundation

actor MoleRunner {

    // Finds the mo binary — bundled in app first, fallback to Homebrew
    private func molePath() -> String {
        if let bundled = Bundle.main.path(forAuxiliaryExecutable: "mo") {
            return bundled
        }
        return "/opt/homebrew/bin/mo"
    }

    // Streams output line-by-line — use for clean, optimize, purge, etc.
    func stream(_ args: [String]) -> AsyncStream<String> {
        AsyncStream { continuation in
            Task {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: molePath())
                process.arguments = args

                let pipe = Pipe()
                process.standardOutput = pipe
                process.standardError = pipe

                pipe.fileHandleForReading.readabilityHandler = { handle in
                    let data = handle.availableData
                    if let line = String(data: data, encoding: .utf8), !line.isEmpty {
                        continuation.yield(line)
                    } else {
                        continuation.finish()
                    }
                }

                try? process.run()
                process.waitUntilExit()
                continuation.finish()
            }
        }
    }

    // Collects full output — use for --json commands
    private func collect(_ args: [String]) async throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: molePath())
        process.arguments = args

        let pipe = Pipe()
        process.standardOutput = pipe

        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        return String(data: data, encoding: .utf8) ?? ""
    }

    // Typed methods
    func status() async throws -> SystemStatus {
        let json = try await collect(["status", "--json"])
        return try JSONDecoder().decode(SystemStatus.self, from: Data(json.utf8))
    }

    func analyze(path: String = "~") async throws -> DiskAnalysis {
        let json = try await collect(["analyze", "--json", path])
        return try JSONDecoder().decode(DiskAnalysis.self, from: Data(json.utf8))
    }
}
```

---

## JSON Models

These match the output of `mo status --json` and `mo analyze --json`.

```swift
// SystemStatus.swift
struct SystemStatus: Codable {
    let host: String
    let healthScore: Int
    let cpu: CPUInfo
    let memory: MemoryInfo
    let disks: [DiskInfo]
    let uptime: String

    enum CodingKeys: String, CodingKey {
        case host, uptime, disks
        case healthScore = "health_score"
        case cpu, memory
    }
}

struct CPUInfo: Codable {
    let usage: Double
    let logicalCpu: Int
    let load: [Double]

    enum CodingKeys: String, CodingKey {
        case usage
        case logicalCpu = "logical_cpu"
        case load
    }
}

struct MemoryInfo: Codable {
    let total: Int
    let used: Int
    let usedPercent: Double

    enum CodingKeys: String, CodingKey {
        case total, used
        case usedPercent = "used_percent"
    }
}

struct DiskInfo: Codable {
    let path: String
    let total: Int
    let used: Int
    let free: Int
}

// DiskEntry.swift
struct DiskAnalysis: Codable {
    let path: String
    let entries: [DiskEntry]
    let totalSize: Int
    let totalFiles: Int

    enum CodingKeys: String, CodingKey {
        case path, entries
        case totalSize = "total_size"
        case totalFiles = "total_files"
    }
}

struct DiskEntry: Codable, Identifiable {
    var id: String { path }
    let name: String
    let path: String
    let size: Int
    let isDir: Bool

    enum CodingKeys: String, CodingKey {
        case name, path, size
        case isDir = "is_dir"
    }
}
```

---

## Design Language

The app uses a **dark, premium, utilitarian** aesthetic — think Linear meets native macOS:

- **Background**: `#161616` (main), `#111111` (sidebar), `#1e1e1e` (cards)
- **Accent**: `#7dd87e` (green — health/success), `#4d9fff` (blue — info), `#f5a623` (amber — warning), `#ff7060` (coral — danger)
- **Typography**: DM Sans (UI), DM Mono (metrics, numbers, log output)
- **Borders**: `rgba(255,255,255,0.07)` — subtle 1px separators
- **Sidebar**: 200px wide, nav items with icon + label, health score pill at bottom
- **Cards**: `border-radius: 10px`, dark surface, no drop shadows
- **Log views**: Monospace, dark terminal-style, streaming line by line
- **Confirmation flows**: Always show `--dry-run` output first, then a confirm button to run for real

### Window Setup

```swift
// MoleAppApp.swift
@main
struct MoleAppApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 900, minHeight: 580)
        }
        .windowStyle(.hiddenTitleBar)           // Custom titlebar
        .commands { /* hide default menus */ }

        MenuBarExtra("Mole", systemImage: "circle.fill") {
            MenuBarView()                        // Quick health score + actions
        }
    }
}
```

---

## Git Setup & Keeping Mole in Sync

### Initial Setup

```bash
# 1. Create MoleApp repo on GitHub, then clone
git clone https://github.com/YOUR_USERNAME/MoleApp && cd MoleApp

# 2. Add Mole as a git submodule (tracks tw93's original repo)
git submodule add https://github.com/tw93/Mole mole
git commit -m "add mole as submodule"
git push

# 3. Open Xcode → New Project → macOS App → SwiftUI
#    Save inside the MoleApp/ folder
```

### Pulling Upstream Mole Updates

When tw93 pushes new commits to Mole:

```bash
cd mole
git pull origin main        # fetch latest from tw93/Mole

cd ..
git add mole
git commit -m "chore: update mole submodule to latest"
git push
```

You control exactly when upstream changes land — no automatic surprises.

### Cloning the Repo Fresh (for collaborators)

```bash
git clone --recurse-submodules https://github.com/YOUR_USERNAME/MoleApp
```

Or if already cloned without submodules:

```bash
git submodule update --init --recursive
```

---

## Bundling the `mo` Binary in the App

Users should not need to install Mole separately. Add a **Run Script Build Phase** in Xcode to compile and bundle the binary:

**Xcode → Target → Build Phases → + → New Run Script Phase:**

```bash
# Build mole from submodule
cd "${SRCROOT}/mole"
bash install.sh

# Copy binary into app bundle
cp ./bin/mo "${BUILT_PRODUCTS_DIR}/${PRODUCT_NAME}.app/Contents/MacOS/mo"
```

`MoleRunner.swift` finds it via:

```swift
Bundle.main.path(forAuxiliaryExecutable: "mo")
```

---

## Build Order — Start Here

Build in this exact order so you always have real data driving the UI:

1. **`MoleRunner.swift`** — Get `mo status --json` decoding and returning a `SystemStatus` struct. Verify in a unit test or debug print before touching any views.

2. **`StatusView.swift`** — Build the live dashboard first. It's the most visual, uses real JSON data, and gives you instant feedback that the subprocess layer works. Poll every 2 seconds with `Timer.publish`.

3. **`CleanView.swift`** — Implement the dry-run → confirm → stream flow. This pattern (dry-run preview + confirm button + streaming log) is reused in `OptimizeView`, `PurgeView`, and `InstallerView` — get it right once here.

4. **`AnalyzeView.swift`** — Decode `mo analyze --json` and render a treemap using SwiftUI `Canvas`. Each `DiskEntry` maps to a rectangle proportional to its `size`.

5. **`UninstallView.swift`** — List apps from `/Applications` using `FileManager`, let the user select, call `mo uninstall`.

6. **Remaining views** — `OptimizeView`, `PurgeView`, `InstallerView` all follow the CleanView pattern.

7. **`MenuBarExtra`** — Show health score + quick-launch buttons for Clean and Status.

---

## Important Notes for the Agent

- **Never modify files inside `mole/`** — that is the upstream submodule. All code lives in `MoleApp/`.
- **The `mo` binary must be found before any view renders** — add an onboarding check on launch: if `molePath()` returns nothing, show a setup screen prompting Homebrew install.
- **All destructive commands** (`clean`, `uninstall`, `purge`, `installer`) must show a `--dry-run` preview and require explicit user confirmation before running without `--dry-run`.
- **`mo status --json` is piped** — when stdout is not a TTY, Mole auto-switches to JSON. No need to pass `--json` explicitly when using `Process()`, but passing it explicitly is safer and more readable.
- **Entitlements** — the app needs `com.apple.security.temporary-exception.mach-lookup.global-name` to spawn subprocesses. Set `Hardened Runtime` to enabled in Xcode signing settings.
- **Minimum deployment target**: macOS 13.0 (for `MenuBarExtra` and latest SwiftUI APIs).
