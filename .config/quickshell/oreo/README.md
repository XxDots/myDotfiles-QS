# Quickshell `oreo` — Dynamic Island Bar

Konfigurasi Quickshell untuk desktop Hyprland.

## Deskripsi

- **Desktop**: Hyprland 0.57.2 (Lua config) + Quickshell 0.3.2
- **Nama config**: `oreo`
- **Jalankan manual**:
  - `qs -c oreo`
  - `qs -n -c oreo` — `-n` = no-duplicate (tidak menjalankan instance kedua)
- **Autostart**: `/home/oreo/myHyprland/autostart.lua` baris 19–21
  ```lua
  hl.on("hyprland.start", function()
      hl.exec_cmd("qs -n -c oreo")
  end)
  ```
- **Repo dotfiles**: `~/Documents/myDotfiles-QS`

## Tombol pintas

| Keybind | Aksi |
|---------|------|
| `Super + A` | **AppLauncherLeft** — sidebar kiri, 34 aplikasi dari file `.desktop` |
| `Super + V` | **ClipboardBottom** — panel bawah tengah, riwayat `cliphist` |
| `Super + N` | **NotificationPanel** — panel notifikasi kanan bawah |

Keybind didaftarkan di `/home/oreo/myHyprland/keybinds.lua` dan memanggil
`~/.local/bin/toggle-applauncher` / `~/.local/bin/toggle-clipboard` /
`~/.local/bin/toggle-notifications`.
Ketiga wrapper memulihkan `WAYLAND_DISPLAY`/`XDG_RUNTIME_DIR` sebelum memanggil
`qs ipc`, karena environment `exec_cmd` Hyprland tidak selalu membawanya.

## Daftar modul

| Modul | Lokasi | Keterangan |
|-------|--------|------------|
| Workspaces | Bar kiri | Dot indikator workspace aktif (dot aktif memanjang) |
| ActiveWindow | Bar tengah kiri | Judul window aktif (elips) |
| Clock | Bar tengah atas | Jam + tanggal |
| Tray | Bar kanan | Ikon system tray |
| Volume | Bar kanan | Popup slider + mute |
| Network (WiFi) | Bar kanan | Popup SSID + dialog password + fallback enterprise |
| Bluetooth | Bar kanan | Popup perangkat + Connect/Disconnect/Pair |
| Battery | Bar kanan | Popup persentase + state + waktu tersisa |
| NotificationBell | Bar kanan | Ikon lonceng + badge jumlah belum dibaca |
| AppLauncherLeft | `Super + A` | Sidebar kiri full-height |
| ClipboardBottom | `Super + V` | Panel bawah tengah, riwayat `cliphist` |
| NotificationPanel | `Super + N` | Panel kanan bawah, daftar notifikasi + Clear all |
| NotificationService | singleton | Pemilik `org.freedesktop.Notifications` (tanpa daemon eksternal) |

Bar adalah satu pill terpusat yang **hover-expand**: saat tidak di-hover hanya jam
yang tampil; saat di-hover seluruh modul muncul.

## Warna theme (`modules/Theme.qml`)

| Token | Nilai |
|-------|-------|
| `bg` | `#0e0f13` |
| `surface` | `#15171d` |
| `border` | `#20222b` |
| `text` | `#d7dae0` |
| `muted` | `#8a8f98` |
| `accent` | `#7aa2f7` |
| `warning` | `#f7768e` |

## Font

- **MesloLGL Nerd Font** — dipakai lewat `Theme.fontFamily` (termasuk ikon Nerd Font).

## Catatan masalah terkait

- **Qt mismatch**: Quickshell dibangun dengan Qt 6.12.0, sistem memakai Qt 6.12.1.
  Peringatan ini *pre-existing* dan tidak terkait kode config.
- **Panel overlays**: `AppLauncherLeft` dan `ClipboardBottom` memakai
  `PanelWindow` + `WlrLayershell` layer `Overlay`, sehingga tidak tertutup
  jendela normal.
- **IPC**: `show()` / `hide()` via IPC bekerja penuh:
  ```bash
  qs -c oreo ipc call appLauncher toggle
  qs -c oreo ipc call clipboardBottom toggle
  ```
  Toggle dari keybind menggunakan dispatcher `exec_cmd` Hyprland.
- **Ikon aplikasi**: `AppLauncherLeft` menangani tiga bentuk ikon — path file
  absolut dari scanner, nama theme icon (`Quickshell.iconPath`), dan glyph
  fallback bila ikon tidak ditemukan.
- **Clipboard**: item dihapus lewat stdin (`printf '%s' <id> | cliphist delete`),
  dan paste memakai `cliphist decode <id> | wl-copy` agar isi asli (termasuk
  konten biner) tetap utuh.
- **Notifikasi**: `NotificationService` (singleton) memegang
  `org.freedesktop.Notifications`, jadi tidak perlu mako/dunst. Notifikasi
  disimpan sebagai riwayat; klik menandai dibaca lalu menjalankan action
  `default` / membuka `desktopEntry`. `Clear all` dan tombol X per item
  memakai `dismiss()`.
- **Ikon notifikasi**: nama icon di-resolve asinkron lewat
  `~/.local/bin/resolve-theme-icon` (mencari di `~/.local/share/icons`,
  `/usr/share/icons`, `/usr/share/pixmaps`); bila tidak ditemukan dipakai
  glyph lonceng. `imageSupported` sengaja `false` karena image-path berupa
  nama icon theme dapat membuat server menolak notifikasi.
- **Ukuran panel notifikasi**: tinggi tetap (424px) agar layer surface tidak
  resize; resize surface yang sudah mapped menyisakan baris hantu di layar.

## File utama

- `shell.qml` — shell root + `Variants` per screen
- `Bar.qml` — dynamic island + semua modul bar
- `modules/WifiPopup.qml` — popup WiFi lengkap
- `modules/AppLauncherLeft.qml` — sidebar launcher kiri
- `modules/ClipboardBottom.qml` — panel clipboard bawah tengah
- `modules/NotificationPanel.qml` — panel notifikasi kanan bawah
- `modules/NotificationService.qml` — D-Bus notification server + riwayat
- `modules/NotificationBell.qml` — ikon lonceng + badge di bar
- `modules/Theme.qml` — warna dan ukuran tema
- `modules/Pill.qml` — pill bar (radius `Theme.pillRadius`, hover `surface`/`bg`)

## Screenshot

Lihat direktori [`screenshots/`](../../../screenshots/) di repo dotfiles:

- `bar.png` — bar dengan seluruh modul (expanded)
- `wifi-popup.png` — popup WiFi + daftar SSID
- `wifi-password.png` — dialog password WiFi
- `app-launcher.png` — sidebar AppLauncherLeft
- `clipboard.png` — panel ClipboardBottom
- `notifications.png` — panel notifikasi kanan bawah

> SSID pada screenshot WiFi disamarkan (pixelated) untuk privasi.
