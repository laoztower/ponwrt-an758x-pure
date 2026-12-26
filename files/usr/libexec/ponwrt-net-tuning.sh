#!/bin/sh
# Pure PonWrt (Airoha AN7581 / AN7583) 网络调优脚本

# 若无线接口未开启 AP 隔离与 M2U，同步关闭网桥端口 m2u 与 hairpin，消除 mDNS/组播双份空口回环
tune_wlan_brport() {
    local dev="$1" brif iso_sysfs iso_hostapd
    brif="/sys/devices/virtual/net/br-lan/brif/$dev"
    [ -d "$brif" ] || return 0
    iso_sysfs=$(cat "$brif/isolated" 2>/dev/null || echo 0)
    [ "$iso_sysfs" = "1" ] && return 0
    iso_hostapd=$(awk -v bss="$dev" '
        $0 ~ "^(interface|bss)=" bss "$" { found=1; next }
        /^(interface|bss)=/ { found=0 }
        found && /^(ap_isolate|multicast_to_unicast|proxy_arp)=1$/ { print "1"; exit }
    ' /var/run/hostapd-*.conf 2>/dev/null)
    [ "$iso_hostapd" = "1" ] && return 0
    [ -w "$brif/multicast_to_unicast" ] && echo 0 > "$brif/multicast_to_unicast" 2>/dev/null || true
    [ -w "$brif/hairpin_mode" ] && echo 0 > "$brif/hairpin_mode" 2>/dev/null || true
}

tune_netdev() {
    local dev="$1" q eth_port wlan_port
    [ -n "$dev" ] && [ -d "/sys/class/net/$dev" ] || return 0

    case "$dev" in
        eth0|pon0|lan1|lan2|lan3|lan4|phy0-ap0|pppoe-wan|pon0.*|br-lan)
            for q in /sys/class/net/"$dev"/queues/rx-*; do
                [ -f "$q/rps_cpus" ] && echo "0" > "$q/rps_cpus" 2>/dev/null || true
                [ -f "$q/rps_flow_cnt" ] && echo 0 > "$q/rps_flow_cnt" 2>/dev/null || true
            done
            ;;
        phy1-ap0)
            for q in /sys/class/net/"$dev"/queues/rx-*; do
                [ -f "$q/rps_cpus" ] && echo "3" > "$q/rps_cpus" 2>/dev/null || true
                [ -f "$q/rps_flow_cnt" ] && echo 4096 > "$q/rps_flow_cnt" 2>/dev/null || true
            done
            ;;
    esac

    case "$dev" in
        eth0|pon0|lan1|lan2|lan3|lan4)
            [ -w "/sys/devices/virtual/net/br-lan/brif/$dev/multicast_router" ] && \
                echo 1 > "/sys/devices/virtual/net/br-lan/brif/$dev/multicast_router" 2>/dev/null || true
            if [ "$dev" = "pon0" ]; then
                ethtool -K pon0 gro off 2>/dev/null || true
            elif [ "$dev" = "eth0" ]; then
                ethtool -K eth0 rx off 2>/dev/null || true
            fi
            ;;
        phy*-ap*)
            tune_wlan_brport "$dev"
            ;;
        br-lan)
            echo 0x4000 > /sys/devices/virtual/net/br-lan/bridge/group_fwd_mask 2>/dev/null || true
            echo 0 > /sys/devices/virtual/net/br-lan/bridge/multicast_snooping 2>/dev/null || true
            echo 0 > /sys/devices/virtual/net/br-lan/bridge/multicast_querier 2>/dev/null || true
            for eth_port in /sys/devices/virtual/net/br-lan/brif/lan* /sys/devices/virtual/net/br-lan/brif/eth*; do
                [ -w "$eth_port/multicast_router" ] && echo 1 > "$eth_port/multicast_router" 2>/dev/null || true
            done
            for wlan_port in /sys/devices/virtual/net/br-lan/brif/phy*-ap*; do
                [ -d "$wlan_port" ] && tune_wlan_brport "$(basename "$wlan_port")"
            done
            ;;
    esac
}

if [ "$1" = "netdev" ] && [ -n "$2" ]; then
    sysctl -w net.core.rps_sock_flow_entries=4096 >/dev/null 2>&1 || true
    tune_netdev "$2"
    exit 0
fi

pin_irq() {
    local irq_num
    irq_num=$(awk -v name="$1" '$NF == name { gsub(":", "", $1); print $1; exit }' /proc/interrupts)
    [ -n "$irq_num" ] && [ -w "/proc/irq/$irq_num/smp_affinity_list" ] && \
        echo "$2" > "/proc/irq/$irq_num/smp_affinity_list" 2>/dev/null || true
}

has_wlan_hw() {
    local bname="" p
    [ -r /tmp/sysinfo/board_name ] && read -r bname < /tmp/sysinfo/board_name 2>/dev/null || true
    case "$bname" in
        fiberhome,hg5585f-*|znxt,zn515xg-d|h3c,hm2004-du|fiberhome,an4475-g2)
            return 0
            ;;
    esac
    for p in /sys/class/ieee80211/phy*; do
        [ -e "$p" ] && return 0
    done
    grep -qE 'mt7915|mt7996' /proc/interrupts 2>/dev/null
}

pin_irq "airoha_eth.0" 1
if has_wlan_hw; then
    pin_irq "airoha_eth.4" 1
else
    pin_irq "airoha_eth.4" 2
fi
pin_irq "mt7915e" 0
pin_irq "1fb64000.ethernet" 0
pin_irq "airoha-xpon-phy" 0

npu_idx=0
for irq_num in $(awk '$NF == "mt7915-npu-rx" { gsub(":", "", $1); print $1 }' /proc/interrupts); do
    if [ "$npu_idx" -eq 0 ]; then
        [ -w "/proc/irq/$irq_num/smp_affinity_list" ] && echo 0 > "/proc/irq/$irq_num/smp_affinity_list" 2>/dev/null || true
    elif [ "$npu_idx" -eq 1 ]; then
        [ -w "/proc/irq/$irq_num/smp_affinity_list" ] && echo 2 > "/proc/irq/$irq_num/smp_affinity_list" 2>/dev/null || true
    fi
    npu_idx=$((npu_idx + 1))
done

[ -x /usr/libexec/mt7916-cpu-affinity.sh ] && /usr/libexec/mt7916-cpu-affinity.sh || true

sysctl -p /etc/sysctl.d/99-ponwrt-optimized.conf >/dev/null 2>&1 || true
sysctl -w net.core.rps_sock_flow_entries=4096 >/dev/null 2>&1 || true
for d in /sys/class/net/*; do
    tune_netdev "$(basename "$d")"
done

cpu_gov=$(uci -q get cpufreq.cpufreq.governor0 2>/dev/null || true)
if [ -z "$cpu_gov" ]; then
    for g in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
        [ -w "$g" ] && echo performance > "$g" 2>/dev/null || true
    done
fi

for p in $(pgrep airoha-pond 2>/dev/null); do
    echo -1000 > "/proc/$p/oom_score_adj" 2>/dev/null || true
done
for p in $(pgrep hostapd 2>/dev/null); do
    echo -500 > "/proc/$p/oom_score_adj" 2>/dev/null || true
done

exit 0
