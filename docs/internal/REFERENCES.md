# Referências técnicas

Consultadas em 14/09/2026. O código público atual foi usado para conferir as APIs, não para afirmar que todas as versões Cinnamon sejam equivalentes.

- Cinnamon PopupMenu: https://github.com/linuxmint/cinnamon/blob/master/js/ui/popupMenu.js
- Cinnamon AppletPopupMenu: https://github.com/linuxmint/cinnamon/blob/master/js/ui/applet.js
- Cinnamon settings e migração: https://github.com/linuxmint/cinnamon/blob/master/js/ui/settings.js
- Gio leitura assíncrona: https://docs.gtk.org/gio/method.File.load_contents_async.html
- Linux hwmon ABI: https://docs.kernel.org/hwmon/sysfs-interface.html
- Linux /proc: https://docs.kernel.org/filesystems/proc.html
- Contabilidade de CPU no kernel: https://github.com/torvalds/linux/blob/master/kernel/sched/cputime.c
- AMD k10temp, diferença Tdie/Tctl: https://docs.kernel.org/hwmon/k10temp.html
- Driver SPD5118: https://docs.kernel.org/hwmon/spd5118.html

## Icon feature references (consulted 2026-09-14)

- Vitals: https://raw.githubusercontent.com/corecoding/Vitals/master/extension.js -- `_createHotItem`, `_sensorIconPath`, original/gnome packaged icon sets. UX/reference only; no code/assets incorporated.
- Cinnamon Applet API: https://raw.githubusercontent.com/linuxmint/cinnamon/master/js/ui/applet.js -- base Applet, getPanelIconSize, symbolic FileIcon support and size callbacks.
- Cinnamon popup layout: https://raw.githubusercontent.com/linuxmint/cinnamon/master/js/ui/popupMenu.js -- PopupBaseMenuItem.addActor, span and position, and persistent submenu ownership.
- Cinnamon texture cache: https://raw.githubusercontent.com/linuxmint/cinnamon/master/src/st/st-texture-cache.c -- get_icon_theme and icon-theme-changed; the theme used for rendering is the source of name lookup.

These are moving upstream references, not a claim that every Cinnamon release was tested. Theme assets are user-provided at runtime and are not included in this release.

## Dynamic panel/settings references (consulted 2026-09-14)

- Cinnamon settings example: https://github.com/linuxmint/cinnamon/blob/master/files/usr/share/cinnamon/applets/settings-example%40cinnamon.org/settings-schema.json — official `type: "list"` schema with typed columns.
- Cinnamon `TreeListWidgets.py`: https://raw.githubusercontent.com/linuxmint/cinnamon/master/files/usr/share/cinnamon/cinnamon-settings/bin/TreeListWidgets.py — list rows are serialized by column ID and the native widget provides add/remove/edit/up/down operations.
- Cinnamon xlet settings: https://github.com/linuxmint/cinnamon/blob/master/docs/reference/cinnamon-tutorials/xlet-settings.xml — settings are per applet instance through `instanceId`.
- Vitals: https://github.com/corecoding/Vitals — referenced for the user-facing concept of selecting/pinning which metrics live in the panel; no Vitals code/assets are copied.

## Hardware abstraction references (consulted 2026-09-15)

- Linux hwmon sysfs ABI: https://docs.kernel.org/hwmon/sysfs-interface.html — standard channel naming, units, labels/alarms and physical-device/class views.
- Linux CPUFreq: https://docs.kernel.org/admin-guide/pm/cpufreq.html — semantics of `cpuinfo_cur_freq`, `cpuinfo_avg_freq` and `scaling_cur_freq`.
- Linux Xe GT frequency: https://docs.kernel.org/gpu/xe/xe_gt_freq.html — actual (`act_freq`) versus requested (`cur_freq`) GT frequency.
- AMDGPU driver interface: https://docs.kernel.org/gpu/amdgpu.html — busy percentages and memory accounting such as VRAM/GTT when supported.
- Linux block statistics: https://docs.kernel.org/admin-guide/iostats.html — `/sys/block/*/stat`/disk statistics field semantics and 512-byte sector accounting.
- Linux power supply class: https://docs.kernel.org/power/power_supply_class.html — `energy_*`, `charge_*`, `power_*`, voltage/current and time estimates.
