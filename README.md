# Pure PonWrt AN758x 云编译仓库

基于 [wuziwei/ponwrt-AN7581](https://github.com/wuziwei/ponwrt-AN7581)（包含完整 98K NPU、WED v1、L1/L2 SER 自愈、PPE 与 `eth0` RXCSUM 修复补丁）构建的四合一纯净版固件。

## 固件变体

| 变体 | 机型 | 角色 | 默认 IP | 密码 | 核心特性 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `hg5585f-cu-pon` | 烽火 HG5585F-CU | 光猫版 | `192.168.1.1` | `password` | 保留完整 PON + Wi-Fi 6 (98K NPU) + USB 3.0/2.0 存储 |
| `xg-040g-md-pon` | 诺基亚 XG-040G-MD | 光猫版 | `192.168.1.1` | `password` | 保留完整 PON + 2.5G + USB 3.0/2.0 存储；彻底移除无线 |
| `xg-040g-mf-pon` | 诺基亚 XG-040G-MF | 光猫版 | `192.168.1.1` | `password` | AN7583 平台；完整 PON + 2.5G + USB 3.0/2.0 存储；彻底移除无线 |
| `xg-040g-mf-router` | 诺基亚 XG-040G-MF | 纯路由器 | `192.168.6.1` | `password` | AN7583 平台；`lan1` (2.5G) 为 WAN，`lan2-4` (千兆) 为 LAN；彻底移除无线、PON 与 USB |

## 共同纯净规范

- **主题**：`luci-theme-argon`（简体中文 + HTTPS）
- **保留组件**：`luci-app-airoha-npu`、内核 `eBPF / BTF`、OpenWrt 基础架构及后续安装软件所需常用底层模块
- **剔除组件**：移除一切多余第三方软件与非必要主题
