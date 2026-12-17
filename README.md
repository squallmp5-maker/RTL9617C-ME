# RTL9617C — 友华 PT1500-H10 固件整合编译仓库

> 目标机型：**Youhua PT1500-H10（Realtek RTL9617C / Taurus，2.5G + 3×GE，10G PON，带 FXS 电话口）**
>
> 基线：**ImmortalWrt / Linux 6.18 LTS（稳定优先）** · 源码来自社区主线，本仓库**不存放源码**，仅存放配置、脚本与编译流程，通过 GitHub Actions 云端一键编译。

---

## 1. 这个仓库解决什么问题

RTL9617C（Taurus）是近几个月才兴起的新平台，社区修复分散在多个仓库中，且彼此内核版本不同、无法物理合并。本仓库的取舍是：

- **稳定性优先**：选用 `crysister/rtl9617c-immortalwrt`（Linux 6.18 LTS）作为源码基线。它是目前针对友华机型修复最深、更新最勤的主线，并持续同步 `lyq1996/rtl9617c-openwrt` 的改动与社区 PR。
- **集合所有人的修复**：基线主线已汇聚绝大多数驱动/稳定性修复；本仓库在此基础上，额外固化经过社区验证的机型适配（SSID、国家码、时区/NTP、面板灯、GPHY 修复跟随上游），并把每一处修复的来源、对应上游 commit 记录在 [`FIXES.md`](FIXES.md)。
- **一键编译**：GitHub Actions 云端拉取源码、套用配置、编译并发布到 Releases，无需本地搭建编译环境。

> 关于另一条主线 `OpenONU/OpenONU`（Linux 7.4-rc6）：它功能最全（DAE / Tailscale / FullCone / QoS v2 / FTTR），但内核为 rc 测试版、修复快照停在 2025-12-15。若你更看重新功能与新内核，可改用它，二者无法无冲突合并成一个源码树。

---

## 2. 源码基线（来源）

| 组件 | 仓库 | 分支 / 引用 | 说明 |
|---|---|---|---|
| 主源码 | [`crysister/rtl9617c-immortalwrt`](https://github.com/crysister/rtl9617c-immortalwrt) | `master` | Linux 6.18 LTS，含 PT1500-H10 精确适配与全部驱动修复 |
| LuCI 插件源 | [`crysister/rtl9617c-packages`](https://github.com/crysister/rtl9617c-packages) | `main` | PON / PE / QoS v2 / FXS 等 RTL9617C 专属界面 |
| 可选组件 | [`crysister/rtl9617c-toys`](https://github.com/crysister/rtl9617c-toys) | `main` | 社区 LuCI 小组件 |
| 救砖工具 | [`lyq1996/rtl9617c-uboot`](https://github.com/lyq1996/rtl9617c-uboot) · [`lyq1996/rtl9617c-factory`](https://github.com/lyq1996/rtl9617c-factory) | — | Web 恢复 U-Boot / Factory 镜像生成（刷机出事时救砖用） |

编译工作流每次都从上述上游 `git clone --depth=1` 拉取**最新**提交，因此无需手动同步——上游一有新修复，下次编译自动纳入。

---

## 3. 目录结构

```
.
├── .github/workflows/build.yml        # 云编译主流程（拉取源码→套配置→编译→发布 Release）
├── configs/
│   ├── common.config                  # 通用配置（LuCI 中文、RTL9617C 套件、代理界面、时区/NTP 等）
│   └── youhua_pt1500_h10_2p5g.config  # PT1500-H10 机型锁定
├── scripts/
│   ├── prepare-config.sh              # 拼接 .config，仅保留目标机型，套用 patches/files
│   └── defconfig.sh                   # make defconfig 并校验机型唯一、关键包选中
├── FIXES.md                           # 修复集合清单（来源 + 上游 commit + 作用）
└── README.md                          # 本文件
```

---

## 4. 如何编译

1. 打开本仓库 **Actions** 页，左侧选择 **Build RTL9617C PT1500-H10**。
2. 点 **Run workflow**：
   - `ignore_cache`：默认 `false`（用缓存加速）；想全量重编选 `true`。
   - `upload_release`：默认 `true`（产物发布到 Release）。
3. 运行结束后，到 **Releases** 或本次 Actions 页面底部 Artifacts 下载固件（`.itb`）。

首次全量编译约 1 小时；命中缓存后约 10–20 分钟。

固件产物示例：`immortalwrt-rtl9617c-generic-youhua_pt1500_h10_2p5g-squashfs-sysupgrade.itb`

---

## 5. 本地编译（可选）

```bash
# 1. 拉取基线源码
git clone -b master --depth=1 https://github.com/crysister/rtl9617c-immortalwrt.git openwrt
cd openwrt

# 2. 安装依赖（Debian/Ubuntu）
sudo apt update
sudo apt install -y build-essential clang llvm bc flex bison gawk gettext git \
  libncurses-dev libssl-dev libelf-dev python3 python3-setuptools rsync unzip \
  zstd qemu-utils file wget curl libgnutls28-dev

# 3. 更新并安装 feeds（会拉取 rtl9617c / toys 插件源）
./scripts/feeds update -a && ./scripts/feeds install -a

# 4. 套用本仓库配置（假设本仓库已克隆到 ../RTL9617C）
bash ../RTL9617C/scripts/prepare-config.sh youhua_pt1500_h10_2p5g
bash ../RTL9617C/scripts/defconfig.sh "$PWD"

# 5. 下载源码包并编译
make download -j8
make -j"$(nproc)"
```

---

## 6. 刷机前必读（重要）

- **第三方固件有变砖风险**。刷机前**务必备份原厂 `/dev/mtd*` 分区**，尤其是光模块校准分区（`bosa` / `ri` / `factory` / `reservearea`）。丢失校准数据会导致光模块无法注册。
- 用 `sysupgrade -T <image.itb>` 先校验镜像，再升级。
- 开机后执行 `cat /tmp/sysinfo/board_name`，确认返回 `youhua-pt1500-h10-2p5g` 再刷。
- H10（带 FXS 电话口）与 H01（无电话口）固件不通用；PT1500 与 PT1570 固件不通用，请勿交叉刷写。
- 备好救砖手段：带 Web 恢复页的 U-Boot（`lyq1996/rtl9617c-uboot`）+ Factory 镜像工具。

---

## 7. 致谢与许可

修复与代码来自 `crysister`、`lyq1996`、`luxinxin0378-create`、`Q3Qiii`、`OpenONU` 等社区开发者，详见 [`FIXES.md`](FIXES.md)。源码遵循 **GPL-2.0**。本仓库仅做配置整合与编译自动化。
