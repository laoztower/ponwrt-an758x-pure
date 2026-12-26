# Pure PonWrt AN758x 云编译仓库

基于 [wuziwei/ponwrt-AN7581](https://github.com/wuziwei/ponwrt-AN7581)（已 rebase 到 `pbs05/ponwrt` Linux 6.18.67，含完整 98K NPU、WED v1、L1/L2 SER 自愈、PPE、`eth0` RXCSUM 与 XG-PON O5 / RX MBI / 硬件组播门控修复补丁）构建的 4 机型 × 2 变体（共 8 份）纯净版固件。

## 固件变体

| 变体 | 机型 | 角色 | 默认 IP | 密码 | 核心特性 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `hg5585f-cu-pon` | 烽火 HG5585F-CU | 光猫版 | `192.168.1.1` | `password` | AN7581 平台；完整 PON + Wi-Fi 6 (98K NPU) + USB 3.0/2.0 存储 |
| `hg5585f-cu-router` | 烽火 HG5585F-CU | 纯路由器 | `192.168.6.1` | `password` | AN7581 平台；`lan1` 为 WAN，`lan2-4` 为 LAN；保留 Wi-Fi 6，移除 PON 与 USB |
| `hg5585f-ct-pon` | 烽火 HG5585F-CT | 光猫版 | `192.168.1.1` | `password` | AN7581 平台；完整 PON + 2.5G GPY211 + Wi-Fi 6 (98K NPU) + USB 存储 |
| `hg5585f-ct-router` | 烽火 HG5585F-CT | 纯路由器 | `192.168.6.1` | `password` | AN7581 平台；`lan1` (2.5G) 为 WAN，`lan2-4` (千兆) 为 LAN；保留 Wi-Fi 6，移除 PON 与 USB |
| `xg-040g-md-pon` | 诺基亚 XG-040G-MD | 光猫版 | `192.168.1.1` | `password` | AN7581 平台；完整 PON + 2.5G EN8811H + USB 3.0/2.0 存储；彻底移除无线 |
| `xg-040g-md-router` | 诺基亚 XG-040G-MD | 纯路由器 | `192.168.6.1` | `password` | AN7581 平台；`lan1` (2.5G) 为 WAN，`lan2-4` (千兆) 为 LAN；彻底移除无线、PON 与 USB |
| `xg-040g-mf-pon` | 诺基亚 XG-040G-MF | 光猫版 | `192.168.1.1` | `password` | AN7583 平台；完整 PON + 2.5G EN8811H + USB 3.0/2.0 存储；彻底移除无线 |
| `xg-040g-mf-router` | 诺基亚 XG-040G-MF | 纯路由器 | `192.168.6.1` | `password` | AN7583 平台；`lan1` (2.5G) 为 WAN，`lan2-4` (千兆) 为 LAN；彻底移除无线、PON 与 USB |

## 共同纯净规范

- **主题**：`luci-theme-argon`（简体中文 + HTTPS 443）
- **保留组件**：`luci-app-airoha-npu` v1.4.0（含中文界面）、内核 `eBPF / BTF`、OpenWrt 基础架构及后续安装软件所需常用底层模块
- **剔除组件**：移除一切多余第三方软件与非必要主题（含 `luci-app-iptv`）
