# 修复集合清单（Sources & Fixes）

本文件记录"集合所有人的修复"的构成。整合基线为 `crysister/rtl9617c-immortalwrt`（Linux 6.18 LTS，`master`），该主线持续吸收 `lyq1996/rtl9617c-openwrt` 与社区 PR 的修复。**本仓库每次编译拉取主线最新提交，下表中已合并的修复会自动纳入，无需手动操作。**

> "上游 commit"为撰写时的最新状态；若某修复后被 revert，以主线当前状态为准。

## A. 已合并进主线、随编译自动纳入的修复

### A1. PT1500 / PT1570 适配
| 修复/特性 | 来源 | 上游 commit | 作用 |
|---|---|---|---|
| 5 款友华机型板级定义 + FIT 镜像 | crysister | 主线 `image/Makefile` | PT1500-H10/H01、PT1570-H10-CU/CT、PT1570-R10 |
| GPHY 初始化对齐 OEM（ocp_timeout 0x1f→0xff、32 条 SRAM + 61 条电压 patch、OTP 校准顺序） | crysister / lyq1996 实测 | `53eec620` | 修复 lan3/lan4 掉线、灯不亮 |
| 5 款天邑机型（TYFZA1 FPGA/ASIC、TYFCA1）板级与 FTTR | crysister | 主线 `image/Makefile` | FXS + Pango FPGA / UMM ASIC FTTR |
| TYFCA1 WiFi FEM 供电 + 5G 共享晶振 + RFE50 清理 | Aspiriniii / crysister | `14c558ad` / `afb7b30a` / `51eeb89b` | 修复 30–43 dB 衰减、CFO 跟踪异常 |

### A2. 网络性能与稳定性（NI / FE / VLAN / 流表）
| 修复/特性 | 来源 | 上游 commit | 作用 |
|---|---|---|---|
| NI IPv6 L4 RX 校验卸载 | crysister | `404184fb` | IPv6 单流 RX +36%（149.5→203.3 MiB/s），实机验证 |
| TX 吞吐 / VLAN 卸载 / P6-GE MIB 计数器修复 | crysister | `cd9a4680` | 修复低吞吐、256/512 TiB 计数跳变、误报 VLAN 错误 |
| 拆分 RX 丢包计数 + packet-steering（同步 PR #41） | crysister | `d492fc45` | 按原因拆分丢包计数 |
| flowtable / FE 记账删除 / PON 重试（同步 PR #40） | crysister | `f636d11f` | egress encap 顺序、邻居变化拆流、OMCC AES/PDC 重试 |
| WDS AP_VLAN 流表回退软件转发（社区 PR #16） | ynby233 → crysister | `07426449` / `54ae3720` | 修复 WDS AP_VLAN 建口失败 |

### A3. Wi-Fi（mac80211 / rtw89 / WFO）
| 修复/特性 | 来源 | 上游 commit | 作用 |
|---|---|---|---|
| mac80211 同步 r16..r21（含 AP_VLAN 跨 VLAN 帧泄漏安全修复） | crysister ← lyq1996 | `29e71a3e` | 修复同 BSS 不同 VLAN 间帧泄漏 |
| rtw89 WFO PS 缓冲 / CAM / macid 拆除修复 | lyq1996 → crysister | `2457c865` | 修复省电帧饥饿与状态泄漏（60/100 次循环 0 失败） |
| AP 固件 0.27.112（RTL8852CE / RTL8192XBE） | crysister | 主线 firmware 包 | 稳定版 AP 固件 |

### A4. PON / 光模块 / 存储 / 升级
| 修复/特性 | 来源 | 上游 commit | 作用 |
|---|---|---|---|
| Winbond W25N04KV 坏块上限与 plane 数修正 | crysister | `3dad6d41` | 支持 512 MiB 硬改 NAND |
| FIT/UBI sysupgrade EBUSY 重试 + stage2 清理 | crysister | 主线补丁 | 安全升级 |
| Rust `download-ci-llvm` 修复 | 社区 / OpenONU | `scripts/diy-part1.sh` | 避免 CI 产物 404 导致编译失败 |

### A5. 机型适配固化（本仓库编译期处理，来源社区模板）
| 特性 | 来源 | 本仓库实现 |
|---|---|---|
| 默认 SSID 按机型命名 + 国家码 CN | luxinxin0378-create/rtl9617c-youhua | `configs/ucode/mac80211.uc` + `diy-part2.sh` |
| 时区 CST-8 / NTP 阿里+谷歌 | luxinxin0378-create/rtl9617c-youhua | `diy-part2.sh`（编译期固化，不影响面板灯生成） |
| 中文界面 + Argon 主题 | 社区 | `configs/static/etc/config/luci` + `LUCI_LANG_zh_Hans` |

### A6. 本仓库新增的组网功能（编译时编入，非上游修复）

| 功能 | 来源 | 本仓库实现 | 说明 |
|---|---|---|---|
| **WireGuard VPN** | ImmortalWrt 官方包 | `configs/common.config`：`kmod-wireguard` + `wireguard-tools` + `luci-proto-wireguard` | 内核模块 + `wg` 命令行 + LuCI 界面（网络→接口→添加 WireGuard）。因定制内核 vermagic 不匹配，无法刷机后 opkg 补装，故编译时编入 |
| **EasyTier 去中心化组网** | [`kenzok8/small-package`](https://github.com/kenzok8/small-package) | `scripts/diy-part1.sh` 选择性拉取核心包 + LuCI 界面；`common.config` 启用 `easytier` + `luci-app-easytier` | 纯用户态 Rust 预编译二进制（aarch64），依赖 `kmod-tun`（已启用）；LuCI 菜单「VPN → EasyTier」。默认版本 2.7.0 |

> 这两项是**功能新增**而非 bug 修复，但按用户要求一并记录，便于追溯"固件里有什么、来自哪里"。由于每次编译都从这些来源拉取，后续版本更新会自动纳入。

## B. 可选补丁（默认关闭，按需启用）

| 补丁 | 来源 | 状态 | 作用 |
|---|---|---|---|
| `001-bosa-hwmon-temperature.patch` | sggc 的 PR #18（crysister/rtl9617c-immortalwrt） | **未合并**（截至整合时），单文件 +60 行，自包含 | 通过标准 hwmon 暴露光模块温度（SFF-8472 A2h 96..97），供 lm-sensors / LuCI / collectd 读取 |

> 启用方法：Run workflow 时把 `apply_optional_patches` 设为 `true`。补丁若因上游已合并或内核不匹配而应用失败，会自动跳过并告警，不影响主体固件。**因未进入主线、未经主线完整回归，默认不启用以保持"最少 bug"。**

## C. 未纳入的改动及原因（透明说明）

| 来源 | 改动 | 不纳入原因 |
|---|---|---|
| OpenONU/OpenONU | DAE / Tailscale / FullCone / QoS v2 / FTTR 等，Linux 7.4-rc6 内核 | 内核版本不同（7.4-rc6 vs 6.18 LTS），移植会引入编译/稳定性风险，与稳定优先冲突 |
| lyq1996/rtl9617c-openwrt refactor 分支 | 上游源头改动 | 大部分已被 crysister 主线同步吸收；该分支自述 NOT FOR DAILY USE |
| wuziwei/ponwrt-AN7581 | Airoha AN7581 平台的固件与修复 | 不同芯片平台（AN7581 vs RTL9617C），仓库无 RTL9617C 内容，驱动/补丁不兼容 |
| Docker / dockerd | 容器引擎 | 内核缺 namespace/cgroup/memcg/veth 等隔离支持；设备仅 512 MB RAM；squashfs 只读且闪存不足，不可行 |

## D. 主要贡献仓库

- [`crysister/rtl9617c-immortalwrt`](https://github.com/crysister/rtl9617c-immortalwrt) — 稳定基线（6.18 LTS）
- [`lyq1996/rtl9617c-openwrt`](https://github.com/lyq1996/rtl9617c-openwrt) — 上游源头
- [`OpenONU/OpenONU`](https://github.com/OpenONU/OpenONU) — 7.4 集大成（功能参考）
- [`crysister/rtl9617c-packages`](https://github.com/crysister/rtl9617c-packages) / `rtl9617c-toys` — LuCI 插件 feed
- [`luxinxin0378-create/rtl9617c-youhua`](https://github.com/luxinxin0378-create/rtl9617c-youhua) / [`Q3Qiii`](https://github.com/Q3Qiii/Actions-immortalwrt-RTL9617C-Youhua-PT1500-H01) — 编译脚本与机型适配模板
- 个人贡献者：sggc（PR #18）、Aspiriniii、ynby233 等
