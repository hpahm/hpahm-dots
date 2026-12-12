# Dotfiles

Personal Hyprland & Quickshell desktop configuration (`ii` base with a custom Dynamic Island top bar).

## Structure

```text
.
├── .config/
│   ├── hypr/                # Hyprland, Hyprlock, Hypridle & custom configs
│   └── quickshell/ii/       # Quickshell desktop shell
│       ├── modules/ii/bar/  # Top bar, DynamicIsland, MarqueeText & bar widgets
│       ├── panelFamilies/   # Panel family loaders (IllogicalImpulse & Waffle)
│       └── services/        # System services (Audio, Battery, Mpris, Notifications, Privacy, ...)
└── README.md
```

## Highlights

- **Dynamic Island (`modules/ii/bar/DynamicIsland.qml`)**
  - **Minimalist Idle Pill:** Centered black pill displaying the clock (`#F5F5F7`) with `1px` subtle border.
  - **Priority State Machine:**
    1. **Charging Alert:** Green border glow, animated progress bar, and pulsing bolt icon on plug-in.
    2. **System Alerts:** Automatic alerts for low battery (`< 15%`) and sustained high CPU/RAM load (`>= 90%` for 5s, with a 2-minute cooldown).
    3. **Notifications:** Two-step UX — compact 1-line pill on arrival, expands on hover with app icon, multi-line body, and close button; left-click invokes default action / focuses the app window, right-click dismisses.
    4. **Media (MPRIS):** Compact pill with album art, marquee title (`MarqueeText.qml`), and visualizer bars; expands on hover with playback controls and an interactive seekbar. Left-click focuses the active media window.
  - **Privacy Indicators:** Real-time PipeWire stream detection for active microphone and screen sharing, with per-app hover tooltips.
- **Balanced Top Bar (`modules/ii/bar/BarContent.qml`)**
  - Strictly centered Dynamic Island, left window/sidebar controls, and a right-aligned cluster (`Weather` → `Battery` → `SysTray` → `System Icons`).

## Usage

1. Clone this repository into `~/dotfiles` (or symlink `.config/hypr` and `.config/quickshell` to `~/.config/`).
2. Start or reload Quickshell:
   ```bash
   killall qs; qs -c ii &
   ```
3. Check logs if needed:
   ```bash
   qs log -c ii --tail 30
   ```
