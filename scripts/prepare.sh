#!/usr/bin/env bash
set -euo pipefail

if [ $# -lt 2 ]; then
    echo "Usage: $0 <openwrt_dir> <variant>" >&2
    exit 1
fi

OPENWRT_DIR="$(cd "$1" && pwd)"
VARIANT="$2"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OVERLAY_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

case "$VARIANT" in
    hg5585f-cu-router)
        LAN_IP="192.168.6.1"
        IS_PON="0"
        HAS_WIFI="1"
        HAS_USB="0"
        BASE_CONFIG="configs/an7581.config"
        TARGET_PREFIX="airoha_an7581"
        DEVICES="fiberhome_hg5585f-cu"
        ;;
    hg5585f-cu-pon)
        LAN_IP="192.168.1.1"
        IS_PON="1"
        HAS_WIFI="1"
        HAS_USB="1"
        BASE_CONFIG="configs/an7581.config"
        TARGET_PREFIX="airoha_an7581"
        DEVICES="fiberhome_hg5585f-cu"
        ;;
    hg5585f-ct-router)
        LAN_IP="192.168.6.1"
        IS_PON="0"
        HAS_WIFI="1"
        HAS_USB="0"
        BASE_CONFIG="configs/an7581.config"
        TARGET_PREFIX="airoha_an7581"
        DEVICES="fiberhome_hg5585f-ct"
        ;;
    hg5585f-ct-pon)
        LAN_IP="192.168.1.1"
        IS_PON="1"
        HAS_WIFI="1"
        HAS_USB="1"
        BASE_CONFIG="configs/an7581.config"
        TARGET_PREFIX="airoha_an7581"
        DEVICES="fiberhome_hg5585f-ct"
        ;;
    xg-040g-md-router)
        LAN_IP="192.168.6.1"
        IS_PON="0"
        HAS_WIFI="0"
        HAS_USB="0"
        BASE_CONFIG="configs/an7581.config"
        TARGET_PREFIX="airoha_an7581"
        DEVICES="nokia_xg-040g-md-ubi"
        ;;
    xg-040g-md-pon)
        LAN_IP="192.168.1.1"
        IS_PON="1"
        HAS_WIFI="0"
        HAS_USB="1"
        BASE_CONFIG="configs/an7581.config"
        TARGET_PREFIX="airoha_an7581"
        DEVICES="nokia_xg-040g-md-ubi"
        ;;
    xg-040g-mf-pon)
        LAN_IP="192.168.1.1"
        IS_PON="1"
        HAS_WIFI="0"
        HAS_USB="1"
        BASE_CONFIG="configs/an7583.config"
        TARGET_PREFIX="airoha_an7583"
        DEVICES="nokia_xg-040g-mf-ubi nokia_xg-040g-mf"
        ;;
    xg-040g-mf-router)
        LAN_IP="192.168.6.1"
        IS_PON="0"
        HAS_WIFI="0"
        HAS_USB="0"
        BASE_CONFIG="configs/an7583.config"
        TARGET_PREFIX="airoha_an7583"
        DEVICES="nokia_xg-040g-mf-ubi nokia_xg-040g-mf"
        ;;
    *)
        echo "Error: Unknown variant '$VARIANT'" >&2
        exit 1
        ;;
esac

echo "=== [Pure PonWrt] Preparing variant: $VARIANT (IP=$LAN_IP, PON=$IS_PON, WIFI=$HAS_WIFI, USB=$HAS_USB) ==="
cd "$OPENWRT_DIR"

# 1. 确保 luci-app-airoha-npu 与 luci-theme-argon 可用，并移除不需要的主题和插件包
if [ ! -d "./package/luci-app-airoha-npu" ]; then
    echo "--> Cloning luci-app-airoha-npu..."
    git clone --depth 1 https://github.com/rchen14b/luci-app-airoha-npu.git ./package/luci-app-airoha-npu
fi

if [ ! -d "./feeds/luci/themes/luci-theme-argon" ] && [ ! -d "./package/feeds/luci/luci-theme-argon" ] && [ ! -d "./package/luci-theme-argon" ]; then
    echo "--> Cloning luci-theme-argon..."
    git clone --depth 1 https://github.com/jerrykuku/luci-theme-argon.git ./package/luci-theme-argon
    rm -f ./tmp/.packageinfo ./tmp/.config-package.in 2>/dev/null || true
fi

rm -rf ./package/luci-theme-maofan ./package/luci-app-maofan ./package/maofan-data ./package/maofan-stun \
       ./package/luci-theme-footstrap ./package/luci-app-momo 2>/dev/null || true

# 2. 清理上游 files/ 中所有第三方软件与非必要主题文件
rm -rf \
    ./files/etc/config/vantage \
    ./files/etc/config/vantage_theme \
    ./files/etc/nftables.d/30-sidestore.nft \
    ./files/etc/hotplug.d/iface/95-iptv-m3u-ip \
    ./files/etc/init.d/tailscale \
    ./files/usr/bin/sb* \
    ./files/usr/libexec/honk-ppe-gate.sh \
    ./files/www/iptv.m3u \
    ./files/etc/uci-defaults/99-custom-settings \
    ./files/etc/sysupgrade.conf \
    ./files/usr/lib/lua/luci/i18n/vantage* \
    ./files/usr/share/luci/menu.d/luci-app-vantage.json \
    ./files/usr/share/rpcd/acl.d/luci-app-vantage.json \
    ./files/usr/share/rpcd/acl.d/luci-theme-vantage.json \
    ./files/usr/share/rpcd/ucode/luci.vantage \
    ./files/usr/share/ucode/luci/template/themes/vantage \
    ./files/www/luci-static/resources/menu-vantage.js \
    ./files/www/luci-static/resources/vantage* \
    ./files/www/luci-static/resources/view/vantage \
    ./files/www/luci-static/vantage \
    2>/dev/null || true

# 3. 保留上游的遥测脚本、LuCI 刷机断连修复与 Rust 编译修复
if [ -f "./scripts/integrate-temperature.py" ]; then
    python3 ./scripts/integrate-temperature.py . || true
fi
chmod 0755 ./files/sbin/tempinfo ./files/sbin/cpuusage 2>/dev/null || true
if [ -f "./scripts/patch-luci-cpuusage.sh" ]; then
    bash ./scripts/patch-luci-cpuusage.sh || true
fi

apply_feed_patch() {
    local feed_dir="$1"
    local patch_file="$2"
    local desc="$3"
    local mode="${4:-optional}"
    if (cd "$feed_dir" && git apply --check "$patch_file" 2>/dev/null); then
        echo "--> Applying ${desc}..."
        (cd "$feed_dir" && git apply "$patch_file")
    elif patch -d "$feed_dir" -p1 -N --fuzz=2 --dry-run < "$patch_file" >/dev/null 2>&1; then
        echo "--> Applying ${desc} (with fuzz<=2)..."
        patch -d "$feed_dir" -p1 -N --fuzz=2 --no-backup-if-mismatch < "$patch_file"
    elif [ "$mode" = "required" ]; then
        echo "ERROR: Required patch failed to apply cleanly: ${desc} (${patch_file})" >&2
        exit 1
    else
        echo "--> Skipping ${desc} (already absorbed upstream or context changed)"
    fi
}

if [ -d "./feeds/luci" ] && [ -f "$OPENWRT_DIR/patches/04-luci-flash-wait-offline-before-reconnect.patch" ]; then
    if ! grep -q "waitOfflineThenReconnect" "./feeds/luci/modules/luci-mod-system/htdocs/luci-static/resources/view/system/flash.js" 2>/dev/null; then
        apply_feed_patch "feeds/luci" "$OPENWRT_DIR/patches/04-luci-flash-wait-offline-before-reconnect.patch" "LuCI flash wait-offline-before-reconnect patch"
    fi
    ./scripts/feeds install -p luci -f luci-mod-system || true
fi

RUST_MAKEFILE="./feeds/packages/lang/rust/Makefile"
if [ -f "$RUST_MAKEFILE" ] && grep -q 'llvm\.download-ci-llvm=true' "$RUST_MAKEFILE"; then
    sed -i 's/llvm\.download-ci-llvm=true/llvm.download-ci-llvm=false/g' "$RUST_MAKEFILE"
fi

if [ -L "./package/feeds/packages/squeezelite" ]; then
    rm -f "./package/feeds/packages/squeezelite"
fi

# 4. 仅在光猫版中应用 PON 补丁并迁移 Rust Makefile；纯路由版剥离 PON 与 USB
if [ "$IS_PON" = "1" ]; then
    echo "--> Applying PON driver & userspace patches..."
    if [ -d "./feeds/pon_drivers" ] && [ -f "$OPENWRT_DIR/patches/01-pon-drivers-epon-laser-recovery.patch" ]; then
        if ! grep -q "airoha_xpon_epon_recover_tx" "./feeds/pon_drivers/airoha-xpon/src/airoha-xpon-main.c" 2>/dev/null; then
            apply_feed_patch "feeds/pon_drivers" "$OPENWRT_DIR/patches/01-pon-drivers-epon-laser-recovery.patch" "EN7572 burst laser latch recovery patch to pon_drivers"
        fi
        ./scripts/feeds install -p pon_drivers -f || true
    fi
    if [ -d "./feeds/pon_drivers" ] && [ -f "$OPENWRT_DIR/patches/05-pon-drivers-xgpon-rx-mbi-recovery.patch" ]; then
        if ! grep -q "rx_mbi_threshold = 3;" "./feeds/pon_drivers/airoha-xpon/src/airoha-xpon-xgpon.c" 2>/dev/null; then
            apply_feed_patch "feeds/pon_drivers" "$OPENWRT_DIR/patches/05-pon-drivers-xgpon-rx-mbi-recovery.patch" "XG-PON O5 RX MBI FIFO overrun recovery default-on patch to pon_drivers" "required"
        fi
        ./scripts/feeds install -p pon_drivers -f || true
    fi
    if [ -d "./feeds/pon_drivers" ] && [ -f "$OPENWRT_DIR/patches/09-pon-drivers-xgpon-o5-ranging-ack-fix.patch" ]; then
        if ! grep -q "tx_sync=%d" "./feeds/pon_drivers/airoha-xpon/src/airoha-xpon-ploam.c" 2>/dev/null; then
            apply_feed_patch "feeds/pon_drivers" "$OPENWRT_DIR/patches/09-pon-drivers-xgpon-o5-ranging-ack-fix.patch" "XG-PON O5 CUR_PIK_INDEX & TX_SYNC_READY ranging ACK fix to pon_drivers" "required"
        fi
        ./scripts/feeds install -p pon_drivers -f || true
    fi
    if [ -d "./feeds/pon_drivers" ] && [ -f "$OPENWRT_DIR/patches/10-pon-drivers-multicast-gem-rx-gate.patch" ]; then
        if ! grep -q "multicast_gem_rx" "./feeds/pon_drivers/airoha-xpon/src/airoha-xpon-ploam.c" 2>/dev/null; then
            apply_feed_patch "feeds/pon_drivers" "$OPENWRT_DIR/patches/10-pon-drivers-multicast-gem-rx-gate.patch" "XG-PON hitless hardware multicast GEM RX gate (default on) to pon_drivers" "required"
        fi
        ./scripts/feeds install -p pon_drivers -f || true
    fi
    if [ -d "./feeds/pon_drivers" ] && [ -f "$OPENWRT_DIR/patches/13-pon-drivers-reject-unsupported-modes.patch" ]; then
        if ! grep -q "is not supported by this driver build" "./feeds/pon_drivers/airoha-xpon/src/airoha-xpon-mode.c" 2>/dev/null; then
            apply_feed_patch "feeds/pon_drivers" "$OPENWRT_DIR/patches/13-pon-drivers-reject-unsupported-modes.patch" "reject unsupported GPON and unstable AN7581 epon-1g modes in pon_drivers" "required"
        fi
        ./scripts/feeds install -p pon_drivers -f || true
    fi

    if [ -d "./feeds/pon_userspace" ] && [ -f "$OPENWRT_DIR/patches/02-pon-userspace-loid-padding-wire-view.patch" ]; then
        apply_feed_patch "feeds/pon_userspace" "$OPENWRT_DIR/patches/02-pon-userspace-loid-padding-wire-view.patch" "LOID padding & wire byte preview patch to pon_userspace"
        ./scripts/feeds install -p pon_userspace -f || true
    fi
    if [ -d "./feeds/pon_userspace" ] && [ -f "$OPENWRT_DIR/patches/03-pon-userspace-iptv-bridge-mac-fix.patch" ]; then
        apply_feed_patch "feeds/pon_userspace" "$OPENWRT_DIR/patches/03-pon-userspace-iptv-bridge-mac-fix.patch" "IPTV bridge MAC flipping root-fix patch to pon_userspace"
        ./scripts/feeds install -p pon_userspace -f || true
    fi
    if [ -d "./feeds/pon_userspace" ] && [ -f "$OPENWRT_DIR/patches/07-pon-userspace-ctc-preserve-all-vlans.patch" ]; then
        if ! grep -q "MAX_VLAN_OBJECTS" "./feeds/pon_userspace/airoha-pon-daemons/src/src/oam/ctc.rs" 2>/dev/null; then
            apply_feed_patch "feeds/pon_userspace" "$OPENWRT_DIR/patches/07-pon-userspace-ctc-preserve-all-vlans.patch" "CTC OAM preserve-all-VLANs patch (upstream pon-userspace PR #14)"
        fi
        ./scripts/feeds install -p pon_userspace -f || true
    fi
    if [ -d "./feeds/pon_userspace" ] && [ -f "$OPENWRT_DIR/patches/08-pon-userspace-huawei-omci-me.patch" ]; then
        if ! grep -q "CLASS_VENDOR_65346" "./feeds/pon_userspace/airoha-pon-daemons/src/src/omci/schema.rs" 2>/dev/null; then
            apply_feed_patch "feeds/pon_userspace" "$OPENWRT_DIR/patches/08-pon-userspace-huawei-omci-me.patch" "Huawei OLT OMCI vendor ME & ANI-G patch (upstream pon-userspace PR #17)"
        fi
        ./scripts/feeds install -p pon_userspace -f || true
    fi
    if [ -d "./feeds/pon_userspace" ] && [ -f "$OPENWRT_DIR/patches/11-pon-userspace-huawei-omci-extended-create-and-pm-me.patch" ]; then
        if ! grep -q "CLASS_VENDOR_350" "./feeds/pon_userspace/airoha-pon-daemons/src/src/omci/schema.rs" 2>/dev/null; then
            apply_feed_patch "feeds/pon_userspace" "$OPENWRT_DIR/patches/11-pon-userspace-huawei-omci-extended-create-and-pm-me.patch" "Huawei MA5800 OMCI extended CREATE, PM MEs & vendor MEs 350/373 to pon_userspace"
        fi
        ./scripts/feeds install -p pon_userspace -f || true
    fi
    if [ -d "./feeds/pon_userspace" ] && [ -f "$OPENWRT_DIR/patches/12-pon-userspace-multicast-gem-rx-and-iptv-qos.patch" ]; then
        if ! grep -q "multicast_gem_rx" "./feeds/pon_userspace/airoha-ponctl/files/pon.init" 2>/dev/null; then
            apply_feed_patch "feeds/pon_userspace" "$OPENWRT_DIR/patches/12-pon-userspace-multicast-gem-rx-and-iptv-qos.patch" "Multicast GEM RX UCI/LuCI & enhanced luci-app-iptv (802.1p QoS) to pon_userspace"
        fi
        ./scripts/feeds install -p pon_userspace -f || true
    fi

    # 4.1 适配 immortalwrt/packages 移除 lang/rust：将 pon_userspace 的 Rust 包迁移至核心 include/rust-package.mk
    if [ -d "./feeds/pon_userspace" ] && [ ! -f "./feeds/packages/lang/rust/rust-package.mk" ] && [ -f "./include/rust-package.mk" ]; then
        echo "--> Migrating pon_userspace Rust Makefiles to core include/rust-package.mk..."
        for mk in ./feeds/pon_userspace/airoha-pon-daemons/Makefile ./feeds/pon_userspace/airoha-ponctl/Makefile; do
            [ -f "$mk" ] || continue
            sed -i \
                -e '/^PKG_BUILD_DEPENDS:=rust\/host$/d' \
                -e 's|^include \$(TOPDIR)/feeds/packages/lang/rust/rust-package\.mk$|PKG_SKIP_DOWNLOAD:=1\ninclude $(INCLUDE_DIR)/rust-package.mk|' \
                -e 's|\$(RUST_ARCH_DEPENDS)|$(RUST_PKG_DEPENDS)|g' \
                "$mk"
        done
        ./scripts/feeds install -p pon_userspace -f || true
        rm -f ./tmp/.packageinfo ./tmp/.config-package.in 2>/dev/null || true
    fi
else
    echo "--> Stripping PON and USB from $VARIANT router build..."
    rm -f ./target/linux/airoha/base-files/etc/board.d/03_pon_data
    rm -rf \
        ./files/etc/init.d/airoha-pond \
        ./files/usr/libexec/airoha-pon-debug \
        ./files/usr/sbin/backup-fiberhome-pon.sh \
        ./files/usr/sbin/restore-fiberhome-pon.sh \
        ./files/usr/share/luci/menu.d/luci-app-pon.json \
        ./files/usr/share/rpcd/acl.d/luci-app-pon.json \
        ./files/www/luci-static/resources/view/pon \
        2>/dev/null || true

    case "$VARIANT" in
        hg5585f-cu-router|hg5585f-ct-router)
            # 修改 an7581.mk 中 fiberhome_hg5585f-common，移除 PON 与 USB 依赖包
            python3 - <<'PYEOF'
from pathlib import Path
import re

mk_path = Path("target/linux/airoha/image/an7581.mk")
text = mk_path.read_text(encoding="utf-8")
pattern = re.compile(
    r"(define Device/fiberhome_hg5585f-common.*?DEVICE_PACKAGES := )(.*?)(\nendef)",
    re.DOTALL,
)
m = pattern.search(text)
if not m:
    raise SystemExit("Failed to find Device/fiberhome_hg5585f-common in an7581.mk")

new_pkgs = (
    "kmod-gpio-button-hotplug kmod-leds-gpio \\\n"
    "\t kmod-mt7915e kmod-mt7916-firmware airoha-en7581-mt7916-npu-firmware wpad-openssl \\\n"
    "\t fitblk nand-utils ubi-utils"
)
mk_path.write_text(text[:m.start(2)] + new_pkgs + text[m.end(2):], encoding="utf-8")
PYEOF

            # 在对应 HG5585F DTS 末尾禁用光口与 USB 控制器节点
            if [ "$VARIANT" = "hg5585f-cu-router" ]; then
                HG_DTS="target/linux/airoha/dts/an7581-fiberhome-hg5585f-cu.dts"
                BOARD_MATCH="fiberhome,hg5585f-cu)"
            else
                HG_DTS="target/linux/airoha/dts/an7581-fiberhome-hg5585f-ct.dts"
                BOARD_MATCH="fiberhome,hg5585f-ct)"
            fi
            if ! grep -q "pure-router-disable-pon-usb" "$HG_DTS"; then
                cat >> "$HG_DTS" <<'DTSEOF'

/* pure-router-disable-pon-usb */
&hg5585f_bosa {
	status = "disabled";
};

&i2c0 {
	status = "disabled";
};

&pon_pcs {
	status = "disabled";
};

&xpon_mac {
	status = "disabled";
};

&gdm2 {
	status = "disabled";
};

&usb0 {
	status = "disabled";
};

&usb1 {
	status = "disabled";
};
DTSEOF
            fi

            # 将对应 HG5585F 默认网口分配改为 lan1=WAN, lan2~lan4=LAN
            python3 - "$BOARD_MATCH" <<'PYEOF'
from pathlib import Path
import sys

board_match = sys.argv[1]
net_path = Path("target/linux/airoha/an7581/base-files/etc/board.d/02_network")
text = net_path.read_text(encoding="utf-8")
old = 'ucidef_set_interfaces_lan_wan "lan1 lan2 lan3 lan4" "pon0"'
idx = text.find(board_match)
if idx == -1:
    raise SystemExit(f"Failed to find {board_match} in 02_network")
esac_idx = text.find("esac", idx)
if esac_idx == -1:
    raise SystemExit(f"Failed to find closing esac for {board_match} in 02_network")
block = text[idx:esac_idx]
if block.count(old) != 1:
    raise SystemExit(f"Expected exactly 1 default lan/wan line in {board_match} block, found {block.count(old)}")
new_block = block.replace(old, 'ucidef_set_interfaces_lan_wan "lan2 lan3 lan4" "lan1"', 1)
net_path.write_text(text[:idx] + new_block + text[esac_idx:], encoding="utf-8")
PYEOF
            ;;
        xg-040g-md-router)
            # 修改 an7581.mk 中 nokia_xg-040g-md-common，移除 PON 与 USB 依赖包
            python3 - <<'PYEOF'
from pathlib import Path
import re

mk_path = Path("target/linux/airoha/image/an7581.mk")
text = mk_path.read_text(encoding="utf-8")
pattern = re.compile(
    r"(define Device/nokia_xg-040g-md-common.*?DEVICE_PACKAGES := )(.*?)(\nendef)",
    re.DOTALL,
)
m = pattern.search(text)
if not m:
    raise SystemExit("Failed to find Device/nokia_xg-040g-md-common in an7581.mk")

new_pkgs = "kmod-gpio-button-hotplug kmod-leds-gpio kmod-phy-airoha-en8811h"
mk_path.write_text(text[:m.start(2)] + new_pkgs + text[m.end(2):], encoding="utf-8")
PYEOF

            # 在 XG-040G-MD UBI DTS 末尾禁用光模块/PON 与 USB 节点（AN7581 无 &usb_phy 节点）
            MD_DTS="target/linux/airoha/dts/an7581-nokia_xg-040g-md-ubi.dts"
            if ! grep -q "pure-router-disable-pon-usb" "$MD_DTS"; then
                cat >> "$MD_DTS" <<'DTSEOF'

/* pure-router-disable-pon-usb */
&en7572 {
	status = "disabled";
};

&i2c0 {
	status = "disabled";
};

&pon_pcs {
	status = "disabled";
};

&xpon_mac {
	status = "disabled";
};

&gdm2 {
	status = "disabled";
};

&usb0 {
	status = "disabled";
};

&usb1 {
	status = "disabled";
};
DTSEOF
            fi

            # 将 XG-040G-MD 默认网口分配改为 lan1(2.5G)=WAN, lan2~lan4(1G)=LAN
            python3 - <<'PYEOF'
from pathlib import Path

net_path = Path("target/linux/airoha/an7581/base-files/etc/board.d/02_network")
text = net_path.read_text(encoding="utf-8")
old = 'ucidef_set_interfaces_lan_wan "lan1 lan2 lan3 lan4" "pon0"'
md_idx = text.find("nokia,xg-040g-md-ubi")
if md_idx == -1:
    raise SystemExit("Failed to find nokia,xg-040g-md-ubi in 02_network")
esac_idx = text.find("esac", md_idx)
if esac_idx == -1:
    raise SystemExit("Failed to find closing esac for nokia,xg-040g-md-ubi in 02_network")
md_block = text[md_idx:esac_idx]
if md_block.count(old) != 1:
    raise SystemExit(f"Expected exactly 1 default lan/wan line in nokia,xg-040g-md-ubi block, found {md_block.count(old)}")
new_block = md_block.replace(old, 'ucidef_set_interfaces_lan_wan "lan2 lan3 lan4" "lan1"', 1)
net_path.write_text(text[:md_idx] + new_block + text[esac_idx:], encoding="utf-8")
PYEOF
            ;;
        xg-040g-mf-router)
            # 修改 an7583.mk 中 nokia_xg-040g-mf-common，移除 PON 与 USB 依赖包
            python3 - <<'PYEOF'
from pathlib import Path
import re

mk_path = Path("target/linux/airoha/image/an7583.mk")
text = mk_path.read_text(encoding="utf-8")
pattern = re.compile(
    r"(define Device/nokia_xg-040g-mf-common.*?DEVICE_PACKAGES := )(.*?)(\nendef)",
    re.DOTALL,
)
m = pattern.search(text)
if not m:
    raise SystemExit("Failed to find Device/nokia_xg-040g-mf-common in an7583.mk")

new_pkgs = "kmod-phy-airoha-en8811h"
mk_path.write_text(text[:m.start(2)] + new_pkgs + text[m.end(2):], encoding="utf-8")
PYEOF

            # 在 XG-040G-MF common DTSI 末尾禁用光模块/PON 与 USB 节点
            MF_DTSI="target/linux/airoha/dts/an7583-nokia_xg-040g-mf-common.dtsi"
            if ! grep -q "pure-router-disable-pon-usb" "$MF_DTSI"; then
                cat >> "$MF_DTSI" <<'DTSEOF'

/* pure-router-disable-pon-usb */
&en7572 {
	status = "disabled";
};

&i2c0 {
	status = "disabled";
};

&pon_pcs {
	status = "disabled";
};

&xpon_mac {
	status = "disabled";
};

&gdm2 {
	status = "disabled";
};

&usb0 {
	status = "disabled";
};

&usb_phy {
	status = "disabled";
};
DTSEOF
            fi

            # 将 XG-040G-MF 默认网口分配改为 lan1(2.5G)=WAN, lan2~lan4(1G)=LAN
            python3 - <<'PYEOF'
from pathlib import Path

net_path = Path("target/linux/airoha/an7583/base-files/etc/board.d/02_network")
text = net_path.read_text(encoding="utf-8")
old = 'ucidef_set_interfaces_lan_wan "lan1 lan2 lan3 lan4" "pon0"'
mf_idx = text.find("nokia,xg-040g-mf")
if mf_idx == -1:
    raise SystemExit("Failed to find nokia,xg-040g-mf in an7583 02_network")
sub_end = text.find(";;", mf_idx)
mf_block = text[mf_idx:sub_end]
if old not in mf_block:
    raise SystemExit("Failed to find default lan/wan line in nokia,xg-040g-mf block")
new_block = mf_block.replace(old, 'ucidef_set_interfaces_lan_wan "lan2 lan3 lan4" "lan1"', 1)
net_path.write_text(text[:mf_idx] + new_block + text[sub_end:], encoding="utf-8")
PYEOF
            ;;
    esac
fi

# 5. 无无线机型彻底清理 files/ 中的无线配置与脚本；AN7583 清理无用的 EN7581 NPU 固件
if [ "$HAS_WIFI" = "0" ]; then
    echo "--> Stripping wireless files for non-Wi-Fi device..."
    rm -rf \
        ./files/etc/Wireless \
        ./files/etc/hotplug.d/firmware/10-mt7916-an-eeprom \
        ./files/etc/init.d/mt7916-an-eeprom \
        ./files/etc/hotplug.d/net/99-mt7916-cpu-affinity \
        ./files/usr/libexec/mt7916-cpu-affinity.sh \
        2>/dev/null || true
fi

if [ "$TARGET_PREFIX" = "airoha_an7583" ]; then
    echo "--> Removing unused EN7581 NPU firmware blobs for AN7583..."
    rm -f \
        ./files/lib/firmware/airoha/en7581_npu_data.bin \
        ./files/lib/firmware/airoha/en7581_npu_rv32.bin \
        2>/dev/null || true
    if [ -f "$OVERLAY_DIR/patches/999-thermal-airoha-fix-an7583-compatible-and-parent-syscon.patch" ]; then
        echo "--> Installing AN7583 thermal driver compatible/parent-syscon fix patch..."
        cp "$OVERLAY_DIR/patches/999-thermal-airoha-fix-an7583-compatible-and-parent-syscon.patch" \
           ./target/linux/airoha/patches-6.18/999-thermal-airoha-fix-an7583-compatible-and-parent-syscon.patch
    fi
fi

# 6. 注入纯净版网络调优与首次启动 UCI 脚本
mkdir -p ./files/usr/libexec ./files/etc/uci-defaults
cp "$OVERLAY_DIR/files/usr/libexec/ponwrt-net-tuning.sh" ./files/usr/libexec/ponwrt-net-tuning.sh
chmod 0755 ./files/usr/libexec/ponwrt-net-tuning.sh

sed -e "s/__IS_PON__/${IS_PON}/g" \
    "$OVERLAY_DIR/files/etc/uci-defaults/99-pure-settings.template" \
    > ./files/etc/uci-defaults/99-pure-settings
chmod 0755 ./files/etc/uci-defaults/99-pure-settings

# 6.1 构建期写入默认 LAN IP 与 root 密码（避免 uci-defaults 破坏 CIDR 掩码导致 netifd 无法配 IP）
python3 - "$LAN_IP" <<'PYEOF'
import pathlib, subprocess, sys

lan_ip = sys.argv[1]
if lan_ip != "192.168.1.1":
    cfg_gen = pathlib.Path("package/base-files/files/bin/config_generate")
    text = cfg_gen.read_text(encoding="utf-8")
    assert '"192.168.1.1"' in text, 'Default LAN IP "192.168.1.1" not found in config_generate'
    text = text.replace('"192.168.1.1"', f'"{lan_ip}"', 1)
    cfg_gen.write_text(text, encoding="utf-8")
    print(f"Updated config_generate default LAN IP to {lan_ip}")

shadow_path = pathlib.Path("package/base-files/files/etc/shadow")
pw_hash = subprocess.check_output(["openssl", "passwd", "-6", "password"], text=True).strip()
assert pw_hash.startswith("$6$"), f"Unexpected hash format: {pw_hash}"
lines = shadow_path.read_text(encoding="utf-8").splitlines()
assert lines and lines[0].startswith("root:"), f"Unexpected root shadow line: {lines[0] if lines else ''}"
lines[0] = f"root:{pw_hash}:20000:0:99999:7:::"
assert len(lines[0].split(":")) == 9, "Shadow entry must have 9 fields"
shadow_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
print("Updated package/base-files/files/etc/shadow root password to 'password'")
PYEOF

# 7. 生成 .config
echo "--> Generating .config from $BASE_CONFIG..."
python3 - "$BASE_CONFIG" "$TARGET_PREFIX" "$DEVICES" "$HAS_WIFI" "$HAS_USB" "$IS_PON" "$OVERLAY_DIR" <<'PYEOF'
import sys
from pathlib import Path

base_cfg, target_prefix, devices_str, has_wifi, has_usb, is_pon, overlay_dir = sys.argv[1:8]
devices = devices_str.split()

drop_prefixes = (
    "CONFIG_TARGET_DEVICE_",
    f"CONFIG_TARGET_{target_prefix}_DEVICE_",
    "CONFIG_TARGET_ALL_PROFILES",
    "CONFIG_PACKAGE_honk",
    "CONFIG_PACKAGE_luci-app-",
    "CONFIG_PACKAGE_luci-theme-",
    "CONFIG_PACKAGE_luci-i18n-",
    "CONFIG_PACKAGE_luci-lib-daeuniverse",
    "CONFIG_PACKAGE_v2ray-",
    "CONFIG_PACKAGE_tailscale",
    "CONFIG_PACKAGE_rtp2httpd",
    "CONFIG_PACKAGE_maofan",
    "CONFIG_PACKAGE_ddns-scripts",
    "CONFIG_PACKAGE_cpufreq",
    "CONFIG_PACKAGE_coremark",
    "CONFIG_PACKAGE_htop",
    "CONFIG_PACKAGE_iperf3",
    "CONFIG_PACKAGE_yq",
    "CONFIG_PACKAGE_zram",
    "CONFIG_PACKAGE_kmod-zram",
    "CONFIG_PACKAGE_curl",
    "CONFIG_PACKAGE_pciutils",
    "CONFIG_PACKAGE_kmod-wireguard",
    "CONFIG_PACKAGE_kmod-sched-cake",
    "CONFIG_PACKAGE_sing-box",
    "CONFIG_PACKAGE_momo",
    "CONFIG_PACKAGE_msd_lite",
    "CONFIG_MODULE_DEFAULT_luci-app-iptv",
    "CONFIG_MODULE_DEFAULT_luci-i18n-iptv-zh-cn",
)

if has_wifi == "0":
    drop_prefixes += (
        "CONFIG_PACKAGE_kmod-mt79",
        "CONFIG_PACKAGE_airoha-en7581-mt7916-npu-firmware",
        "CONFIG_PACKAGE_kmod-cfg80211",
        "CONFIG_PACKAGE_kmod-mac80211",
        "CONFIG_PACKAGE_wpad",
        "CONFIG_PACKAGE_hostapd",
        "CONFIG_PACKAGE_wireless-regdb",
        "CONFIG_PACKAGE_iw",
    )

if has_usb == "0":
    drop_prefixes += (
        "CONFIG_PACKAGE_kmod-usb",
        "CONFIG_PACKAGE_kmod-fs-",
        "CONFIG_PACKAGE_block-mount",
        "CONFIG_PACKAGE_mount-utils",
        "CONFIG_PACKAGE_usbutils",
        "CONFIG_PACKAGE_e2fsprogs",
        "CONFIG_PACKAGE_f2fs-tools",
        "CONFIG_PACKAGE_kmod-regulator-userspace-consumer",
    )

if is_pon == "0":
    drop_prefixes += (
        "CONFIG_PACKAGE_kmod-airoha-xpon",
        "CONFIG_PACKAGE_kmod-airoha-pon-frontend",
        "CONFIG_PACKAGE_kmod-airoha-paged-bosa",
        "CONFIG_PACKAGE_kmod-airoha-en7572",
        "CONFIG_PACKAGE_airoha-pon",
        "CONFIG_PACKAGE_luci-app-pon",
        "CONFIG_PACKAGE_luci-i18n-pon-zh-cn",
        "CONFIG_MODULE_DEFAULT_airoha-ponctl",
        "CONFIG_MODULE_DEFAULT_kmod-airoha-xpon",
    )

lines = []
for raw in Path(base_cfg).read_text(encoding="utf-8").splitlines():
    stripped = raw.strip()
    if stripped.startswith("# "):
        key = stripped[2:].split(" ")[0]
    else:
        key = stripped.split("=")[0]
    if any(key.startswith(p) for p in drop_prefixes):
        continue
    lines.append(raw)

lines.append("")
lines.append("# Target devices")
lines.append("CONFIG_TARGET_MULTI_PROFILE=y")
lines.append("CONFIG_TARGET_PER_DEVICE_ROOTFS=y")
lines.append("# CONFIG_TARGET_ALL_PROFILES is not set")
for dev in devices:
    lines.append(f"CONFIG_TARGET_DEVICE_{target_prefix}_DEVICE_{dev}=y")
    lines.append(f'CONFIG_TARGET_DEVICE_PACKAGES_{target_prefix}_DEVICE_{dev}=""')

overlay = Path(overlay_dir)
lines.append("")
lines.append((overlay / "configs/common-pure.config").read_text(encoding="utf-8"))

if has_usb == "1":
    lines.append("")
    lines.append((overlay / "configs/usb-storage.config").read_text(encoding="utf-8"))
else:
    lines.append("")
    lines.append("# Disable USB & storage for pure router")
    for pkg in (
        "kmod-usb-core", "kmod-usb2", "kmod-usb3", "kmod-usb-xhci-hcd",
        "kmod-usb-xhci-mtk", "kmod-usb-storage", "kmod-usb-storage-uas",
        "kmod-usb-ledtrig-usbport", "kmod-regulator-userspace-consumer",
        "kmod-fs-vfat", "kmod-fs-exfat", "kmod-fs-ext4", "kmod-fs-ntfs3",
        "block-mount", "mount-utils", "usbutils", "e2fsprogs",
    ):
        lines.append(f"# CONFIG_PACKAGE_{pkg} is not set")

if has_wifi == "1":
    lines.append("")
    lines.append((overlay / "configs/wifi-mt7916.config").read_text(encoding="utf-8"))
else:
    lines.append("")
    lines.append("# Disable wireless stack for wired ONT")
    for pkg in (
        "kmod-mt7915e", "kmod-mt7916-firmware",
        "airoha-en7581-mt7916-npu-firmware",
        "kmod-cfg80211", "kmod-mac80211", "wpad-openssl",
        "hostapd-openssl", "wireless-regdb", "iw", "iwinfo",
    ):
        lines.append(f"# CONFIG_PACKAGE_{pkg} is not set")
    if target_prefix == "airoha_an7581":
        lines.append("CONFIG_PACKAGE_airoha-en7581-npu-firmware=y")
    else:
        lines.append("CONFIG_PACKAGE_airoha-an7583-npu-firmware=y")

if is_pon == "1":
    lines.append("")
    lines.append("# Enable PON LuCI & stack for ONT builds")
    for pkg in (
        "luci-app-pon", "luci-i18n-pon-zh-cn",
        "kmod-airoha-pon-frontend", "kmod-airoha-xpon",
        "airoha-ponctl", "airoha-pond", "airoha-pon-debug",
    ):
        lines.append(f"CONFIG_PACKAGE_{pkg}=y")
    lines.append("")
    lines.append("# Core prebuilt Rust toolchain for pon_userspace (immortalwrt/packages removed lang/rust)")
    lines.append("CONFIG_DEVEL=y")
    lines.append("CONFIG_RUST_TOOLCHAINOPTS=y")
    lines.append("CONFIG_RUST_TOOLCHAIN_PREBUILT=y")
    lines.append("# CONFIG_KERNEL_RUST is not set")
    lines.append("# CONFIG_BUILD_BINDGEN is not set")
    lines.append("# CONFIG_USE_CBINDGEN is not set")
    lines.append("# CONFIG_USE_CORROSION is not set")
else:
    lines.append("")
    lines.append("# Disable PON stack for pure router")
    for pkg in (
        "kmod-airoha-xpon", "kmod-airoha-pon-frontend",
        "kmod-airoha-paged-bosa", "kmod-airoha-en7572",
        "airoha-ponctl", "airoha-pond", "airoha-pon-debug",
        "luci-app-pon", "luci-i18n-pon-zh-cn",
    ):
        lines.append(f"# CONFIG_PACKAGE_{pkg} is not set")

Path(".config").write_text("\n".join(lines) + "\n", encoding="utf-8")
PYEOF

if [ "$TARGET_PREFIX" = "airoha_an7583" ] && [ -f "target/linux/airoha/an7583/config-6.18" ]; then
    if ! grep -q "CONFIG_NET_AIROHA_SOC_WED" target/linux/airoha/an7583/config-6.18; then
        echo "# CONFIG_NET_AIROHA_SOC_WED is not set" >> target/linux/airoha/an7583/config-6.18
    fi
    if ! grep -q "CONFIG_NET_MEDIATEK_WED_COMMON" target/linux/airoha/an7583/config-6.18; then
        echo "# CONFIG_NET_MEDIATEK_WED_COMMON is not set" >> target/linux/airoha/an7583/config-6.18
    fi
fi

make defconfig

# 8. 硬断言校验
echo "--> Verifying generated .config assertions..."
grep -q '^CONFIG_KERNEL_DEBUG_INFO_BTF=y$' .config
grep -q '^CONFIG_PACKAGE_luci-theme-argon=y$' .config
grep -q '^CONFIG_PACKAGE_luci-app-airoha-npu=y$' .config
! grep -q '^CONFIG_PACKAGE_honk=y$' .config
! grep -q '^CONFIG_PACKAGE_tailscale=y$' .config
! grep -q '^CONFIG_PACKAGE_rtp2httpd=y$' .config
! grep -q '^CONFIG_PACKAGE_luci-theme-maofan=y$' .config

if [ "$IS_PON" = "0" ]; then
    ! grep -q '^CONFIG_PACKAGE_kmod-airoha-xpon=y$' .config
    ! grep -q '^CONFIG_PACKAGE_kmod-airoha-pon-frontend=y$' .config
    ! grep -q '^CONFIG_PACKAGE_kmod-airoha-en7572=y$' .config
    ! grep -q '^CONFIG_PACKAGE_kmod-airoha-paged-bosa=y$' .config
    ! grep -q '^CONFIG_PACKAGE_airoha-ponctl=y$' .config
    ! grep -q '^CONFIG_PACKAGE_airoha-pond=y$' .config
    ! grep -q '^CONFIG_PACKAGE_luci-app-pon=y$' .config
else
    grep -q '^CONFIG_PACKAGE_luci-app-pon=y$' .config
    grep -q '^CONFIG_PACKAGE_luci-i18n-pon-zh-cn=y$' .config
    grep -q '^CONFIG_PACKAGE_kmod-airoha-xpon=y$' .config
    grep -q '^CONFIG_PACKAGE_airoha-pond=y$' .config
    grep -q '^CONFIG_PACKAGE_airoha-ponctl=y$' .config
    grep -q '^CONFIG_PACKAGE_airoha-pon-debug=y$' .config
    grep -q '^CONFIG_RUST_TOOLCHAIN_PREBUILT=y$' .config
fi
case "$VARIANT" in
    hg5585f-ct-*)
        grep -qE '^CONFIG_PACKAGE_kmod-phy-maxlinear=[ym]$' .config
        ;;
    xg-040g-md-*|xg-040g-mf-*)
        grep -qE '^CONFIG_PACKAGE_kmod-phy-airoha-en8811h=[ym]$' .config
        ;;
esac
if [ "$HAS_USB" = "0" ]; then
    ! grep -q '^CONFIG_PACKAGE_kmod-usb3=y$' .config
    ! grep -q '^CONFIG_PACKAGE_kmod-usb-storage=y$' .config
else
    grep -q '^CONFIG_PACKAGE_kmod-usb3=y$' .config
    grep -q '^CONFIG_PACKAGE_kmod-usb-storage=y$' .config
fi
if [ "$HAS_WIFI" = "0" ]; then
    ! grep -q '^CONFIG_PACKAGE_kmod-mt7915e=y$' .config
    ! grep -q '^CONFIG_PACKAGE_kmod-mac80211=y$' .config
    ! grep -q '^CONFIG_PACKAGE_wpad-openssl=y$' .config
else
    grep -q '^CONFIG_PACKAGE_kmod-mt7915e=y$' .config
    grep -q '^CONFIG_PACKAGE_wpad-openssl=y$' .config
fi

echo "=== [Pure PonWrt] Variant $VARIANT prepared successfully ==="
