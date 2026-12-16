# 📋 CHANGED.md - Các thay đổi sửa lỗi KDE6 + Tính năng mới

> **Tóm tắt**: Quickshell (illogical-impulse) bị crash khi chạy trên KDE6/Plasma 6. File này ghi lại tất cả các thay đổi: **sửa lỗi KDE6** + **thêm 6 tính năng mới lớn**.

---

## 📦 Backup

| File | Kích thước | Mô tả |
|------|-----------|-------|
| `ii-backup-20261216-102527.tar.gz` | 915 KB | Chỉ sửa lỗi KDE6 |
| `ii-backup-20261216-110238-with-new-features.tar.gz` | 947 KB | Sửa KDE6 + 6 tính năng mới |

---

## 🎯 Phần 1: Sửa lỗi KDE6/Plasma 6 Compatibility

### 1. Biến môi trường KDE6 (3 files)
**Files**: `shell.qml`, `settings.qml`, `welcome.qml`

```qml
//@ pragma Env QT_QPA_PLATFORM=wayland
//@ pragma Env XDG_CURRENT_DESKTOP=Hyprland
//@ pragma Env XDG_SESSION_DESKTOP=Hyprland
//@ pragma Env QT_WAYLAND_DISABLE_WINDOWDECORATION=1
//@ pragma Env KDE_FULL_SESSION=false
//@ pragma Env DESKTOP_SESSION=Hyprland
//@ pragma Env QT_AUTO_SCREEN_SCALE_FACTOR=0
```

### 2. 3 Service có thể bật/tắt (Config.qml)
```qml
// System Tray - NGUYÊN NHÂN CRASH CHÍNH
tray: { enable: true }

// Notifications - Xung đột với kde-notification-daemon
notifications: { enable: true }

// Polkit - Xung đột với kde-polkit-agent
polkit: { enable: true }
```

### 3. Service Updates (Conditional Loading)
| Service | File | Thay đổi |
|---------|------|----------|
| TrayService | `services/TrayService.qml` | Wrap trong `enabled` check |
| Notifications | `services/Notifications.qml` | Dùng `Loader` cho NotificationServer |
| PolkitService | `services/PolkitService.qml` | Dùng `Loader` cho PolkitAgent |

### 4. ConflictKiller - QUAN TRỌNG
**File**: `services/ConflictKiller.qml`, `killDialog.qml`
- **XÓA hoàn toàn** việc check/kill `kded6`
- `kded6` là **ESSENTIAL** cho KDE6 (system tray, shortcuts, power management)
- Chỉ còn check notification daemons (mako, dunst)

### 5. UI Settings - KDE6 Compatibility
**File**: `modules/settings/ServicesConfig.qml`
Section mới: **Services → KDE6 Compatibility** với 3 toggle + tooltip hướng dẫn.

---

## 🚀 Phần 2: 6 Tính Năng Mới Lớn

### 1. 📊 Resource Dashboard (Dashboard tài nguyên hệ thống)
**Files mới**:
- `services/ResourcesExt.qml` - Service mở rộng (CPU per-core, GPU, Disk I/O, Network, Thermal, Fans, Top Processes)
- `modules/ii/resourceDashboard/ResourceDashboard.qml` - Panel UI với charts, gauges, tables

**Tính năng**:
- CPU: Total usage, per-core bars, temperature, frequency, governor, history chart
- Memory: RAM/Swap usage, history, details
- GPU: NVIDIA/AMD/Intel detection, usage, VRAM, temperature
- Disk: Per-device read/write/IOPS, partition usage
- Network: Per-interface RX/TX, total bandwidth, history chart
- Thermal: All thermal zones, max temp
- Fans: RPM, max speed
- Top 10 processes by CPU

**Shortcut**: `Super+Shift+R` (cần bind trong Hyprland)
**Config**: Settings → Services → Resource Dashboard

---

### 2. 🎯 Live Activities (Dynamic Island Enhancement)
**Files mới**:
- `services/LiveActivities.qml` - Quản lý activities từ nhiều nguồn
- `modules/ii/liveActivities/LiveActivities.qml` - Panel quản lý

**Activity Types**:
| Type | Source | Actions |
|------|--------|---------|
| `media` | MPRIS | Prev/Play/Next |
| `timer` | TimerService | Pause/Reset/Cancel |
| `download` | File watch (~/.part, .crdownload) | Open folder/Cancel |
| `recording` | wf-recorder detection | Stop |
| `custom` | IPC từ apps khác | Tùy chỉnh |

**Dynamic Island Integration**: Activities hiển thị trong Dynamic Island theo priority:
1. Charging alert
2. System alerts (battery/load)
3. Notifications
4. Media
5. Timers/Downloads/Recording

**Config**: Settings → Services → Live Activities

---

### 3. 📁 Dotfiles Sync (Quản lý dotfiles Git-based)
**Files mới**:
- `services/DotfilesSync.qml` - Git operations, stow/chezmoi/git-bare
- `modules/ii/dotfilesSync/DotfilesSync.qml` - Panel UI

**Features**:
- **4 Methods**: GNU Stow, Chezmoi, Git Bare, Symlink Script
- Auto-commit + Auto-push (configurable interval)
- Profile support (branches for different machines: laptop, desktop, server)
- Tracked files list, uncommitted changes diff
- Import/Export rules
- Secrets encryption (age/sops/gpg)
- Add file to repo từ UI

**Config**: Settings → Services → Dotfiles Sync
**Repo mặc định**: `~/dotfiles`

---

### 4. 🪟 Window Manager Assistant (Hyprland Rules Visualizer)
**Files mới**:
- `services/WindowManagerAssistant.qml` - Parse/generate window rules
- `modules/ii/windowManager/WindowManager.qml` - Panel UI

**Features**:
- **Layout Presets**: Default, Coding, Media, Gaming, Meeting (gaps, borders, workspace assignments)
- **Window Rules Editor**: Visual add/edit/remove rules (float, size, movetoworkspace, pin, opacity, blur...)
- **Scratchpad Manager**: Named scratchpads với toggle/launch
- **Current Windows List**: Xem tất cả cửa sổ để tạo rule
- **Window Swallowing**: Toggle terminal swallow child processes
- **Export/Import** rules to file
- **Auto-reload Hyprland** on change

**Config**: Settings → Services → Window Manager
**Config path**: `~/.config/hypr/hyprland.conf`

---

### 5. 🎮 Game Mode (Tự động tối ưu khi chơi game)
**Files mới**:
- `services/GameMode.qml` - Auto-detect games, apply/restore profile
- `modules/ii/gameMode/GameMode.qml` - Panel UI

**Auto-detection**:
- Process names: steam, lutris, heroic, bottles, wine, minecraft, etc.
- Window classes: Steam, Lutris, Heroic, Minecraft, Godot, Unity...

**Performance Profile** (khi game chạy):
| Setting | Action |
|---------|--------|
| CPU Governor | `performance` (all cores) |
| GPU Profile | AMD: `high` via power_dpm_force_performance_level |
| Compositor | Disable blur, shadows, animations |
| Notifications | Mute |
| Idle Inhibitor | Enable |
| Audio Latency | PipeWire period-size 1024 |
| MangoHud | Auto-launch |
| Discord RPC | Enable (nếu có client) |

**Restore**: Tự động restore khi game tắt

**Config**: Settings → Services → Game Mode
**Shortcut**: `Super+Shift+G` (cần bind)

---

### 6. ♿ Accessibility Suite (Truy cập dễ dàng)
**Files mới**:
- `services/AccessibilityService.qml` - TTS, magnifier, filters, voice
- `modules/ii/accessibility/Accessibility.qml` - Panel UI

**Features**:
| Feature | Backend | Config |
|---------|---------|--------|
| Screen Reader | speech-dispatcher (spd-say) | Voice, rate, pitch, volume |
| Magnifier | Hyprland built-in | Scale 1-5x, follow mouse/focus |
| High Contrast | GTK/Qt theme | Auto/Dark/Light |
| Color Blindness | Shader (protanopia/deuteranopia/tritanopia/achromatopsia) | Strength 0-1 |
| Voice Commands | vosk/whisper.cpp (local) | Model, language, threshold |
| Reduce Motion | Quickshell animations | Toggle |
| Large Text | GTK text-scaling-factor + Quickshell font scale | 1.0-2.0x |
| Sticky/Slow/Bounce Keys | XKB/Wayland | Delays |
| Screen Flash | Visual alert for audio | Toggle |

**Config**: Settings → Services → Accessibility
**Auto-show panel**: Khi bất kỳ feature nào bật

---

## 📝 Danh sách File Thay Đổi

### Sửa lỗi KDE6 (10 files)
| File | Loại |
|------|------|
| `shell.qml` | Env vars |
| `settings.qml` | Env vars |
| `welcome.qml` | Env vars |
| `modules/common/Config.qml` | 3 toggle + conflictKiller fix |
| `services/TrayService.qml` | Conditional SystemTray |
| `services/Notifications.qml` | Loader cho NotificationServer |
| `services/PolkitService.qml` | Loader cho PolkitAgent |
| `services/ConflictKiller.qml` | **XÓA kded6 kill** |
| `killDialog.qml` | XÓA kded6 khỏi dialog |
| `modules/settings/ServicesConfig.qml` | KDE6 Compatibility UI |

### Tính năng mới (17 files mới)
| Service (6) | Module (6) | Config/State (5) |
|-------------|------------|------------------|
| `services/ResourcesExt.qml` | `modules/ii/resourceDashboard/ResourceDashboard.qml` | `Config.qml` (6 sections mới) |
| `services/LiveActivities.qml` | `modules/ii/liveActivities/LiveActivities.qml` | `GlobalStates.qml` (6 bool mới) |
| `services/DotfilesSync.qml` | `modules/ii/dotfilesSync/DotfilesSync.qml` | `IllogicalImpulseFamily.qml` (6 PanelLoader) |
| `services/WindowManagerAssistant.qml` | `modules/ii/windowManager/WindowManager.qml` | `shell.qml` (6 GlobalShortcut) |
| `services/GameMode.qml` | `modules/ii/gameMode/GameMode.qml` | `ServicesConfig.qml` (6 sections) |
| `services/AccessibilityService.qml` | `modules/ii/accessibility/Accessibility.qml` | |

---

## ⚡ Cách Sử Dụng

### 1. Fix Crash KDE6 (Làm ngay)
```bash
# Mở Settings
Super + I

# Vào Services → KDE6 Compatibility
# Tắt lần lượt:
1. "Enable System Tray (StatusNotifier)" ← THỬ CÁI NÀY TRƯỚC
2. "Enable Notification Daemon" (nếu dùng KDE notifications)
3. "Enable Polkit Agent" (nếu dùng kde-polkit-agent)

# Restart Quickshell
qs -p ~/.config/quickshell/ii/shell.qml
```

### 2. Bật Tính Năng Mới
Tất cả tính năng mới có panel riêng, mở bằng shortcut (cần bind trong `hyprland.conf`):

```bash
# Thêm vào hyprland.conf
bind = SUPER, R, exec, qs -p ~/.config/quickshell/ii/shell.qml ipc call resourceDashboard toggle
bind = SUPER, G, exec, qs -p ~/.config/quickshell/ii/shell.qml ipc call gameMode toggle
bind = SUPER, D, exec, qs -p ~/.config/quickshell/ii/shell.qml ipc call dotfilesSync toggle
bind = SUPER, W, exec, qs -p ~/.config/quickshell/ii/shell.qml ipc call windowManager toggle
bind = SUPER, A, exec, qs -p ~/.config/quickshell/ii/shell.qml ipc call accessibility toggle
bind = SUPER, L, exec, qs -p ~/.config/quickshell/ii/shell.qml ipc call liveActivities toggle
```

### 3. Cấu Hình Qua Settings
`Super + I` → **Services** → Chọn section tương ứng:
- Resource Dashboard
- Live Activities
- Dotfiles Sync
- Window Manager
- Game Mode
- Accessibility

---

## ⚠️ Lưu Ý Quan Trọng

1. **KHÔNG BAO GIỜ** kill `kded6` trên KDE6/Plasma 6
2. Chỉ chạy **MỘT** notification daemon (Quickshell HOẶC KDE)
3. Chỉ chạy **MỘT** polkit agent (Quickshell HOẶC kde-polkit-agent)
4. System Tray Quickshell dùng `StatusNotifier` - conflict với KDE6
5. Sau khi tắt/bật dịch vụ, **PHẢI restart Quickshell**
6. Game Mode cần `cpupower`/`cpufrequtils` để đổi governor
7. Magnifier cần Hyprland có hỗ trợ magnifier protocol
8. Color blindness shader cần custom shader support trong Quickshell

---

## 🔍 Debug

```bash
# Xem log Quickshell
journalctl -u quickshell -f

# Chạy manual để xem output
qs -p ~/.config/quickshell/ii/shell.qml

# Check service status
qs -p ~/.config/quickshell/ii/shell.qml ipc call gameMode status
qs -p ~/.config/quickshell/ii/shell.qml ipc call dotfilesSync status
```

---

## 📅 Lịch Sử
- **Ngày**: $(date +"%d/%m/%Y")
- **Phiên bản**: illogical-impulse (ii) Quickshell config
- **Môi trường**: Hyprland + KDE6/Plasma 6 apps
- **Backup**: `ii-backup-20261216-110238-with-new-features.tar.gz`

---

> **Mẹo**: Nếu dùng nhiều app KDE6 (Dolphin, Kate, Konsole, Spectacle...), hãy tắt **System Tray** của Quickshell và dùng system tray của KDE6 (panel plasma hoặc latte-dock).