# CinnaMetrics

A configurable system monitor for the Cinnamon panel, inspired by Vitals for GNOME.
Keep the readings you need in the panel and open the popup for more detail.

![CinnaMetrics: sudden-rise pulse, panel organizer, alert colors and graphics card readings](screenshot.png)

*The images on this page show the real interface with example data. The readings you get depend on your hardware and driver.*

## Features

- CPU usage, logical CPU readings, frequency, load and uptime.
- RAM and swap, filesystem capacity and block-device I/O.
- Network traffic, interface selection and supported Wi-Fi readings.
- Graphics cards: usage, clocks, memory, temperature, power and fan, as exposed by the driver.
- Battery, CPU package power and Linux hwmon sensors when exposed by the hardware and driver.
- Click a reading in the popup to show or hide it in the panel.
- Reorder readings and customize labels, icons, units and precision.
- Sustained alert colors and a brief red pulse for sudden increases.
- Horizontal and vertical panel layouts; English and Brazilian Portuguese translations.

![Graphics card readings rising under load while the CPU reading pulses red](screenshots/pulse.gif)

<!-- github-only -->
## Installation

CinnaMetrics is [in review for Cinnamon Spices](https://github.com/linuxmint/cinnamon-spices-applets/pull/9597).
Until it is there, install it from the [latest release](https://github.com/mykesarria/cinnametrics/releases/latest):

1. Download `cinnametrics-applet-v0.9.1.zip` and open a terminal in the folder where it was saved.
2. Extract it for your user and install the translations. Do not use `sudo`.

   ```sh
   mkdir -p ~/.local/share/cinnamon/applets
   unzip -o cinnametrics-applet-v0.9.1.zip -d ~/.local/share/cinnamon/applets
   sh ~/.local/share/cinnamon/applets/cinnametrics@mykesarria/tools/install-translations.sh
   ```

3. Open **System Settings → Applets**, select **CinnaMetrics** and add it to the panel.

To update, repeat steps 1 and 2 with the new file, then log out and back in.

### Switching to the Cinnamon Spices version

Cinnamon does not offer updates for a copy installed by hand. Once CinnaMetrics is
available in **System Settings → Applets → Download**, delete the manual copy and
install it from there:

```sh
rm -r ~/.local/share/cinnamon/applets/cinnametrics@mykesarria
```

This keeps your settings. Uninstalling it in the Applets window would erase them.
<!-- /github-only -->

## Using the applet

Right-click CinnaMetrics and choose **Configure**. The **Panel** page opens the
organizer, where you can change order and per-reading display options. **Popup**,
**Appearance**, **Alerts** and **Advanced** contain the other preferences.

![Panel organizer](screenshots/organizer-en.png)

The default sampling interval is 5 seconds. CPU usage and traffic rates need two
samples; a short startup sample establishes their baseline. Missing or unsupported
readings are unavailable rather than reported as zero.

CPU temperature uses recognized CPU sensors. Automatic network selection follows
a default-route heuristic; select a particular interface when necessary. Summing
all interfaces can count the same traffic more than once, especially with bridges,
containers and VPNs.

Intel GPU **Activity (non-idle)** is derived from residency counters and is not a
shader/engine utilization measurement. Requested and actual clocks are shown
separately. Wi-Fi quality is an estimate. Sensor availability and accuracy depend
on the kernel, driver and firmware.

Yellow, orange and red mark increasing alert levels, in the panel and in the popup.
A sudden rise makes the reading flash red briefly in the panel. Thresholds, colors
and the flash can be changed or turned off in **Alerts**.

## Requirements

Cinnamon on Linux. Optional NVIDIA readings use `nvidia-smi` when supplied by the
installed distribution driver. The applet does not require Node.js or npm to run.
The settings organizer uses Cinnamon's Python/GTK settings interface.

## Development

Node.js 18+, TypeScript 5.8.3 and Python 3 are build dependencies.

```sh
npm install
npm run check
npm run test:live
```

`applet.js` is the unminified output of the TypeScript sources in `src/`.
See [architecture](docs/ARCHITECTURE.md), [hardware compatibility](docs/COMPATIBILITY.md)
and [translation instructions](docs/TRANSLATING.md).

## License and author

GPL-3.0-or-later. Source code and bundled artwork are included under this license.
Author: [mykesarria](https://github.com/mykesarria).
Vitals was an inspiration; no Vitals code or artwork is included.
