# myDotfiles-QS — Quickshell Dynamic Island Bar

A floating "dynamic island" style bar for Hyprland + Quickshell featuring:

- **Centered pill design** — opaque `#0e0f13`, 32px height, 8px screen gap, 10px radius
- **Workspaces as dots** — active dot elongated, no numbers
- **Collapsible** — shows only clock when collapsed; hover expands to full taskbar
- **Centered clock** — stays at screen center when expanded; date shown while expanded
- **System modules**:
  - Volume: scroll ±5%, click to mute
  - Bluetooth: click toggles adapter
  - Network: WiFi popup with toggle, network list, connect/disconnect, password prompt
  - Battery: percentage + status
  - System tray
  - Notification bell with unread badge
  - Active window title
- **Fullscreen auto-hide** — bar hides when any window is fullscreen
- **Font** — MesloLGL Nerd Font

## Requirements

| Component | Version |
|-----------|---------|
| Hyprland | ≥ 0.57 (Lua config) |
| Quickshell | ≥ 0.3.2 |
| NetworkManager | — |
| UPower | — |
| PipeWire / WirePlumber | — |
| BlueZ / bluez-utils | — |
| MesloLGL Nerd Font | — |

## Installation

```bash
# Clone
git clone https://github.com/XxDots/myDotfiles-QS.git
cd myDotfiles-QS

# Run installer (creates symlinks)
./install.sh
```

Or manually symlink:

```bash
ln -sf "$PWD/.config/quickshell/oreo" ~/.config/quickshell/
```

## Hyprland Autostart

Add to your Hyprland config (`~/.config/hypr/autostart.lua` or equivalent):

```lua
local hl = require("hyprland")
hl.on("hyprland.start", function()
    hl.dsp.exec_cmd("qs -n -c oreo")
end)
```

## Usage

- **Hover the pill** → expands to show all modules
- **Click workspace dot** → switch workspace
- **Scroll on volume** → ±5% volume
- **Click volume** → mute/unmute
- **Click Bluetooth** → toggle adapter
- **Click network icon** → open WiFi popup (centered below bar)
- **WiFi popup**: toggle WiFi, scan, connect/disconnect, enter password for new networks
- **Super + A** → toggle the app launcher sidebar (left)
- **Super + V** → toggle the clipboard history panel (bottom center)
- **Super + N** → toggle the notification history panel (bottom right)
- **Click the bell** → toggle the notification panel; click a notification to mark it read and open its app

## Configuration

Edit files in `.config/quickshell/oreo/modules/`:
- `Theme.qml` — colors, sizes, animation timings
- `Bar.qml` — layout, pill geometry
- `WifiPopup.qml` — WiFi UI, connection logic
- `Network.qml` — network icon behavior

## License

MIT