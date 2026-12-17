#!/usr/bin/env bash
# Compose .config for one profile, apply optional patches/files, then run defconfig.
# Must be called AFTER feeds update/install.
# Usage: prepare-config.sh <profile>   e.g. youhua_pt1570_r10_4ge
set -euo pipefail

PROFILE="${1:?Usage: prepare-config.sh <profile>}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="${BUILD_DIR:-$ROOT/openwrt}"
COMMON="$ROOT/configs/common.config"
DEVICE="$ROOT/configs/${PROFILE}.config"

[ -f "$COMMON" ] || { echo "缺少 $COMMON" >&2; exit 1; }
[ -f "$DEVICE" ] || { echo "缺少 $DEVICE" >&2; exit 1; }

cat "$COMMON" "$DEVICE" > "$SRC/.config"

# Keep exactly one device profile selected
sed -i '/^CONFIG_TARGET_rtl9617c_generic_DEVICE_.*=/d' "$SRC/.config"
echo "CONFIG_TARGET_rtl9617c_generic_DEVICE_${PROFILE}=y" >> "$SRC/.config"

# ---- 默认补丁（patches/*.patch）：始终应用（当前为空，预留）----
if compgen -G "$ROOT/patches/*.patch" > /dev/null 2>&1; then
  for patch in "$ROOT"/patches/*.patch; do
    echo "应用补丁: $(basename "$patch")"
    (cd "$SRC" && patch -p1 --forward < "$patch") || \
      echo "::warning::补丁 $(basename "$patch") 应用失败或已存在，跳过"
  done
fi

# ---- 可选补丁（patches/optional/*.patch）：仅当 APPLY_OPTIONAL_PATCHES=true 时应用 ----
if [ "${APPLY_OPTIONAL_PATCHES:-false}" = "true" ] && compgen -G "$ROOT/patches/optional/*.patch" > /dev/null 2>&1; then
  for patch in "$ROOT"/patches/optional/*.patch; do
    echo "应用可选补丁: $(basename "$patch")"
    (cd "$SRC" && patch -p1 --forward < "$patch") || \
      echo "::warning::可选补丁 $(basename "$patch") 应用失败（可能上游已合并或与内核不匹配），跳过"
  done
fi

# Copy optional files/ overlay from this repo (if present)
if [ -d "$ROOT/files" ]; then
  mkdir -p "$SRC/files"
  cp -r "$ROOT/files/." "$SRC/files/"
  echo "已复制 files/ 覆盖层"
fi

echo "配置已写入 $SRC/.config (profile=$PROFILE)"
