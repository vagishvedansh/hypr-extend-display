# 📱 Hypr-Extend-Display

<div align="center">

![Hyprland](https://img.shields.io/badge/Hyprland-00D4AA?style=for-the-badge&logo=wayland&logoColor=white)
![Shell Script](https://img.shields.io/badge/Shell_Script-4EAA25?style=for-the-badge&logo=gnu-bash&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-yellow.svg?style=for-the-badge)

**Use your phone or tablet as an extended display in Hyprland via USB tethering** 🖥️📲

[Features](#-features) •
[Installation](#-installation) •
[Usage](#-usage) •
[Configuration](#-configuration) •
[Troubleshooting](#-troubleshooting)

</div>

---

## ✨ Features

- 🔌 **USB Tethering Support** - Uses your phone's USB tethering for a stable, low-latency connection
- 🖥️ **Virtual Display Creation** - Automatically creates and manages headless displays in Hyprland
- 📺 **VNC Streaming** - Streams the virtual display to your device using WayVNC
- 🎨 **Flexible Resolutions** - Support for any resolution including phone and tablet displays
- 📍 **Display Positioning** - Position the extended display left, right, above, or below your main monitor
- 🔧 **Auto-Detection** - Automatically detects USB tethering network interface
- 🎯 **Easy to Use** - Simple command-line interface with helpful prompts

## 📋 Prerequisites

### On Your Computer (Linux with Hyprland)

- **Hyprland** (Wayland compositor)
- **wayvnc** - Wayland VNC server
- **wlr-randr** - Wayland monitor management
- **iproute2** - Network utilities

### On Your Phone/Tablet

- Any **VNC Viewer** app:
  - [bVNC](https://play.google.com/store/apps/details?id=com.iiordanov.freebVNC) (Android, Free)
  - [RealVNC Viewer](https://play.google.com/store/apps/details?id=com.realvnc.viewer.android) (Android/iOS)
  - [TigerVNC](https://f-droid.org/packages/com.tigervnc.vncviewer/) (Android, F-Droid)
  - [Screens](https://apps.apple.com/app/screens-5-vnc-remote-desktop/id1663047912) (iOS)

## 🚀 Installation

### Quick Install (Arch Linux)

```bash
# Install dependencies
sudo pacman -S wayvnc wlr-randr

# Clone the repository
git clone https://github.com/YOUR_USERNAME/hypr-extend-display.git
cd hypr-extend-display

# Make the script executable
chmod +x hypr-extend-display.sh

# Optional: Install system-wide
sudo cp hypr-extend-display.sh /usr/local/bin/hypr-extend-display
```

### Manual Installation

1. **Install dependencies:**

   ```bash
   # Arch Linux
   sudo pacman -S wayvnc wlr-randr iproute2

   # Fedora
   sudo dnf install wayvnc wlr-randr iproute

   # Ubuntu/Debian (with Hyprland from external sources)
   sudo apt install wayvnc wlr-randr iproute2
   ```

2. **Download and setup:**

   ```bash
   # Download the script
   curl -O https://raw.githubusercontent.com/YOUR_USERNAME/hypr-extend-display/main/hypr-extend-display.sh
   
   # Make executable
   chmod +x hypr-extend-display.sh
   ```

## 📖 Usage

### Basic Usage

1. **Enable USB Tethering** on your phone/tablet:
   - Android: Settings → Network → Hotspot & Tethering → USB Tethering
   - Connect your phone to your computer via USB cable

2. **Start the extended display:**

   ```bash
   ./hypr-extend-display.sh start
   ```

3. **Connect from your phone/tablet:**
   - Open your VNC viewer app
   - Connect to the IP address shown in the terminal (e.g., `192.168.42.129:5900`)

4. **Stop the extended display:**

   ```bash
   ./hypr-extend-display.sh stop
   ```

### Commands

| Command | Description |
|---------|-------------|
| `start` | Start the extended display (default) |
| `stop` | Stop and clean up the extended display |
| `status` | Show current status of displays and VNC |
| `list` | List available displays and network interfaces |

### Options

| Option | Description | Default |
|--------|-------------|---------|
| `-w, --width WIDTH` | Display width in pixels | 1920 |
| `-h, --height HEIGHT` | Display height in pixels | 1080 |
| `-r, --refresh RATE` | Refresh rate in Hz | 60 |
| `-s, --scale SCALE` | Display scale factor | 1 |
| `-i, --interface IFACE` | USB network interface | Auto-detect |
| `-p, --port PORT` | VNC server port | 5900 |
| `--password PASS` | Set VNC password | None |
| `--position POS` | Position (left/right/above/below) | Auto |

### Examples

```bash
# Start with default settings (1920x1080)
./hypr-extend-display.sh start

# Custom resolution for a phone in landscape
./hypr-extend-display.sh start -w 2340 -h 1080

# Tablet resolution, positioned to the right
./hypr-extend-display.sh start -w 1920 -h 1200 --position right

# With VNC password for security
./hypr-extend-display.sh start --password mysecret

# Check current status
./hypr-extend-display.sh status
```

## ⚙️ Configuration

### Common Resolutions

**Phones (Landscape):**
| Device Type | Resolution |
|-------------|------------|
| Standard FHD+ | 2340x1080 |
| Standard FHD | 1920x1080 |
| QHD+ | 3200x1440 |

**Tablets (Landscape):**
| Device Type | Resolution |
|-------------|------------|
| iPad Standard | 2048x1536 |
| iPad Pro 11" | 2388x1668 |
| Android Tablet | 1920x1200 |
| High-res Tablet | 2560x1600 |

### Hyprland Configuration (Optional)

Add to your `~/.config/hypr/hyprland.conf` for persistent settings:

```ini
# Pre-configure headless output (optional)
# monitor=HEADLESS-1,1920x1080@60,auto,1

# Keybind to toggle extended display
bind = $mainMod SHIFT, E, exec, /path/to/hypr-extend-display.sh start
bind = $mainMod SHIFT, D, exec, /path/to/hypr-extend-display.sh stop
```

## 🔧 Troubleshooting

### USB Interface Not Found

**Problem:** Script can't find USB tethering interface

**Solutions:**
1. Ensure USB tethering is enabled on your phone
2. Check if the interface exists:
   ```bash
   ip addr show
   ```
3. Manually specify the interface:
   ```bash
   ./hypr-extend-display.sh start -i usb0
   ```

### VNC Connection Failed

**Problem:** Can't connect from phone to VNC server

**Solutions:**
1. Check if wayvnc is running:
   ```bash
   ./hypr-extend-display.sh status
   ```
2. Verify firewall isn't blocking port 5900:
   ```bash
   sudo ufw allow 5900
   # or
   sudo firewall-cmd --add-port=5900/tcp
   ```
3. Make sure you're using the correct IP shown by the script

### Poor Performance / Lag

**Problem:** Display is laggy or choppy

**Solutions:**
1. Lower the resolution:
   ```bash
   ./hypr-extend-display.sh start -w 1280 -h 720
   ```
2. Reduce refresh rate:
   ```bash
   ./hypr-extend-display.sh start -r 30
   ```
3. Use a USB 3.0 port for better bandwidth

### Virtual Display Not Created

**Problem:** Hyprland doesn't create the headless output

**Solutions:**
1. Ensure Hyprland is running and you're in a Hyprland session
2. Check Hyprland logs:
   ```bash
   journalctl --user -u hyprland
   ```
3. Try creating manually:
   ```bash
   hyprctl output create headless
   hyprctl monitors
   ```

## 🤝 Contributing

Contributions are welcome! Here's how you can help:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

### Ideas for Contributions

- [ ] Support for other VNC servers (like `wlvncc`)
- [ ] GUI wrapper using zenity or yad
- [ ] Auto-reconnect functionality
- [ ] Support for Bluetooth tethering
- [ ] Integration with Hyprland plugins
- [ ] Touch input support

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- [Hyprland](https://hyprland.org/) - The amazing Wayland compositor
- [WayVNC](https://github.com/any1/wayvnc) - Wayland VNC server
- The Linux and Wayland community

---

<div align="center">

**⭐ Star this repo if you find it useful! ⭐**

Made with ❤️ for the Hyprland community

</div>
