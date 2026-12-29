## Popup layout regressions (2026-10-19)

The JS integration suite covers scrolling over expanded battery readings,
root scrollbar dragging, menu lifetime and persistent actors.
`tests/test_popup_style.js` is an optional CJS/St check of real stylesheet
geometry, without opening a desktop window. Run from the repository root
with the system Cinnamon and Muffin typelib/library directories available
and `GSETTINGS_BACKEND=memory`. It checks main and nested row margins,
horizontal padding, compact heights and the root scrollbar. A live session
is still needed to confirm rendering and interaction with the active theme.

# Validation of 0.8.14

Automated gates are `npm run check` and `npm run test:live`. The 0.8.14 cycle keeps all pre-soak/i18n/precision/vertical-panel/adaptive-alert gates and fixes deterministic visual priority when a sudden-rise pulse and a sustained severity are present in the same sample.

## Acceptance targets

1. Existing CPU/RAM/network/storage/hwmon/GPU/battery behavior and v0.8.1 tooltip lifecycle remain unchanged while the tooltip content now mirrors active panel metrics.
2. Startup samples immediately, performs only the one-shot ~300 ms delta warm-up, then returns to the configured interval.
3. `SamplingLoop` has at most one sample in flight and does not catch up with a 100 ms loop after an overrun.
4. `FileReader` queues work beyond the concurrency limit instead of discarding it; a timed-out active request releases its worker and late Gio callbacks remain harmless.
5. A temporarily failing path receives bounded backoff so one bad driver cannot continuously consume global reader capacity.
6. PCI identities preserve the full domain (`dddd:bb:dd.f`) and old short GPU metric IDs migrate when a deterministic target exists.
7. Persistent storage metric IDs prefer stable `/dev/disk/by-id`/device-mapper/sysfs topology identities rather than transient kernel names; old kernel-name IDs migrate when possible.
8. Parent disk counters may fill partition utilization only; throughput/IOPS stay tied to the child and utilization provenance is marked derived.
9. GPU, battery, network and CPU-package-power metric definitions are capability-gated instead of exposing unsupported panel choices.
10. Ethernet does not expose Wi-Fi signal/quality; selected link-speed/signal metrics require a single compatible selected interface.
11. hwmon humidity is formatted as percent and `power*_input` is preferred over `power*_average` when both exist.
12. Fan PWM/duty is labeled as PWM, not as physical fan-speed percentage.
13. Powercap package power sums valid package domains and counter resets cannot create an artificial wraparound spike.
14. CPUFreq/GPU/battery/block topology discovery is cached while hotplug/rescan invalidates or prunes stale state.
15. Repeated VPN/USB/mount/GPU/battery/hwmon churn does not leave an unbounded number of hidden popup actors.
16. `MetricRegistry` avoids rebuilding dynamic definitions when topology/capability structure is unchanged.
17. Installer updates are staged and swapped atomically; package timestamps are deterministic with `SOURCE_DATE_EPOCH`.
18. Provider failures remain isolated by `SensorManager`; no missing subsystem stops other telemetry.
19. `tools/diagnose.sh` remains read-only, syntax-clean and avoids hostname, IP/MAC, serial/WWN and process command lines.
20. No new JS ERROR, Cjs-CRITICAL or GLib-GIO-CRITICAL attributable to `cinnametrics@mykesarria` during soak/hotplug tests.

## 0.8.7 pre-soak regressions

- changing the selected interface Ethernet ↔ Wi-Fi with the same interface set rebuilds selected-network metric capabilities;
- lower default-route metric wins automatic interface selection, including a preferred tunnel/VPN; physical interface remains fallback when no route is usable;
- WEXT quality is marked as estimated rather than presented as a universal exact percentage;
- replacing a USB disk while the kernel reuses `sdb` and major:minor refreshes `/dev/disk/by-id`, changes the incarnation and starts I/O rates from a fresh baseline;
- a stalled external command is force-exited on timeout and on reader/appet disposal; an absent optional command is not repeatedly spawned;
- `power*_cap_alarm` is surfaced by generic hwmon;
- charge-only battery nominal capacity uses design voltage and keeps `energy.full`/`energy.design` capabilities;
- powercap establishes a new baseline after a long suspend-like gap and on explicit rescan;
- Intel RC6-derived activity is labeled non-idle activity rather than direct GPU utilization;
- local Gettext startup performs no catalog file copy from the Cinnamon main process.

## 0.8.6 i18n regressions

- the `@local` runtime refreshes the active bundled catalog into the user locale directory before binding, preventing stale split catalogs;
- `pt_BR` translates GJS/TypeScript strings while English remains the untranslated source fallback;
- plural forms are emitted as real gettext plural entries and tested for singular/plural counts;
- GTK/Python panel editor uses the same gettext domain/catalog and follows GLib language names;
- settings-schema source strings are English and the legacy applet language selector no longer exists;
- POT freshness, PO completeness, placeholders and compiled MO structure are validated by `npm run i18n:check`;
- popup section/expandable labels are asserted in pt_BR; source audit rejects visible strings that bypass gettext;
- packaging compiles/validates translations before creating release ZIPs.

## Hardware compatibility fixtures retained

- CPUFreq direct-vs-fallback priority and cached source selection;
- hwmon class-vs-physical precedence, humidity and averaged channels;
- Intel i915/Xe multi-GT telemetry and AMD APU/GTT paths;
- NVIDIA parser/correlation fixtures;
- battery energy/charge-only and absent-pack behavior;
- Btrfs root, SATA/NVMe partitions, device-mapper/LVM and parent-utilization fallback;
- generic powercap and multi-package aggregation;
- dynamic popup topology and persistent panel layout migration.

## 0.8.3 tooltip regressions

- the hover summary mirrors the seven-metric real panel case (CPU, temperature, download, upload, root storage, RAM used and average CPU frequency);
- per-metric precision/formatting is reused instead of maintaining a second formatter;
- the old RAM formula line is absent;
- unavailable readings are omitted while explicit fault/disabled/invalid states remain displayable;
- summaries are capped for low-resolution screens and report overflow count;
- duplicate short/custom labels are disambiguated;
- a visible tooltip continues to survive allocation changes while values update.

## 0.8.2 audit regressions

- burst of more than 24 concurrent Gio reads is queued with no false `N/D`;
- twelve stalled workers time out and release capacity for queued healthy work;
- slow samples wait a full interval before the next collection;
- distinct PCI domains remain distinct and legacy short IDs can migrate;
- stable block identity survives a simulated `sda`/`sdb` rename;
- persisted old storage metric IDs migrate to stable IDs;
- repeated hotplug topology churn prunes stale dynamic actors;
- unsupported iGPU/battery/Ethernet/package-power metrics are omitted from the catalog;
- humidity, multi-package power and reset/sanity handling have explicit regressions.

Automated doubles cannot prove correctness on every kernel/driver. After these gates pass, the next phase is deliberate testing on real Intel/AMD/NVIDIA desktops, notebooks, storage stacks and hotplug scenarios.

## Public UUID and Gettext

- runtime binds `cinnametrics@mykesarria` to Cinnamon's user locale directory;
- startup does not copy catalogs or write settings outside the Settings API;
- the GTK editor uses the installed catalog, with a bundled fallback for developer builds;
- Spices archives contain PO/POT files and exclude compiled MO files;
- migrating from `@local` uses Cinnamon's native settings export/import;
- source-level i18n audit and PO completeness checks remain mandatory.

## 0.8.10 precision regressions

- Clean/Standard/High map inherited temperature and percentage metrics to 0/1/2 decimals;
- inherited clocks/frequencies keep technical precision and do not follow the glanceable profile;
- explicit per-metric 0–3 decimal choices override any global profile;
- fresh rows/default layout use the inheritance sentinel, while v3 layouts migrate only former default precision values;
- changing the global precision setting updates existing panel cells/tooltip without initiating hardware reads;
- native organizer exposes “Inherit global” and explicit decimal choices, with the setting available under Appearance.

## 0.8.11 vertical-panel regressions

- applet advertises `AllowedLayout.BOTH`;
- LEFT/RIGHT initialize `PanelView` vertically and TOP/BOTTOM remain horizontal;
- moving a live applet between horizontal and vertical panels reuses metric actors instead of rebuilding/sampling;
- vertical values compact rates, storage sizes, clocks and temperature units without changing the underlying precision;
- full values remain in accessible names/tooltips;
- explicit vertical labels are stacked and bounded rather than widening the panel.

## 0.8.12 adaptive-alert regressions

- CPU 12→40% in one normal sampling interval produces one brief spike indication while remaining below the sustained attention threshold;
- gradual CPU increases do not pulse, while 70/85/90% transition through attention/warning/critical states;
- hysteresis prevents boundary flicker and long suspend-like gaps never create a spike;
- temperature policy derives levels from hwmon `max`/`crit` when available and still supports custom thresholds;
- RAM/storage are high-is-bad while battery capacity is low-is-bad;
- high GPU utilization is explicitly not a default health alert;
- hardware alarm bits override disabled level coloring and remain critical;
- panel spike is a single timer, does not loop/restart on same-snapshot renders, and is cleaned on destroy;
- popup receives sustained colors only and can disable them independently;
- changing alert preferences reuses the latest snapshot without new hardware reads or fabricated spike history;
- Cinnamon reduced-motion/disabled-animation state suppresses pulse effects while sustained level colors continue working.



## 0.8.14 spike-priority regressions

- abrupt RAM-style rise into attention preserves both semantic states (`attention + spike`);
- spike red is exclusive on the value during the pulse and cannot be masked by sustained severity;
- the icon keeps sustained severity without receiving the spike class;
- after the timeout, the value loses the spike class and restores sustained severity;
- an abrupt first entry into critical can pulse once, while subsequent changes already inside critical do not repeatedly pulse.

## 0.8.13 coordinated-alert-color regressions

- sustained panel severity is mirrored to both the metric icon and value;
- spike class is never applied to the icon or whole metric cell;
- labels/backgrounds remain uncolored by metric severity;
- same-snapshot presentation re-render keeps the existing pulse timer while refreshing icon severity;
- popup metric icon + value share sustained severity and never receive spike animation;
- disabling popup alert colors clears both actors without rebuilding rows or sampling hardware.
