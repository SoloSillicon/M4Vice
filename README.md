# M4Vice

A native macOS launcher for **WinMac-M4** (`54821e1`) on Apple Silicon, tuned around **Apple M4 (16 GB unified memory)** with **For This Mac** hardware-tier auto-detection, **For M4 Mac** (~50 FPS target), and **M4 Mac Performance** (lower hitches / calm foliage).

[Download v1.0.0 DMG](../../releases/tag/v1.0.0) · [Installation](#installation) · [Benchmarks](#benchmarks--screenshots) · [Compatibility](#mac-compatibility)

![M4Vice Dashboard](Assets/dashboard.png)

## Why I Built M4Vice

I built **M4Vice** so I could keep my working `WinMac-M4` setup reproducible, backed up, and easy to launch on an **M4 Mac (16 GB)** without losing tuned environment flags between experiments. Alongside the two M4-focused cards on the Dashboard, the launcher includes a dynamic **For This Mac** banner in **Graphics & Presets** that adapts recommendations to other Apple Silicon memory tiers.

## What's Included in v1.0.0

- **Dashboard (Home):** Clean two-column **For M4 Mac** and **M4 Mac Performance** cards above the four **Official Presets**.
- **For This Mac (Graphics & Presets Banner):** Detects chip brand and unified memory to recommend the closest matching tier:
  - **8 GB / ≤ 12 GB:** Best-effort warning with a safe `720p` / `16gb` fallback (`0.50/0.30/0.30`, `WINMAC_WAIT_FOR_CULL=0`, `RAYS=0`).
  - **16 GB:** Uses the `16gb` profile (`Verified on M4 16 GB` on M4; `Auto-Tuned (16 GB)` on other 16 GB Macs).
  - **24–32 GB:** `1664x936`, MetalFX, `WINMAC_METAL_RETINA=0`, `0.60/0.40/0.40`, `WINMAC_WAIT_FOR_CULL=0`, `RAYS=0`.
  - **36 GB+:** `1920x1080`, MetalFX, `WINMAC_METAL_RETINA=0`, `0.70/0.50/0.50`, `WINMAC_WAIT_FOR_CULL=1`, `RAYS=0`.
- **Simultaneous Input Default:** Leaves `WINMAC_KEYMAP` unset (`auto`) so `play-main-mac.sh` defaults to `pc` + `WINMAC_ONE_PAD=1`, keeping controller and keyboard/mouse usable together (`xbox` remains available in the picker as an explicit override that sets `WINMAC_ONE_PAD=0`).
- **Backups & Guardrails:** Snapshot exports, benchmark logs, dry-run inspection, and preset lock tests.

![Graphics & Presets — For This Mac Banner](Assets/graphics-presets-for-this-mac.png)

## Benchmarks & Screenshots

All local testing below was captured on **Apple M4 (16 GB)** paired with **WinMac-M4 (`54821e1`)** at `1280x720` with MetalFX (`0.60/0.40/0.40`, `WINMAC_WAIT_FOR_CULL=0`, `WINMAC_METAL_RETINA=0`, `WINMAC_METAL_SINGLE_CLAMP=1`, `WINMAC_METAL_GOVERNOR=0`, `WINMAC_SET=16gb`).

| Scene | Approx. FPS | Notes |
| --- | --- | --- |
| Balcony view | ~50 FPS | Lighter outdoor framing with MetalFX frame generation |
| City / highway driving | ~33 FPS | Heavier traffic and streaming load; occasional dark city patches occur under `RAYS=0` |

| Balcony (~50 FPS) | Highway Driving (~33 FPS) |
| --- | --- |
| ![Balcony ~50 FPS](Assets/balcony-50fps.png) | ![City driving ~33 FPS](Assets/city-driving-33fps.png) |

<div align="center">
  <p><strong>Gameplay Capture</strong> · Apple M4 (16 GB) · <code>WinMac-M4</code> <code>54821e1</code></p>
  <a href="https://youtube.com/shorts/VmIHM3TgwIQ">
    <img src="https://img.youtube.com/vi/VmIHM3TgwIQ/hqdefault.jpg" alt="M4Vice Gameplay Demo" width="380" />
  </a>
  <br /><br />
  <a href="https://youtube.com/shorts/VmIHM3TgwIQ">
    <img src="https://img.shields.io/badge/Watch_Gameplay_Short-FF0000?style=for-the-badge&logo=youtube&logoColor=white" alt="Watch on YouTube" />
  </a>
</div>

## Mac Compatibility

| Memory / Chip Tier | Behavior |
| --- | --- |
| **Apple M4 · 16 GB** | Verified reference rig for **For M4 Mac** and **M4 Mac Performance** |
| **Other 16 GB Apple Silicon** | Auto-tuned `16gb` 720p MetalFX baseline |
| **8 GB / ≤ 12 GB** | Warning banner + conservative fallback |
| **24–32 GB** | Higher `1664x936` MetalFX auto-tier |
| **36 GB+** | `1920x1080` MetalFX auto-tier |

Performance varies heavily by macOS version, thermal headroom, shader state, and game build.

## Installation

1. Grab **`M4Vice-v1.0.0.dmg`** from [Releases](../../releases/tag/v1.0.0), mount it, and drag **`M4Vice.app`** into `/Applications`.
2. If Gatekeeper blocks first launch (ad-hoc signed, not notarized):
   - Right-click **`M4Vice.app`** → **Open**, or run `xattr -dr com.apple.quarantine /Applications/M4Vice.app`.
3. Open **M4Vice**, select your local **`WinMac-M4`** checkout and your own compatible game executable.
4. Apply **For This Mac** in **Graphics & Presets** (or pick **For M4 Mac** / **M4 Mac Performance** on the Dashboard), run **Dry Run** to verify flags, and launch.

## Credits & Disclaimer

- Built on upstream **WinMac** / `WinMac-M4` (`54821e1`) and its contributors.
- No game files, binaries, keys, saves, or proprietary Apple toolkits are included; bring only software and builds you legally own.
