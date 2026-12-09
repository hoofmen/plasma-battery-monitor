# Plasma Battery Monitor

A tiny battery widget for KDE Plasma 6: one row per device (icon, name,
percentage) for your laptop battery and connected Bluetooth or wireless
devices (mouse, keyboard, headset…). Styled to sit alongside the
built-in Plasma widgets.

| Dark theme | Light theme |
|:---:|:---:|
| <img src="docs/battery-monitor-dark.png" width="194" alt="Battery Monitor on a dark theme"> | <img src="docs/battery-monitor-bright.png" width="194" alt="Battery Monitor on a light theme"> |

## Features

- A row with icon, name and percentage for every device that reports a battery
- In a panel: a compact icon + percentage strip; click it for the rows
- Laptop battery shown first, peripherals sorted by name
- Devices show up and disappear on their own as they connect: nothing to configure
- Resizable on the desktop; names that don't fit are cut off with "…"
- At 10% or less shown in your theme's warning color, charging in its positive color
- Follows your Plasma color scheme

## Requirements

- KDE Plasma 6
- UPower, which ships with Plasma

The widget reads battery levels straight from UPower, so it shows any
device that `upower -d` lists with a percentage. Most Bluetooth headsets
report their battery through PipeWire and BlueZ.

### AirPods

AirPods don't report their battery to Linux on their own. Install
[airpods-battery](https://github.com/AlwxSin/airpods-battery) (AUR:
`airpods-battery-git`), a small service that reads it from the AirPods
and hands it to BlueZ and UPower. The widget then shows them like any other
headset, with the lower of the two earbuds' levels:

```bash
paru -S airpods-battery-git
systemctl --user enable --now airpods-battery
```

## Installation

### From a release

Download the latest `.plasmoid` file from the
[Releases page](https://github.com/hoofmen/plasma-battery-monitor/releases/latest)
and install it:

```bash
kpackagetool6 -t Plasma/Applet -i plasma-battery-monitor-<version>.plasmoid
```

Then right-click the desktop or a panel → **Add or Manage Widgets…** →
search for **Battery Monitor**.

To upgrade to a newer release, use `-u` instead of `-i` and restart Plasma
so the running widget picks up the change:

```bash
kpackagetool6 -t Plasma/Applet -u plasma-battery-monitor-<version>.plasmoid
systemctl --user restart plasma-plasmashell
```

### From source

```bash
git clone https://github.com/hoofmen/plasma-battery-monitor.git
cd plasma-battery-monitor
kpackagetool6 -t Plasma/Applet -i package
```

Then right-click the desktop or a panel → **Add or Manage Widgets…** →
search for **Battery Monitor**.

To update after pulling changes:

```bash
kpackagetool6 -t Plasma/Applet -u package
systemctl --user restart plasma-plasmashell
```

## Development

Run the widget in a window without installing it:

```bash
plasmoidviewer -a package
```

Lint and test:

```bash
qmllint package/contents/ui/*.qml
qmltestrunner -input tests
```

`plasmoidviewer` is part of the `plasma-sdk` package; `qmllint` and
`qmltestrunner` ship with Qt 6 (on Arch-based systems in
`/usr/lib/qt6/bin`).

### Building a release

A `.plasmoid` is a zip of the contents of `package/`, with
`metadata.json` at the root of the archive. Bump `Version` in
`package/metadata.json`, then build it:

```bash
bsdtar --format zip -cf plasma-battery-monitor-<version>.plasmoid -C package metadata.json contents
```

Install the built file with `kpackagetool6 -u` (see above) to check it
before publishing.

## License

GPL-2.0-or-later. See [LICENSE](LICENSE).
