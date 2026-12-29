#!/bin/sh
# Read-only, opt-in diagnostics for CinnaMetrics hardware capability discovery.
# No network requests, privilege elevation or writes.
# Does not collect hostname, IP/MAC addresses, serial numbers or process command lines.
set -u
export LC_ALL=C

read_value() {
    file=$1
    [ -r "$file" ] || return 0
    printf '%s = ' "$2"
    if command -v timeout >/dev/null 2>&1; then
        timeout 3 cat "$file" 2>/dev/null || printf '[unavailable or timed out]\n'
    else
        cat "$file" 2>/dev/null || printf '[unavailable]\n'
    fi
}

printf '%s\n' 'CinnaMetrics 0.9.1 - hardware capability diagnostic' '================================================='
printf 'Session type: %s\n' "${XDG_SESSION_TYPE:-unknown}"
printf 'Kernel: '; uname -r
if command -v cinnamon >/dev/null 2>&1; then cinnamon --version 2>/dev/null; fi

printf '\n--- CPU counters (two snapshots, about one second apart) ---\n'
grep '^cpu' /proc/stat 2>/dev/null || true
sleep 1
grep '^cpu' /proc/stat 2>/dev/null || true

printf '\n--- CPU frequency capabilities ---\n'
for cpu in /sys/devices/system/cpu/cpu[0-9]*; do
    [ -d "$cpu/cpufreq" ] || continue
    printf '\n[%s]\n' "${cpu##*/}"
    read_value "$cpu/cpufreq/scaling_driver" 'scaling_driver'
    read_value "$cpu/cpufreq/cpuinfo_cur_freq" 'cpuinfo_cur_freq'
    read_value "$cpu/cpufreq/cpuinfo_avg_freq" 'cpuinfo_avg_freq'
    read_value "$cpu/cpufreq/scaling_cur_freq" 'scaling_cur_freq'
    read_value "$cpu/cpufreq/cpuinfo_min_freq" 'cpuinfo_min_freq'
    read_value "$cpu/cpufreq/cpuinfo_max_freq" 'cpuinfo_max_freq'
done

printf '\n--- Memory ---\n'
grep -E '^(MemTotal|MemAvailable|MemFree|Buffers|Cached|SReclaimable|Shmem|SwapTotal|SwapFree):' /proc/meminfo 2>/dev/null || true

printf '\n--- Network counters (not IP/MAC addresses) ---\n'
cat /proc/net/dev 2>/dev/null || true
for net in /sys/class/net/*; do
    [ -d "$net" ] || continue
    printf '\nInterface %s: ' "${net##*/}"
    cat "$net/operstate" 2>/dev/null || true
    printf 'ifindex: '; cat "$net/ifindex" 2>/dev/null || true
    if [ -L "$net/device" ]; then printf 'Physical device link: yes\n'; else printf 'Physical device link: no\n'; fi
    read_value "$net/speed" 'speed_mbps'
done

printf '\n--- Block devices and root mount ---\n'
awk '$5 == "/" { print "root mountinfo: " $0 }' /proc/self/mountinfo 2>/dev/null || true
printf '%s\n' 'diskstats:'
cat /proc/diskstats 2>/dev/null || true
printf '\nblock topology (no serial/model identifiers):\n'
for block in /sys/class/block/*; do
    [ -e "$block" ] || continue
    name=${block##*/}
    printf '[%s]\n' "$name"
    target=$(readlink "$block" 2>/dev/null || true)
    [ -n "$target" ] && printf 'sysfs_target = %s\n' "$target"
    read_value "$block/partition" 'partition'
    read_value "$block/diskseq" 'diskseq'
    read_value "$block/dm/name" 'dm_name'
done

printf '\n--- DRM GPU telemetry capabilities ---\n'
for card in /sys/class/drm/card[0-9]*; do
    [ -e "$card" ] || continue
    [ -d "$card/device" ] || continue
    printf '\n[%s]\n' "${card##*/}"
    read_value "$card/device/vendor" 'vendor'
    driver=$(sed -n 's/^DRIVER=//p' "$card/device/uevent" 2>/dev/null | head -n 1)
    [ -n "$driver" ] && printf 'driver = %s\n' "$driver"
    pci=$(sed -n 's/^PCI_SLOT_NAME=//p' "$card/device/uevent" 2>/dev/null | head -n 1)
    [ -n "$pci" ] && printf 'pci_slot = %s\n' "$pci"

    # Generic/AMDGPU attributes.
    for attr in gpu_busy_percent mem_busy_percent mem_info_vram_used mem_info_vram_total mem_info_gtt_used mem_info_gtt_total pp_dpm_sclk pp_dpm_mclk; do
        read_value "$card/device/$attr" "$attr"
    done

    # i915 root and dynamically discovered GT telemetry.
    read_value "$card/gt_act_freq_mhz" 'gt_act_freq_mhz'
    read_value "$card/gt_cur_freq_mhz" 'gt_cur_freq_mhz'
    read_value "$card/power/rc6_residency_ms" 'power/rc6_residency_ms'
    for gt in "$card"/gt/gt[0-9]*; do
        [ -d "$gt" ] || continue
        prefix="gt/${gt##*/}"
        read_value "$gt/rps_act_freq_mhz" "$prefix/rps_act_freq_mhz"
        read_value "$gt/rps_cur_freq_mhz" "$prefix/rps_cur_freq_mhz"
        read_value "$gt/rc6_residency_ms" "$prefix/rc6_residency_ms"
    done

    # Xe tile/GT telemetry.
    for tile in "$card"/device/tile[0-9]*; do
        [ -d "$tile" ] || continue
        for gt in "$tile"/gt[0-9]*; do
            [ -d "$gt" ] || continue
            prefix="device/${tile##*/}/${gt##*/}"
            read_value "$gt/freq0/act_freq" "$prefix/freq0/act_freq"
            read_value "$gt/freq0/cur_freq" "$prefix/freq0/cur_freq"
            read_value "$gt/gtidle/idle_residency_ms" "$prefix/gtidle/idle_residency_ms"
        done
    done

    printf 'GPU hwmon nodes:'
    found=0
    for hw in "$card"/device/hwmon/hwmon*; do
        [ -d "$hw" ] || continue
        found=1
        printf ' %s' "${hw##*/}"
    done
    [ "$found" -eq 0 ] && printf ' none'
    printf '\n'
done

printf '\n--- power_supply capabilities ---\n'
for supply in /sys/class/power_supply/*; do
    [ -d "$supply" ] || continue
    printf '\n[%s]\n' "${supply##*/}"
    for attr in type present status capacity capacity_level energy_now energy_full energy_full_design charge_now charge_full charge_full_design power_now voltage_now voltage_avg voltage_min_design current_now current_avg cycle_count time_to_empty_now time_to_empty_avg time_to_full_now time_to_full_avg; do
        read_value "$supply/$attr" "$attr"
    done
done

printf '\n--- powercap energy domains ---\n'
find /sys/class/powercap -maxdepth 5 -type f -name energy_uj 2>/dev/null | while IFS= read -r energy; do
    domain=${energy%/energy_uj}
    printf '\n[%s]\n' "$domain"
    read_value "$domain/name" 'name'
    read_value "$domain/enabled" 'enabled'
    read_value "$domain/energy_uj" 'energy_uj'
    read_value "$domain/max_energy_range_uj" 'max_energy_range_uj'
done

printf '\n--- hwmon capabilities (class and physical-device views) ---\n'
for hw in /sys/class/hwmon/hwmon*; do
    [ -d "$hw" ] || continue
    printf '\n[%s]\n' "${hw##*/}"
    read_value "$hw/name" 'driver'
    for view in "$hw" "$hw/device"; do
        [ -d "$view" ] || continue
        [ "$view" = "$hw" ] && view_name='class' || view_name='device'
        for file in "$view"/temp*_input "$view"/temp*_label "$view"/temp*_fault "$view"/temp*_input_fault \
            "$view"/temp*_enable "$view"/temp*_alarm \
            "$view"/fan*_input "$view"/fan*_label "$view"/fan*_fault "$view"/fan*_enable "$view"/fan*_alarm \
            "$view"/in*_input "$view"/in*_average "$view"/in*_label \
            "$view"/curr*_input "$view"/curr*_average "$view"/curr*_label \
            "$view"/power*_input "$view"/power*_average "$view"/power*_label "$view"/power*_cap_alarm \
            "$view"/energy*_input "$view"/energy*_label "$view"/freq*_input "$view"/freq*_label \
            "$view"/humidity*_input "$view"/humidity*_label; do
            [ -e "$file" ] || continue
            read_value "$file" "$view_name/${file##*/}"
        done
    done
done

printf '\n--- Interpretation ---\n'
printf '%s\n' \
  'The report lists capabilities exposed by the running Linux kernel/drivers.' \
  'An absent attribute can mean that the driver/hardware does not expose that telemetry.' \
  'CinnaMetrics should consume available standard capabilities and never fabricate missing values.'
printf '\nEnd of report. Review before sharing. No data was transmitted.\n'
