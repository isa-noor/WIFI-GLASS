<p align="center">
  <img src="Explainer/screenshots/12-app-icon.png" width="128" alt="WiFi Glass icon">
</p>

# WiFi Glass

A colourful, Liquid Glass menu bar app for macOS that shows how your Wi-Fi is doing at a glance.

<p align="center">
  <img src="Explainer/screenshots/01-full-dashboard.png" width="300" alt="Dashboard, Colourful theme">
  &nbsp;&nbsp;
  <img src="Explainer/screenshots/09-black-theme.png" width="300" alt="Dashboard, Black theme">
</p>

- **Traffic-light menu bar icon**: green, amber or red with your network's health. Bars show signal strength and sweep blue while Wi-Fi is switching.
- **Live activity**: this Mac's download/upload graph and internet ping, updated every second.
- **Speed test**: uses Apple's built-in `networkQuality`, on demand or on a schedule.
- **Network details**: Wi-Fi name, band, channel, Wi-Fi generation, link rate, noise/SNR, local and public IP, router, provider.
- **VPN detection**: shows when a VPN is on, its address and where it exits.
- **Device scanner**: lists everything on your network, named using Bonjour, your router and each device's maker. Rename any device; new devices get a NEW badge.
- **Windows and themes**: open resizable copies on other screens; Colourful or Black theme; open at login.

Requires **macOS 26 (Tahoe) or later**.

## ⬇️ [Download WiFi Glass for Mac](https://github.com/isa-noor/WIFI-GLASS/releases/latest/download/WiFi-Glass.dmg)

## Screenshots

*All screenshots use made-up demo data.*

### Menu bar icon
Green, amber or red at a glance. The bars sweep blue while Wi-Fi is changing.

<img src="Explainer/screenshots/11-menu-bar-icon.png" width="520" alt="Menu bar icon states">

### Live activity and speed test
<img src="Explainer/screenshots/02-live-activity.png" width="420" alt="Live activity graph"> <img src="Explainer/screenshots/03-speed-test.png" width="420" alt="Speed test">

### Traffic lights
Signal, latency, speed and usage, each graded green, amber or red.

<img src="Explainer/screenshots/04-traffic-lights-good.png" width="420" alt="Traffic lights, all good"><br>
<img src="Explainer/screenshots/04-traffic-lights-fair.png" width="420" alt="Traffic lights, fair"><br>
<img src="Explainer/screenshots/04-traffic-lights-poor.png" width="420" alt="Traffic lights, poor">

### Network and details
<img src="Explainer/screenshots/05-network-card.png" width="420" alt="Network card"><br>
<img src="Explainer/screenshots/06-network-details.png" width="420" alt="Network details grid">

### VPN detection
<img src="Explainer/screenshots/07-vpn-detection.png" width="420" alt="VPN detection">

### Devices on your network
<img src="Explainer/screenshots/08-devices.png" width="420" alt="Device list">

### Settings
<img src="Explainer/screenshots/10-settings-colourful.png" width="380" alt="Settings, Colourful"> <img src="Explainer/screenshots/10-settings-black.png" width="380" alt="Settings, Black">

For a full write-up of every feature, see [Explainer/EXPLAINER.md](Explainer/EXPLAINER.md).

## Install

1. Click the download link above. (On the Releases page, pick **WiFi-Glass.dmg**, not "Source code".)
2. Open it and drag **WiFi Glass** into **Applications**.
3. The first time you open it, macOS will say it can't verify the developer (the app isn't signed with a paid Apple account). Go to **System Settings → Privacy & Security** and click **Open Anyway**.
4. Allow **Location** (only used so macOS reveals the Wi-Fi name) and **Local Network** (needed to see other devices).

Left-click the menu bar icon for the dashboard; right-click it for settings and more.

## Build from source

Needs Apple's Command Line Tools (or Xcode):

```bash
./build.sh
```

This creates `build/WiFi Glass.app` and `build/WiFi-Glass.dmg`.

## Privacy

Everything runs on your Mac. The app contacts only `ipinfo.io` (public IP and provider), Apple's speed-test servers when you run a test, and `wireshark.org` once to download the device-maker list. Device names you set are stored locally.
