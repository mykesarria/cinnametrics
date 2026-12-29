> Historical notes from the pre-0.5.0 baseline. For the current UI/settings design see the root README.

# Arquitetura e invariantes

```text
Gio async reader -> providers -> SensorManager -> SamplingLoop -> snapshot
                                                   |-> MetricRegistry -> ordered PanelLayout -> PanelView
                                                   `-> MetricsMenu (labels + icons + pin actions)
```

`src/parsers` não importa Cinnamon. `src/providers` depende somente de `SystemReader`, que é injetado. O núcleo e os dados usam interfaces TypeScript; os objetos GObject/Cinnamon possuem tipagem parcial no limite de integração, ainda com `any` nas APIs dinâmicas. Não se afirma tipagem completa das bibliotecas nativas.

## Invariantes do popup

1. `receive()` nunca cria/remove atores ou abre/fecha menus. Só guarda o snapshot e atualiza textos quando aberto.
2. `toggle()` é uma ação explícita do usuário. Antes de abrir, `reconcile()` incorpora IDs novos e ajusta visibilidade dos antigos. Não há `removeAll()` no código do applet.
3. Erros temporários não removem uma linha aberta. Atualizações não modificam foco, scroll nem estado dos submenus.
4. O gerenciador nativo continua responsável por Escape, clique fora, foco e fechamento normal. O applet não intercepta eventos globais para forçar que o popup permaneça aberto.
5. Teardown: marcar removido, parar scheduler, cancelar I/O, desconectar handler, fechar submenus de dentro para fora, fechar raiz, destruir, finalizar settings. `destroy()` do wrapper é idempotente.

## Coleta

Um `SamplingLoop` tem no máximo uma amostra em andamento. O próximo callback é agendado somente após a conclusão. O intervalo configurado é alvo, não garantia de prazo quando drivers estão lentos. O relógio é monotônico. O loop não atualiza a UI depois de removido.

O `FileReader` usa operações assíncronas Gio, prazo por operação, cancelamento, deduplicação e uma fila global limitada por workers. Requisições excedentes aguardam em fila em vez de serem descartadas. Após timeout, a vaga é liberada imediatamente, a operação Gio é cancelada e a chave recebe backoff temporário; callbacks nativos tardios são idempotentes e não reocupam a fila. Enumeradores são fechados. A ausência/negação de leitura resulta em N/D, sem spam no log; exceções inesperadas são limitadas a uma mensagem por minuto.

A redescoberta hwmon tem cadência de 60 s e usa links de dispositivo para IDs. Leituras falhas não persistem como se fossem valores atuais. Alterações na topologia do menu são adiadas para a próxima abertura.

## O que não inferir

Uma temperatura aparentemente razoável não prova calibração correta do sensor. Um log sem JS ERROR não prova precisão. CPUs lógicas não equivalem a núcleos físicos. Totais de interface não equivalem a tráfego de internet exclusivo: VPNs, bridges e offloads mudam o significado dos contadores. A interface deve tornar a fonte selecionada visível, não mascarar essas diferenças.

## Dynamic metrics and panel layout (v0.4.0)

Providers still expose raw state through `MetricsSnapshot`. `MetricRegistry` is the presentation-independent layer that turns this state into stable user-selectable metrics. A metric definition contains an ID, group, short label, semantic icon, value kind and a resolver. Dynamic definitions are generated for logical CPUs, network interfaces and hwmon sensors; derived definitions cover CPU average temperature and composite memory values.

`panel-layout` is an ordered array of `PanelMetricConfig`. Its row order is the panel order. Each row can be enabled, renamed, rendered with/without a label, override the global icon source, choose a number/unit format and set precision. Missing metric IDs are deliberately preserved and rendered N/D so transient hotplug does not silently destroy user configuration. Duplicates are allowed.

`PanelView` only changes topology when the normalized layout signature changes. Regular samples update text/icon state on existing actors. Reordering or adding/removing a metric is an explicit settings/user action and may rebuild panel cells, but it never touches the popup or starts a hardware sample.

The native Cinnamon `list` settings widget persists rows as dictionaries and exposes edit/remove/move-up/move-down controls. The separate metric picker exists because its options can be updated from hardware discovery at runtime, while list rows retain stable IDs. Popup stars are a shortcut that append/remove metric IDs in the same layout setting.

A v0.3 compatibility migration runs once using `panel-layout-version`; the previous fixed CPU/RAM/temperature/network switches remain hidden `generic` settings so existing choices can be converted without keeping fixed panel code forever.

## Icon rendering

`IconCatalog.ts` is pure TypeScript: semantic kinds, safe name validation, candidate ordering and fallback rules. `IconService.ts` owns a single native texture-cache listener and caches resolved choices/GIcons. It never starts polling. `PanelView.ts` owns a variable number of persistent metric cells plus a placeholder.

A metric sample changes text and visibility, not actor identity. A presentation setting or theme signal changes the properties of the same `St.Icon` objects. Missing icons never erase identifying text. Menu icon widgets are added during construction or closed-menu reconciliation, never during sampling. Their column position is registered with `PopupBaseMenuItem.addActor`, not only inserted in the scene graph.

On removal, the applet disables callbacks, stops sampling and disposes readers, disconnects IconService, closes/destroys the menu hierarchy, destroys the panel view, then finalizes settings. No icon or layout selection is allowed to enqueue a hardware read.

The applet extends `Applet.Applet`, not `TextApplet`, because the panel has multiple independent image/value pairs. Its native context menu, tooltip, input handling and AppletPopupMenu owner actor are preserved. `getPanelIconSize(St.IconType.SYMBOLIC)` supplies the automatic logical size, with 16 as the pre-attachment fallback. Manual values are not multiplied by UI scale.

## Storage provider (v0.6.0)

`StorageProvider` deliberately depends on Linux interfaces rather than model/vendor tables. Root filesystem capacity comes from Gio filesystem attributes, root mount identity from `/proc/self/mountinfo`, and I/O counters from `/proc/diskstats`. Rates are deltas over monotonic elapsed time; counter rollback/reset invalidates one sample instead of generating a negative/spike value.

The stable public metrics are rooted at `storage.root.*`. Capacity can remain available even when the mount topology cannot be correlated to a diskstats major/minor; in that case I/O metrics resolve to N/D. Device names are not used as persistent panel metric IDs.

## Preferences layout (v0.6.0)

The custom panel organizer is no longer embedded as a large tree inside a Cinnamon `SettingsSection`. The custom `SettingsWidget` is a compact launcher row, matching native settings rows. It opens a dedicated GTK dialog that owns exactly one `ScrolledWindow` for the metric list. This isolates complex list geometry from the outer Cinnamon settings page and avoids nested-frame/nested-scroll behavior on wide windows.

### Root I/O correlation (v0.6.1)

`mountinfo` major:minor is not assumed to be a `/proc/diskstats` key. Root I/O resolution tries, in order: direct major:minor, the mounted `/dev/...` source name, a resolved `/dev` symlink target, and a constrained parent-block fallback for common partition naming schemes. Short partition diskstats layouts remain usable for throughput/IOPS; missing `io_time` only affects utilization and may fall back to the whole-disk parent.

## Hardware coverage providers (v0.7.0)

The 0.7.0 expansion remains capability-driven. `SensorManager` samples CPU, memory, network, storage, hwmon, GPU, battery and powercap providers independently; a provider failure is isolated and produces an unavailable subtree rather than aborting the snapshot.

### CPU/system information

CPU utilization still comes from `/proc/stat`. Frequency is parsed from `/proc/cpuinfo`; load averages from `/proc/loadavg`; uptime from `/proc/uptime`. These are presentation-independent values and are registered as normal dynamic metrics.

### GPU

`GpuProvider` enumerates `/sys/class/drm/cardN/device`. Vendor IDs only choose safe capability probes; there is no model table. AMD/generic DRM probes sysfs utilization, VRAM and DPM clocks when present. Intel probes exposed GT clock paths. GPU hwmon contributes primary temperature, power and fan readings when available.

For proprietary NVIDIA, `nvidia-smi` is an optional enhancement: it is executed directly by `Gio.Subprocess` with an argv array and no shell. The command is attempted only after an NVIDIA DRM device is detected. Its PCI bus ID is used to correlate data back to the DRM card. Missing executable/unsupported fields leave metrics unavailable.

### Battery

`BatteryProvider` enumerates `/sys/class/power_supply`, accepting only entries whose type is `Battery`. Energy-native attributes are preferred; charge attributes fall back through voltage when required. Power can fall back to `current * voltage`. Health and time remaining are derived only when their operands exist and pass sanity checks.

### CPU/package power

`PowercapProvider` discovers Linux powercap/RAPL domains and computes watts from `energy_uj` deltas over monotonic time. `max_energy_range_uj` is used for wraparound. Package-like domains are used for the convenient `cpu.power.package` metric while every discovered domain also remains independently selectable.

### Extended hwmon

The generic provider recognizes temperature, fan, voltage, current, power, energy, frequency and humidity channels, plus standard averaged voltage/current/power channels when instantaneous input is absent. Parser normalization follows the hwmon ABI units. The provider never assumes that a channel belongs to CPU/GPU purely because the numeric value looks plausible; real driver labels and device identity remain part of the metric.

### Storage and network extensions

Persistent mount points are derived from `/proc/self/mountinfo` and queried asynchronously through Gio for capacity. `/proc/diskstats` device rows publish throughput, IOPS, utilization and read/write latency from counter deltas. Network interfaces additionally read link speed from sysfs and wireless signal from `/proc/net/wireless` when available.

The public UI is still a view of `MetricRegistry`; none of these additions introduces fixed panel switches. New provider metrics inherit the same ordering, icon, formatting and popup activation mechanisms.

## Intel GPU fallback (v0.7.1)

`GpuProvider` treats DRM card discovery separately from telemetry discovery. A detected `cardN` remains a GPU device even if no numeric metric is exported; the popup can still identify its driver and PCI address.

Intel clock probing is capability-based across Xe, new i915 GT sysfs and legacy i915 sysfs. When an idle-residency counter is present, activity is derived from the delta versus monotonic elapsed time. The result is **GT active time**, not shader/ALU occupancy.

The popup is also width-bounded; metric labels are the shrinkable/ellipsized part of a row, while values and membership status retain priority.

## Hardware abstraction and source quality (v0.8.0)

`HardwareDiscovery.ts` is the common compatibility layer for numeric telemetry. Providers supply ordered candidates with scale, sanity bounds and quality metadata; the resolver returns the first semantically acceptable value plus its provenance.

```text
kernel/driver ABI
      |
      +--> direct source -----------+
      +--> derived counter ---------+--> normalized metric --> MetricRegistry
      +--> compatible fallback -----+
```

Quality is currently `direct`, `derived` or `fallback`. It is kept in provider output where it materially affects interpretation (for example GPU activity/clock and logical CPU frequency). This prevents a derived Intel RC6 active-time value from being treated internally as identical to AMD's direct `gpu_busy_percent`.

Discovery is capability-oriented:

- CPU frequency ranks CPUFreq hardware-backed files before requested-state/proc fallbacks;
- hwmon merges the class device and physical-device attribute views;
- Intel GPU enumerates GT/tile topology instead of hardcoding `gt0`;
- storage resolves major:minor through sysfs topology before name regexes;
- battery keeps energy and charge unit families separate;
- powercap discovers domains by the presence of `energy_uj`, not vendor naming.

The compatibility contract and known precision limits live in `docs/COMPATIBILITY.md`.


## Hardening de concorrência, identidade e hotplug (v0.8.2)

A 0.8.2 separa explicitamente **capacidade de I/O** de **quantidade de métricas**. `FileReader` possui uma fila FIFO e um número limitado de workers; o timeout pertence ao trabalho depois que ele realmente começa, não ao tempo gasto esperando em fila. Isso impede que uma máquina com muitos sensores gere falsos `N/D` apenas por exceder um limite instantâneo.

`SamplingLoop` continua non-overlapping. Se uma amostra ultrapassar o intervalo configurado, não tenta recuperar o atraso com uma coleta quase imediata: a próxima começa somente depois de um intervalo completo, protegendo Cinnamon e drivers lentos contra um ciclo de pressão contínua.

Identidades persistentes preferem atributos que sobrevivem a renumeração. GPU usa PCI completo `dddd:bb:dd.f`. Discos preferem aliases estáveis/device-mapper/sysfs topology e o `MetricRegistry` mantém um mapa de migração para IDs antigos. Nome de kernel continua sendo somente fallback.

Discovery semi-estático (CPUFreq source, GPU topology, battery metadata/capabilities, block topology) é cacheado por TTL e invalidado por `requestRescan()`/mudança de topologia. Sampling de valores dinâmicos permanece na cadência normal. O menu remove atores dinâmicos que deixaram de existir quando faz reconcile fechado, evitando retenção indefinida após VPN/USB/hotplug prolongado.

O `MetricRegistry` calcula uma assinatura estrutural de topology/capabilities e não recria definições/closures quando somente os valores mudaram. Catálogo e popup usam as mesmas capabilities para evitar divergência entre “métrica oferecida” e “métrica que o driver pode produzir”.

## Hover summary derived from the panel (v0.8.3)

The tooltip is no longer a second hardcoded telemetry surface. It is built from the same `panel-layout`, `MetricRegistry` definitions and `formatMetricSample()` path used by the panel. This keeps labels, units, precision, capability gating and future metrics synchronized automatically. Unavailable readings are skipped in the compact summary, explicit error states remain visible, duplicate labels are disambiguated, and the row count is bounded for low-resolution displays. The native Cinnamon tooltip lifecycle/restoration logic remains separate from summary generation.

## Native Gettext localization (v0.8.5)

User-visible language is no longer an applet preference. English source strings are the canonical gettext `msgid`s and the desktop/session locale selects the translation through the applet UUID domain. The GJS runtime binds the same domain used by the GTK/Python panel editor, settings-schema and metadata catalogs.

`src/ui/I18n.ts` is now a thin gettext/placeholder adapter rather than a PT/EN dictionary. It provides `tr()`, `format()` and `plural()` so rendering code never branches on a language. Hardware/kernel identifiers remain unmodified data.

`files/cinnametrics@mykesarria/po/` contains the standard POT/PO sources. `scripts/i18n.py` checks catalog coverage and placeholders and compiles MO files for local development. Published builds use the stable `cinnametrics@mykesarria` domain under `~/.local/share/locale`, installed by Cinnamon Spices. The runtime does not copy or write translation catalogs. The Spices archive excludes compiled MO files.


## Pre-soak lifecycle and hotplug hardening (v0.8.7)

`MetricRegistry` treats `network.selected` as structural state because selected-link capabilities can change without the interface list changing. Automatic selection follows route metric first, matching the kernel preference more closely for VPN/tunnel setups.

Block storage separates a kernel **name** from a device **incarnation**. Linux `diskseq` plus the current sysfs target form the incarnation token; alias and mount caches are invalidated on a change, and `/proc/diskstats` baselines are keyed by major:minor plus incarnation. A new device that inherits `sdb` therefore starts with no rate baseline instead of inheriting counters.

External helpers participate in the same cancellable lifecycle as file reads. `FileReader` accepts a per-request cancellation hook; `Gio.Subprocess.force_exit()` is registered for `nvidia-smi`, so timeout, applet removal and Cinnamon shutdown release both the worker and the OS process.

Semi-derived telemetry exposes its semantics instead of presenting every normalized number as equally direct: WEXT quality is an estimate and Intel RC6 reports non-idle GT activity. Powercap long gaps establish a fresh baseline after suspend/resume.

## Default temperature and display precision (v0.8.8)

The stock panel uses `temperature.cpu.average`. The resolver averages recognized per-core/CCD CPU sensors when present and otherwise falls back to the only/primary recognized CPU temperature. Non-CPU hwmon classes remain excluded by `cpuTemperatureScore()`. The generic selected-sensor metric remains available for users who explicitly choose another source.

Default panel precision is metric-semantic rather than suffix-based: temperature and percentage-style metrics start at zero decimals; clocks/frequencies and byte quantities retain two decimals; latency/power/electrical values keep their useful engineering precision. Precision is presentation-only and remains editable per row from 0–3 decimals.

## Historical development gettext cache isolation (v0.8.9, removed for publication)

Cinnamon and its external `xlet-settings.py` cache translations by gettext domain/UUID for the lifetime of their processes. Replacing an `@local` applet in-place can therefore mix new code with an old catalog even when the new `.po/.mo` is complete. Development runtime translations use a versioned domain (`cinnametrics@local.runtime-<version>`) bound to the bundled locale tree. Cinnamon Settings keeps the stable UUID domain because its own translation loader explicitly looks up the xlet UUID under `~/.local/share/locale`. The local build asynchronously refreshes that stable catalog, while the custom GTK editor reads the bundled catalog directly. Published Spices revert naturally to the stable UUID/user-locale path.

## Precision inheritance (v0.8.10)

Panel metric `precision = -1` means “inherit global”. The effective precision is resolved at presentation time, not collection time. The global Clean/Standard/High profile applies only to glanceable temperature/percentage metrics; technical kinds keep type-specific defaults. Explicit 0–3 per-metric precision always wins. This keeps sampling/cache logic independent of presentation and lets a settings change repaint panel/tooltip without I/O.


## Orientation-aware panel view (v0.8.11)

The applet advertises `Applet.AllowedLayout.BOTH`. Cinnamon itself reorients the outer applet actor, popup arrow and panel tooltip when `orientation-changed` is emitted. `PanelView` owns only the metric presentation: TOP/BOTTOM keeps a horizontal `St.BoxLayout`; LEFT/RIGHT switches the same actors to vertical boxes. No provider, registry, menu or sampling object is recreated. Vertical strings are presentation-only abbreviations; accessible names and hover summaries retain the complete formatted metric.


## Adaptive visual alerts (v0.8.12)

`AlertEvaluator` is a stateful, actor-free layer between `MetricRegistry` and presentation. It consumes normalized metric samples, keeps only the previous real sample/severity/cooldown state, and emits `MetricAlertState { severity, spike }`. Presentation code never invents thresholds.

Default severity is intentionally limited to metrics where direction has useful meaning: CPU/RAM/storage occupancy and low battery, plus temperatures. Temperature limits prefer hwmon `max`/`crit`; hardware alarm bits always win. GPU utilization, network/disk throughput, clocks and IOPS remain uncolored by default because a high value commonly represents desired work rather than a fault.

Sudden-change detection uses the bad-direction delta only, requires consecutive samples within a bounded time gap, applies a per-metric cooldown, and is suppressed when sustained state is already critical. Hysteresis is applied on severity downgrades. The panel implements a single short color pulse with a disposable Mainloop timeout; the popup receives only sustained severity. System-wide disabled animations suppress pulses. Alert preference changes recompute against the cached snapshot and do not perform provider I/O.


## Coordinated alert presentation (v0.8.13)

Alert state remains computed exclusively by `AlertEvaluator`; v0.8.13 changes presentation only. In the panel, sustained severity classes are applied to the symbolic metric icon and the value label. The transient spike class is applied only to the value label, so a sudden change does not flash the whole cell. Labels and backgrounds remain theme-colored. The popup follows the same sustained icon+value coloring when enabled, but never instantiates spike animation. This keeps severity discoverable in both horizontal and vertical panels while bounding visual motion.

## Spike visual precedence (v0.8.14)

`AlertEvaluator` may legitimately return both a sustained severity and `spike=true` for the same real sample. `PanelView` treats those states as temporally layered rather than competing CSS colors. The icon receives sustained severity immediately. The value label removes all sustained severity classes while the one-shot spike class is active, then restores the current sustained severity when the pulse timer expires. This makes spike red deterministic across Cinnamon/St theme resolution and preserves the value-only motion boundary. A first abrupt transition into critical may emit one pulse; once already critical, further critical-state spikes are suppressed.

## Demand-driven sampling (0.9.0)

`SensorManager.sample(network, demand)` receives what is on screen (`SampleDemand`: the enabled panel metrics, or everything while the popup is open). hwmon sensors, battery, GPU and CPU frequencies that nobody sees reuse their last reading for up to `BACKGROUND_REFRESH_SECONDS` (25 s, kept below the 30 s limit over which rates are still computed). They stay in the snapshot, so rows, the catalog and alerts keep working. `SamplingLoop.sampleSoon()` brings the next sample forward when the popup opens or a source changes; it never overlaps or adds samples, and never starts one less than 1 s after the previous start: over 0.15 s total CPU usage was measured with a deviation of 13 points, over 1 s with 1 point. Reused hwmon and GPU readings are marked `reused`, so `AlertEvaluator` compares the next real one with the time it was really read and hidden sensors cannot fake a sudden rise. Counters (CPU, memory, network, disk I/O, powercap) are cheap and are always read.

The battery is read from its separate sysfs files on purpose: on a Dell Latitude 3440 its `uevent` file costs about 25 ms because the firmware is asked for every property, the separate files about 0.2 ms each.

## Running totals and their moment (0.9.0)

Network, disk, powercap and Intel idle-residency values are running totals: a rate is their difference divided by the time between two readings. `readCounter()` returns each total with the moment it was read. A GIO read opens the file in one main-loop turn and reads it in another, so when Cinnamon freezes in between (theme change, a busy extension) the kernel may have answered before or after the freeze. Neither the asking time nor the receiving time is then right, and one reading comes out too low and the next too high. Above 0.1 s of waiting the total is read again, at most three times.

## Internal settings values (0.9.0)

`panel-layout-version`, `saved-choices` and `metric-catalog` are `generic` settings that the user never edits, but "Reset to defaults" and "Import" replace them too. `onSettingsChanged` restores the layout version (or migrates an older imported layout) and compares the stored catalog again. `saved-choices` holds the non-default values that Cinnamon discards on a schema upgrade: dynamic combobox options and, up to 6.6, spin buttons at their limits.
