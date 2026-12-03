# WiFi Glass: Feature Explainer

Website copy for each part of the app. Each section has a headline, a one-line summary and a longer explanation you can use as-is or trim.

All screenshots use **made-up demo data**: an example network called "Home-5G", example IP addresses from ranges reserved for documentation, and invented devices like "Alex's iPhone". None of it is a real network or real person.

| # | Screenshot | Section |
|---|---|---|
| 1 | `screenshots/01-full-dashboard.png` | The whole app |
| 2 | `screenshots/02-live-activity.png` | Live activity |
| 3 | `screenshots/03-speed-test.png` | Speed test |
| 4 | `screenshots/04-traffic-lights-good.png`, `-fair.png`, `-poor.png` | Traffic lights |
| 5 | `screenshots/05-network-card.png` | Your network |
| 6 | `screenshots/06-network-details.png` | Network details |
| 7 | `screenshots/07-vpn-detection.png` | VPN detection |
| 8 | `screenshots/08-devices.png` | Devices on your network |
| 9 | `screenshots/09-black-theme.png` | Black theme |
| 10 | `screenshots/10-settings-colourful.png`, `10-settings-black.png` | Settings |
| 11 | `screenshots/11-menu-bar-icon.png` | Menu bar icon |
| 12 | `screenshots/12-app-icon.png` | App icon |

---

## 1. Your Wi-Fi, at a glance
**Screenshot:** `screenshots/01-full-dashboard.png`

**Summary:** One beautiful panel that tells you everything about your Wi-Fi.

WiFi Glass lives in your Mac's menu bar. Click the Wi-Fi icon and a panel opens with everything in one place: live activity, internet speed, signal health, network details and every device connected to your network. It's built with Apple's new Liquid Glass design, so the cards float over a slowly moving, colourful background.

Want it bigger? Open it as a window, resize it however you like, and open more than one so you can keep a copy on a second screen. Once a window is wide enough, the layout switches to two columns.

---

## 2. Live activity
**Screenshot:** `screenshots/02-live-activity.png`

**Summary:** See your Mac's internet traffic moving, second by second.

The graph at the top shows how much this Mac is downloading (blue) and uploading (pink) over the last 60 seconds, with the current speed in the corner. Underneath, a second line tracks your ping to the internet, and the app shows how many pings were lost. Spikes and drops are easy to spot, whether it's a big download, a video call or a connection that keeps cutting out.

---

## 3. Speed test
**Screenshot:** `screenshots/03-speed-test.png`

**Summary:** A proper speed test, built in. One click, about 15 seconds.

Press **Run test** to measure your download and upload speed. WiFi Glass uses Apple's own built-in network test, so there are no ads and no third-party websites. It also shows:

- **Responsiveness (RPM)**: how well your connection copes when it's busy. Higher is better, and it matters most for video calls and gaming.
- **Idle latency**: how quickly the internet responds when nothing else is happening.
- **When it was last tested.**

You can set it to test automatically every 30 minutes, every hour or every 3 hours, or leave it manual.

---

## 4. Traffic lights
**Screenshots:** `screenshots/04-traffic-lights-good.png`, `screenshots/04-traffic-lights-fair.png`, `screenshots/04-traffic-lights-poor.png`

**Summary:** Green, amber or red. Know instantly if something's wrong.

Four traffic lights each grade one part of your connection:

| Light | What it checks | 🟢 Green | 🟡 Amber | 🔴 Red |
|---|---|---|---|---|
| **Signal** | How strong your Wi-Fi is where you're sitting | -60 dBm or better | -60 to -72 dBm | Weaker than -72 dBm |
| **Latency** | How quickly the internet responds (ping) | Under 40 ms | 40–100 ms, or some lost pings | Over 100 ms, or lots of lost pings |
| **Speed** | Your last speed test | 100 Mbps+ down and 10 Mbps+ up | 25 Mbps+ down | Under 25 Mbps down |
| **Usage** | How much of your connection this Mac is using right now | Under half | Half to 85% | Nearly maxed out |

The worst of the four becomes your overall status, which also sets the colour of the menu bar icon. The three screenshots show the same panel on a good, an OK and a struggling connection.

---

## 5. Your network
**Screenshot:** `screenshots/05-network-card.png`

**Summary:** Which network you're on, and how strong it is.

This card shows the name of the Wi-Fi network you're connected to, with a glowing ring showing signal strength in dBm (closer to zero is stronger). Underneath:

- **Band**: 2.4 GHz (longer range, slower), 5 GHz (faster) or 6 GHz (fastest, shortest range).
- **Channel**: the radio channel your router is using.
- **Wi-Fi generation**: Wi-Fi 4, 5, 6, 6E or 7.
- **Security**: WPA2, WPA3, etc.
- **An overall status badge**: "Network good", "fair" or "poor".

*Privacy note:* macOS only shows the Wi-Fi name to apps you've given Location access. WiFi Glass uses it for nothing else, and you can switch it off in Settings.

---

## 6. Network details
**Screenshot:** `screenshots/06-network-details.png`

**Summary:** All the numbers you'd normally have to dig for, in one tidy grid.

| Tile | What it means |
|---|---|
| **Local IP** | Your Mac's address on your home network. |
| **Public IP** | The address the internet sees you as. |
| **Router** | Your router's address. Type it into a browser to reach your router's settings. |
| **Provider** | Who your internet comes from (your broadband company, or your VPN when one is on). |
| **VPN** | Whether a VPN is on. |
| **Location (by IP)** | Roughly where the internet thinks you are, based on your public IP. |
| **Channel** | Wi-Fi channel and channel width (wider = faster). |
| **Link rate** | The speed your Mac and router are talking at over Wi-Fi. |
| **Noise · SNR** | Background radio noise, and how far your signal stands out above it. A higher SNR means a cleaner connection. |
| **Router ping** | How quickly your router responds. If this is high, the problem is inside your home, not your broadband. |

Click any IP address to copy it.

---

## 7. VPN detection
**Screenshot:** `screenshots/07-vpn-detection.png`

**Summary:** Instantly see whether your VPN is on, and where it's sending you.

When a VPN is connected, a **VPN badge** appears on the network card. The details switch to show your VPN address, the VPN provider and the **VPN exit location**: the city and country websites think you're in. If the VPN drops, the badge disappears straight away and the menu bar icon flashes blue while the connection changes.

Good to know: when a VPN is on, your speed test and provider show the VPN connection, not your bare broadband.

---

## 8. Devices on your network
**Screenshot:** `screenshots/08-devices.png`

**Summary:** Who's on your Wi-Fi? Every device, named and sorted.

WiFi Glass scans your network and lists every connected device: phones, laptops, TVs, speakers, printers, game consoles, smart plugs and more. It works out what each device is from:

- **Bonjour**: devices that announce their own name, like "Living Room" (Apple TV) or "Sam's iPad".
- **Your router**: names your router has on record.
- **The device's maker**: worked out from its hardware address (e.g. Sonos, Brother, Samsung).

Each device gets a colourful icon for its type. Badges mark your **router**, **this Mac** and any **NEW** device that hasn't been seen before, which makes it easy to notice someone new joining your Wi-Fi. Tap the pencil to give any device your own name. The app remembers it.

*Why do some show as "Private device"?* Modern iPhones and Android phones hide their real hardware address on Wi-Fi for privacy, so nobody can identify them automatically. Just tap the pencil and name them yourself.

---

## 9. Black theme
**Screenshot:** `screenshots/09-black-theme.png`

**Summary:** Prefer it dark? Go full black.

Switch from the colourful animated background to a deep black theme in Settings. Everything else works the same; it's just calmer on the eyes, perfect for night or a second screen.

---

## 10. Settings
**Screenshots:** `screenshots/10-settings-colourful.png`, `screenshots/10-settings-black.png`

**Summary:** Make it yours.

Right-click the menu bar icon and choose **Settings…**, or click the gear at the bottom of the panel.

- **Theme**: Colourful or Black.
- **Open at login**: start WiFi Glass automatically when you turn on your Mac.
- **Show Wi-Fi name (uses Location)**: turn it off if you'd rather not give Location access; everything else still works.
- **Automatic speed test**: off, or every 30 minutes, hour or 3 hours.
- **About WiFi Glass**: version information.

---

## 11. Menu bar icon
**Screenshot:** `screenshots/11-menu-bar-icon.png`

**Summary:** Your network's health, always visible, without opening anything.

The Wi-Fi icon in your menu bar is a traffic light of its own:

- 🟢 **Green**: everything's good.
- 🟡 **Amber**: something's slowing you down.
- 🔴 **Red**: there's a problem.

The number of lit bars shows your signal strength. While your Wi-Fi is changing (switching networks, reconnecting, or a VPN turning on or off), the bars **sweep in blue** so you know something's happening.

- **Left-click** opens the dashboard.
- **Right-click** opens a quick menu: Open Dashboard, Open in New Window, Run Speed Test, Scan Devices, Settings, Open at Login, About, and Quit.

*(No screenshot of the right-click menu is included. It's the standard macOS menu style.)*

---

## 12. App icon
**Screenshot:** `screenshots/12-app-icon.png`

Use this as the app's logo on the website, for example next to the download button.

---

## Download & install (for the website)

**[Download WiFi Glass for Mac](https://github.com/isa-noor/WIFI-GLASS/releases/latest/download/WiFi-Glass.dmg)** (free, macOS 26 Tahoe or later)

1. Open the downloaded **WiFi-Glass.dmg** and drag **WiFi Glass** into **Applications**.
2. The first time you open it, macOS will say it can't verify the developer. Go to **System Settings → Privacy & Security** and click **Open Anyway**. You only need to do this once.
3. Allow **Location** (so it can show your Wi-Fi name) and **Local Network** (so it can find devices).

**Privacy:** everything runs on your Mac. Nothing about your network or devices is sent anywhere. The app only contacts a public-IP lookup service, Apple's speed-test servers when you run a test, and a public list of device makers.
