# RTL9617C-ME — 全机型固件整合编译仓库（Realtek RTL9617C / Taurus）

> 覆盖 **全部 10 款 RTL9617C 机型**（友华 PT1500/PT1570 系列 + 天邑 TYFZA1/TYFCA1 系列）。
>
> 基线：**ImmortalWrt / Linux 6.18 LTS（稳定优先）**。本仓库**不存放源码**，仅存放配置、脚本、补丁与编译流程，通过 GitHub Actions 云端一键编译。

---

## 1. 支持的全部机型（10 款）

| 品牌 | 机型 | Profile | 网口 / 光口 | 无线 | 电话/FTTR |
|---|---|---|---|---|---|
| 友华 | PT1500-H10 2.5G | `youhua_pt1500_h10_2p5g` | 1×2.5G + 3×GE, 10G PON | — | FXS 电话口 |
| 友华 | PT1500-H01 2.5G | `youhua_pt1500_h01_2p5g` | 1×2.5G + 3×GE, 10G PON | — | — |
| 友华 | PT1570-H10-CU 2.5G | `youhua_pt1570_h10_cu_2p5g` | 1×2.5G + 3×GE, 10G PON | WiFi6 (WFO) | FXS 电话口 |
| 友华 | PT1570-H10-CT 2.5G | `youhua_pt1570_h10_ct_2p5g` | 1×2.5G + 3×GE, 10G PON | WiFi6 (共享 LED) | FXS 电话口 |
| 友华 | PT1570-R10 4GE | `youhua_pt1570_r10_4ge` | 4×GE, 10G PON | WiFi6 (WFO) | — |
| 天邑 | TYFCA1 2.5G | `tianyi_tyfca1_2p5g` | 1×2.5G + 3×GE, GPON/EPON | WiFi6 (WFO) | — |
| 天邑 | TYFZA1 2.5G (FPGA) | `tianyi_tyfza1_2p5g` | 1×2.5G + 3×GE, 10G PON | WiFi6 (WFO) | FXS + FTTR FPGA |
| 天邑 | TYFZA1 4GE (FPGA) | `tianyi_tyfza1_4ge` | 4×GE, 10G PON | WiFi6 (WFO) | FXS + FTTR FPGA |
| 天邑 | TYFZA1 2.5G (ASIC) | `tianyi_tyfza1_2p5g_asic` | 1×2.5G + 3×GE, 10G PON | WiFi6 (WFO) | FXS + FTTR ASIC |
| 天邑 | TYFZA1 4GE (ASIC) | `tianyi_tyfza1_4ge_asic` | 4×GE, 10G PON | WiFi6 (WFO) | FXS + FTTR ASIC |

> 各机型的驱动包（FXS / WiFi / FTTR）由主线 `image/Makefile` 的 `DEVICE_PACKAGES` 自动加入，本仓库 config 只锁定机型与 SSID。

---

## 2. "集合所有人的修复"是如何实现的

RTL9617C 是近几个月才兴起的新平台，修复分散在多个仓库、且内核版本不同（6.18 vs 7.4），无法物理合并成一个源码树。本仓库的取舍：

1. **基线选稳定线**：`crysister/rtl9617c-immortalwrt`（Linux 6.18 LTS）是当前针对这些机型修复最深、更新最勤的主线，它**持续同步** `lyq1996/rtl9617c-openwrt` 的改动并合并社区 PR（如 WDS AP_VLAN 的 PR #16）。由于本仓库每次编译都拉取该主线的**最新 master**，所有这些已合并的社区修复会**自动纳入**——这就是"集合大多数人修复"的核心机制。
2. **未合并的独立修复作为可选补丁**：对于尚未进入主线、但自包含、风险可控的第三方修复（如 sggc 的 PR #18 光模块温度 hwmon），收录在 `patches/optional/`，默认关闭，可在 Run workflow 时勾选 `apply_optional_patches=true` 启用。详见 [`FIXES.md`](FIXES.md)。
3. **不强行合并新内核线的改动**：`OpenONU/OpenONU`（Linux 7.4-rc6）虽功能最全，但内核为 rc 测试版、与 6.18 不兼容，强行移植会引入编译与稳定性风险，与"最少 bug"目标冲突，故不作为基线。

一份完整的来源与修复清单见 [`FIXES.md`](FIXES.md)。

---

## 3. 源码与 feed 来源

| 组件 | 仓库 | 引用 | 说明 |
|---|---|---|---|
| 主源码 | [`crysister/rtl9617c-immortalwrt`](https://github.com/crysister/rtl9617c-immortalwrt) | `master` | Linux 6.18 LTS，全机型支持 + 驱动修复 |
| LuCI 插件源 | [`crysister/rtl9617c-packages`](https://github.com/crysister/rtl9617c-packages) | `main` | PON / PE / QoS v2 / FXS 专属界面 |
| 可选组件 | [`crysister/rtl9617c-toys`](https://github.com/crysister/rtl9617c-toys) | `main` | 社区 LuCI 小组件 |
| 救砖工具 | [`lyq1996/rtl9617c-uboot`](https://github.com/lyq1996/rtl9617c-uboot) · [`rtl9617c-factory`](https://github.com/lyq1996/rtl9617c-factory) | — | Web 恢复 U-Boot / Factory 镜像 |

---

## 4. 如何编译

1. 打开本仓库 **Actions** → 左侧选 **Build RTL9617C All Devices**。
2. 点 **Run workflow**，参数：
   - `device`：选 `all` 一次编全部 10 款，或选单个机型（如 `pt1570-r10`、`tyfza1-4ge`）。
   - `ignore_cache`：默认 `false`；全量重编选 `true`。
   - `upload_release`：默认 `true`，产物发到 Release。
   - `apply_optional_patches`：默认 `false`；设为 `true` 则应用 `patches/optional/` 里的可选补丁。
3. 运行结束后到 **Releases** 或本次 Actions 的 Artifacts 下载对应机型固件。10 款机型用 matrix 并行编译，总时长接近单款（约 1 小时首次，缓存命中 10–20 分钟）。

固件命名：`...-<机型>-squashfs-sysupgrade.itb`（每个 Release 标注了机型、profile、上游 commit）。

---

## 5. 目录结构

```
.
├── .github/workflows/build.yml        # 全机型 matrix 云编译主流程
├── configs/
│   ├── common.config                  # 通用配置（中文、RTL9617C 套件、插件、时区）
│   ├── <profile>.config               # 10 个机型各自的 profile 锁定
│   ├── ucode/mac80211.uc              # 默认 SSID + 国家码 CN（编译期固化）
│   └── static/etc/config/luci         # 默认语言/主题固化
├── scripts/
│   ├── prepare-config.sh              # 拼接 .config + 应用补丁
│   ├── defconfig.sh                   # defconfig + 机型校验
│   ├── diy-part1.sh                   # 拉取可选插件 + rust 修复
│   └── diy-part2.sh                   # 时区/NTP/版本固化
├── patches/
│   └── optional/                      # 可选补丁（默认关闭，如 PR#18 光模块温度）
├── FIXES.md                           # 修复来源与清单
└── README.md
```

---

## 6. 本地编译（可选）

```bash
git clone -b master --depth=1 https://github.com/crysister/rtl9617c-immortalwrt.git openwrt
cd openwrt
./scripts/feeds update -a && ./scripts/feeds install -a
bash ../RTL9617C/scripts/prepare-config.sh youhua_pt1570_r10_4ge
bash ../RTL9617C/scripts/defconfig.sh "$PWD" youhua_pt1570_r10_4ge
make download -j8 && make -j"$(nproc)"
```

依赖安装见主线 README；另需 Clang/LLVM/LLD（编译 PE 固件）与 Rust `aarch64-unknown-linux-musl` target。

---

## 7. 刷机前必读（重要）

- **第三方固件有变砖风险**。刷机前**务必备份原厂 `/dev/mtd*` 分区**，尤其光模块校准分区（`bosa` / `ri` / `factory` / `reservearea`）。丢失校准数据会导致光模块无法注册。
- 用 `sysupgrade -T <image.itb>` 先校验镜像；开机后执行 `cat /tmp/sysinfo/board_name`，确认与机型 profile 一致再升级。
- **PT1500-H10（带电话口）与 H01（无电话口）固件不通用；PT1500 与 PT1570 不通用；TYFZA1 FPGA 与 ASIC 不通用**。切勿交叉刷写。
- 备好救砖手段：带 Web 恢复页的 U-Boot + Factory 镜像工具。

---

## 8. 致谢与许可

修复来自 `crysister`、`lyq1996`、`sggc`、`Aspiriniii`、`ynby233`、`luxinxin0378-create`、`Q3Qiii`、`OpenONU` 等社区开发者，详见 [`FIXES.md`](FIXES.md)。源码遵循 **GPL-2.0**。本仓库仅做配置整合与编译自动化。
