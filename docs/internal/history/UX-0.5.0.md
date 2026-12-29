# Interaction contract

A single ordered panel-layout is the source of truth. A stable UID identifies a configured presentation row, whereas metric identifies the data source. Sampling updates only values. No popup topology changes while open.

Popup: off->on appends the existing customized row(s) or a new default. On->off preserves rows disabled. Imported duplicates toggle as one membership set. Editor checkbox preserves list position. Editor move reorders by UID. Remove deletes after confirmation. Hide all is reversible by reactivation. Reset confirms replacement.

Icon policy: per-item applet/system/none wins; inherit uses global applet/system/none. Label policy is independent (inherit/show/hide). A missing required theme icon uses bundled fallback only when allowed, else text fallback unless the user explicitly hides the label. Kind-specific formats reject invalid semantic combinations.

Native settings.bind properties already persist writes; calling both property assignment and settings.setValue saved twice. Native setValue itself does not invoke the bound change callback. Our mutations write once, then explicitly refresh the view. External settings notifications refresh without writing back. The Python editor uses the host JSONSettingsHandler and re-reads latest settings before applying an operation to the intended UID.

Sources checked on 2026-09-14:
- https://raw.githubusercontent.com/linuxmint/cinnamon/master/js/ui/popupMenu.js (activate, keepMenu, addActor layout)
- https://raw.githubusercontent.com/linuxmint/cinnamon/master/js/ui/settings.js (bind, setValue and external updates)
- https://raw.githubusercontent.com/linuxmint/cinnamon/master/files/usr/share/cinnamon/cinnamon-settings/xlet-settings.py (layout tabs and SettingsWidget adapter loading)
- https://raw.githubusercontent.com/linuxmint/cinnamon/master/files/usr/share/cinnamon/cinnamon-settings/bin/JsonSettingsWidgets.py (get_value/set_value/listen/check_settings, native 2000ms file notification debounce)

No upstream implementation or icon artwork was copied. These URLs document the integration API; the applet's own code and test results are the evidence for implemented behavior.
