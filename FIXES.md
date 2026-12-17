# 修复集合清单（Sources & Fixes）

本文件记录"集合所有人的修复"的具体构成。整合基线为 `crysister/rtl9617c-immortalwrt`（Linux 6.18 LTS，`master`），该主线本身已持续吸收 `lyq1996/rtl9617c-openwrt` 与社区 PR 的修复。下表按主题列出关键修复、来源仓库与上游 commit，便于追溯与验证。

> 追溯方式：打开对应 commit 链接查看提交说明与实测数据。所有"上游 commit"均已进入基线主线，随每次编译自动纳入，无需手动打补丁。

## 1. PT1500-H10 精确适配

| 修复/特性 | 来源 | 上游 commit | 作用 |
|---|---|---|---|
| PT1500-H10 2.5G 板级定义与 FIT 镜像 | crysister/rtl9617c-immortalwrt | 主线 `target/linux/rtl9617c/image/Makefile` | 1×2.5G + 3×GE，10G PON，Native ARM64 FXS（Le964x） |
| GPHY 初始化对齐 OEM（ocp_timeout 0x1f→0xff、补 32 条 SRAM patch + 61 条 MCU 电压 patch、OTP 校准顺序） | crysister（源自 lyq1996 实测） | `53eec620` | 修复 lan3/lan4 掉线、灯不亮；PT1500/PT1570 共用 |
| 时区 CST-8 / NTP（阿里+谷歌）编译期固化 | luxinxin0378-create/rtl9617c-youhua | 该仓库 `scripts/diy-part2.sh` | 中文时区，且不与首次开机的面板灯生成冲突 |
| 默认 SSID 按机型命名 + 国家码 CN 编译期固化 | luxinxin0378-create/rtl9617c-youhua | 该仓库 `configs/ucode/mac80211.uc` | 无开机脚本，PT1500-H10_2.4G/_5G |

## 2. 网络性能与稳定性（NI / FE / VLAN / 计数器）

| 修复/特性 | 来源 | 上游 commit | 作用 |
|---|---|---|---|
| NI 启用 IPv6 L4 RX 校验卸载 | crysister | `404184fb` | IPv6 单流 RX 149.5→203.3 MiB/s（+36%），已实机验证 |
| 修复本地 TX 吞吐、VLAN 卸载、P6/GE MIB 计数器 | crysister | `cd9a4680` | 修复 ~335–385 Mbps 低吞吐、256/512 TiB 计数跳变、误报 VLAN 错误 |
| 拆分 NI RX 丢包计数 + packet-steering 检查（同步 openwrt PR #41） | crysister | `d492fc45` | 按原因拆分丢包计数；RSS 需同时开启 flow_offloading 与 hw |
| flowtable / FE 记账与删除 / PON 重试修复（同步 openwrt PR #40） | crysister | `f636d11f` | egress encap 顺序、邻居变化拆流、PON AES/PDC 写失败重试 |
| WDS AP_VLAN 硬件流表回退到软件转发 | ynby233（经 crysister PR #16 合并） | `07426449` / `de717aa6` / `54ae3720` | 修复 WDS AP_VLAN 建口失败（-ENODEV/-EPERM） |
| FE/WiFi 对不支持设备返回 -EOPNOTSUPP | crysister | `54ae3720` | 统一白名单契约，让流表正常回退软件 hook |

## 3. PON / 光模块 / 存储

| 修复/特性 | 来源 | 上游 commit | 作用 |
|---|---|---|---|
| Winbond W25N04KVZEIR 坏块上限与 plane 数修正 | crysister | `3dad6d41` | 按数据手册修正（max bad 40→80，planes 2→1），支持 512MiB 硬改 |
| XGTC OMCC AES 模式更新重试、EPON PDC 表写失败后持续刷新 | crysister（同步 openwrt PR #40） | `f636d11f` | 提升 PON 注册稳定性 |
| FIT/UBI sysupgrade EBUSY 重试与 stage2 清理 | crysister | 主线补丁 | 安全升级，避免升级变砖 |

## 4. Wi-Fi（mac80211 / rtw89 / WFO）

| 修复/特性 | 来源 | 上游 commit | 作用 |
|---|---|---|---|
| mac80211 同步 r16..r21（含 AP_VLAN 跨 VLAN 单播帧泄漏修复） | crysister（同步 lyq1996） | `29e71a3e` | 修复同 BSS 不同 VLAN 之间帧泄漏的安全问题 |
| rtw89 删除无用 RFE50 eFEM 覆盖 | Aspiriniii / crysister | `51eeb89b` | TYFCA1 双射频已在 DTS 覆盖为 RFE 54，移除死代码 |
| rtw89 WFO PS 缓冲 / CAM / macid 拆除修复 | lyq1996 / crysister | `2457c865` | 修复 5G AP 省电帧饥饿与 CAM/macid 状态泄漏（60/100 次循环 0 失败） |
| 5G 共享晶振（shared-XTAL）配置对齐原厂 | Aspiriniii / crysister | `afb7b30a` | 保留出厂 XCAP，匹配原厂 CFO 跟踪 |
| AP 固件 0.27.112（RTL8852CE / RTL8192XBE） | crysister / OpenONU | 主线 `package/firmware/rtw89-ap-firmware` | 稳定版 AP 固件 |

## 5. 编译系统修复（保障能编过）

| 修复/特性 | 来源 | 上游 commit / 脚本 | 作用 |
|---|---|---|---|
| Rust Makefile `download-ci-llvm=true→false` | luxinxin0378-create / OpenONU | `scripts/diy-part1.sh` | 避免已清理的 CI 产物 404 导致编译失败 |
| defconfig 后机型唯一性 + 关键包校验 | luxinxin0378-create | `scripts/defconfig.sh` | 防止刷错机型、漏编 RTL9617C 专属包 |
| 缓存按"源码 commit + 机型 + 配置 hash"分键 | luxinxin0378-create | `.github/workflows/build.yml` | 配置变化自动失效缓存，避免沿用旧目标文件 |

## 6. 功能插件（本仓库 config 启用）

- **RTL9617C 专属**：PON/ONU 管理、PE 协处理器看板、智能硬件流控 v2（含 DPI）、FXS 电话界面 —— 来源 `crysister/rtl9617c-packages`。
- **代理界面**：PassWall + OpenClash（仅 LuCI 界面；体积考虑，代理核心不编入，刷机后自行下载；PassWall 内置 Xray 核心）。
- **实用插件**：DDNS-Go、ddnsto、QModem、Argon 主题、autocore（概览页 CPU 频率/温度）、htop。

---

### 说明

- 上述"上游 commit"为撰写时的最新修复；因基线工作流每次拉取 `master` 最新提交，后续新增修复会自动进入，无需改本仓库。
- 若某个修复的上游 commit 后来被 revert 或替换，以基线主线当前状态为准。
- 本清单由调研 `crysister`、`lyq1996`、`OpenONU`、`luxinxin0378-create`、`Q3Qiii` 等仓库的提交历史整理而成， accuracy 以链接内容为准。
