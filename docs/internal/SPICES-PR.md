<!-- Title: cinnametrics@mykesarria: add CinnaMetrics system monitor -->

CinnaMetrics is a configurable system monitor for the panel, inspired by GNOME Vitals.

## Features

- CPU, memory, network, storage, GPU, battery and hwmon readings.
- Choose the panel readings and their order, labels, icons, units and precision.
- Popup with all readings, alert colors and a brief flash on sudden rises.
- Horizontal and vertical panels. English and Brazilian Portuguese.

## Notes for reviewers

- `applet.js` is the unminified output of the TypeScript in `src/`. No build step is needed to install.
- All file reads are asynchronous (GIO), with limited concurrency, timeouts and cancellation.
- The only external program is `nvidia-smi`: optional, started without a shell, and only when an awake NVIDIA GPU is present.
- No network access, and no interaction with the lock screen.
- The panel organizer is a custom settings widget (GTK) that saves through Cinnamon's own settings handler.
- `docs/ARCHITECTURE.md` describes the structure.

## Tested on

| System | Hardware |
| --- | --- |
| Cinnamon 6.6.9, X11 | Dell Latitude 3440: Intel graphics, battery, two monitors |
| Linux Mint 22.3, Cinnamon 6.6.9, X11 | AMD A10-9700, Radeon R7 (amdgpu), GeForce 210 (nouveau), hard disk |
| Linux Mint 27, Cinnamon 6.8.7, X11 and Wayland | Positivo A2100: Intel graphics |
| Linux Mint 27, Cinnamon 6.8.7, X11 | AMD A10-9700, Radeon R7 (amdgpu) |

- Readings compared with the kernel counters under CPU, disk and network load.
- Suspend/resume on the first three systems (the laptop while plugged in).
- USB Wi-Fi adapter removed and reconnected on one of them.
- Settings reset, export, import and upgrade; removing and adding the applet again.
- Version 0.9.1 only changes the popup arrows and alignment. It was checked on the first and last systems; the other tests used 0.9.0.
- Six-hour run with a pre-release build: stable memory and actor count.
- 359 TypeScript and 56 Python tests pass. `validate-spice` and the pattern checker report nothing.

## Not tested

- The proprietary NVIDIA driver.
- The fan and power readings of a dedicated AMD card.

The screenshots show the real interface with example data.
