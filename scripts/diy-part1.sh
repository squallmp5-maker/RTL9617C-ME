#!/bin/bash
# diy-part1.sh — 拉取可选 LuCI 插件到 package/custom；修正 rust 编译。
# 运行目录：上游源码根目录；时机：feeds install 之后、写入 .config 之前。
set -u

PKG_DIR="package/custom"
mkdir -p "$PKG_DIR"

PLUGINS="
luci-app-passwall|https://github.com/Openwrt-Passwall/openwrt-passwall|main|luci-app-passwall
luci-app-openclash|https://github.com/vernesong/OpenClash|master|luci-app-openclash
"

clone() {
  local url="$1" dir="$2" br="$3"
  if [ -n "$br" ]; then
    git clone --depth 1 -b "$br" "$url" "$dir" >/dev/null 2>&1
  else
    git clone --depth 1 "$url" "$dir" >/dev/null 2>&1
  fi
}

add_plugin() {
  local name="$1" url="$2" br="$3" sub="$4"
  if find package -maxdepth 5 -type d -name "$name" 2>/dev/null | grep -q .; then
    echo "跳过 $name：源码树已存在同名包"; return 0
  fi
  local tmp src=""
  tmp="$(mktemp -d)/src"
  if ! clone "$url" "$tmp" "$br"; then
    echo "::warning::$name 拉取失败，跳过"; return 0
  fi
  if [ -n "$sub" ] && [ -f "$tmp/$sub/Makefile" ]; then
    src="$tmp/$sub"
  elif [ -f "$tmp/$name/Makefile" ]; then
    src="$tmp/$name"
  elif [ -f "$tmp/Makefile" ]; then
    src="$tmp"
  fi
  if [ -z "$src" ]; then
    echo "::warning::$name 未找到 Makefile，跳过"; return 0
  fi
  rm -rf "$PKG_DIR/$name"
  cp -r "$src" "$PKG_DIR/$name"
  echo "✅ $name -> $PKG_DIR/$name"
}

while IFS='|' read -r name url br sub; do
  [ -z "$name" ] && continue
  add_plugin "$name" "$url" "$br" "$sub"
done <<EOF
$PLUGINS
EOF

# ---- EasyTier（来自 kenzok8/small-package，选择性拉取，避免整仓 feed 开销）----
# easytier 为纯用户态 Rust 预编译二进制（aarch64 支持），依赖 kmod-tun（已在 config）。
# 需要核心包 easytier + LuCI 界面 luci-app-easytier；version.mk 供 Makefile 读取版本。
EASYTIER_TMP="$(mktemp -d)/et"
if git clone --depth 1 -b main https://github.com/kenzok8/small-package.git "$EASYTIER_TMP" >/dev/null 2>&1; then
  # 核心包（Makefile 从 EasyTier release 下载 aarch64 预编译二进制）
  for p in easytier easytier-noweb luci-app-easytier; do
    if [ -f "$EASYTIER_TMP/$p/Makefile" ]; then
      rm -rf "$PKG_DIR/$p"
      cp -r "$EASYTIER_TMP/$p" "$PKG_DIR/$p"
      echo "✅ $p -> $PKG_DIR/$p (kenzok8/small-package)"
    else
      echo "::warning::kenzok8 源未找到 $p，跳过"
    fi
  done
  # luci-app-easytier 的 Makefile 会 -include ../version.mk，补齐该依赖
  if [ -f "$EASYTIER_TMP/version.mk" ]; then
    cp -f "$EASYTIER_TMP/version.mk" "$PKG_DIR/version.mk" 2>/dev/null || true
  fi
else
  echo "::warning::kenzok8/small-package 拉取失败，EasyTier 将不可用"
fi

# QModem 整个仓库作为 feed 拉取
QMODEM_DIR="$PKG_DIR/qmodem-feed"
if [ ! -d "$QMODEM_DIR/application/qmodem" ]; then
  rm -rf "$QMODEM_DIR"
  if git clone --depth 1 -b main https://github.com/FUjr/QModem.git "$QMODEM_DIR" >/dev/null 2>&1; then
    echo "✅ qmodem feed -> $QMODEM_DIR"
  else
    echo "::warning::QModem 拉取失败，跳过"
  fi
else
  echo "跳过 qmodem：已存在"
fi

# rust host 构建修复： ImmortalWrt packages feed 的 rust Makefile 使用
# --set=llvm.download-ci-llvm=true，CI 产物已清理返回 404；改 false 走本地源码构建。
RUST_MK="feeds/packages/lang/rust/Makefile"
if [ -f "$RUST_MK" ]; then
  if grep -q 'llvm.download-ci-llvm=true' "$RUST_MK"; then
    sed -i 's/llvm\.download-ci-llvm=true/llvm.download-ci-llvm=false/' "$RUST_MK"
    echo "✅ rust Makefile 已修正：download-ci-llvm=true -> false"
  else
    echo "rust Makefile 无需修正"
  fi
else
  echo "::warning::未找到 $RUST_MK，跳过 rust 修复"
fi

echo "diy-part1.sh 完成"
