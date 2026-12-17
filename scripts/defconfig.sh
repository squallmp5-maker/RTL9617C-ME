#!/usr/bin/env bash
# Run make defconfig once, then verify target/subtarget/profile selection
# and that key RTL9617C packages survived defconfig.
set -euo pipefail

SRC="${1:-$(pwd)}"
cd "$SRC"

make defconfig

grep -q '^CONFIG_TARGET_rtl9617c=y' .config || {
  echo "::error::目标平台未选中 CONFIG_TARGET_rtl9617c"; exit 1; }
grep -q '^CONFIG_TARGET_rtl9617c_generic=y' .config || {
  echo "::error::Subtarget 未选中 CONFIG_TARGET_rtl9617c_generic"; exit 1; }

N=$(grep -c '^CONFIG_TARGET_rtl9617c_generic_DEVICE_.*=y' .config || true)
if [ "$N" -ne 1 ]; then
  echo "::error::应只选中 1 个机型，实际 $N 个"
  grep '^CONFIG_TARGET_rtl9617c_generic_DEVICE_' .config || true
  exit 1
fi
SELECTED=$(grep '^CONFIG_TARGET_rtl9617c_generic_DEVICE_.*=y' .config | head -1)
echo "配置校验通过: ${SELECTED}"

# 若传入期望机型（第二参数），确认与 defconfig 结果一致
EXPECTED="${2:-}"
if [ -n "$EXPECTED" ]; then
  grep -q "^CONFIG_TARGET_rtl9617c_generic_DEVICE_${EXPECTED}=y$" .config || {
    echo "::error::机型不匹配：期望 ${EXPECTED}，实际 ${SELECTED}"; exit 1; }
  echo "机型一致性校验通过: ${EXPECTED}"
fi

# 简体中文
grep -q "^CONFIG_LUCI_LANG_zh_Hans=y" .config || \
  echo "::warning::简体中文语言未启用（缺少 CONFIG_LUCI_LANG_zh_Hans=y）"

# RTL9617C 专属界面 + FXS 底层依赖
for p in luci-app-rtl9617c-pe luci-app-rtl9617c-pon luci-app-rtl9617c-fxs \
         kmod-rtl9617c-fxs rtl9617c-fxs-tools kmod-sound-core; do
  grep -q "^CONFIG_PACKAGE_${p}=y" .config || \
    echo "::warning::${p} 未在最终 .config 中启用（依赖不满足或 feed 未索引）"
done

# QoS v2 + DPI
grep -q '^CONFIG_PACKAGE_luci-app-rtl9617c-qos-v2=y' .config || \
  echo "::warning::luci-app-rtl9617c-qos-v2 未启用"
grep -q '^CONFIG_PACKAGE_luci-app-rtl9617c-qos-v2_WITH_DPI=y' .config || \
  echo "::warning::QoS DPI 引擎未启用"

# PassWall Xray
grep -q '^CONFIG_PACKAGE_luci-app-passwall_INCLUDE_Xray=y' .config && \
  echo "PassWall 内置 Xray 校验通过" || \
  echo "::warning::PassWall INCLUDE_Xray 未启用"

# 代理核心不应被编入（控制体积）
for s in SingBox Shadowsocks_Rust_Client V2ray_Plugin SmartDNS Haproxy; do
  if grep -q "^CONFIG_PACKAGE_luci-app-passwall_INCLUDE_${s}=y" .config; then
    echo "::warning::PassWall 核心 ${s} 被意外选中，固件体积将增大"
  fi
done

echo "defconfig 校验完成"
