#!/bin/bash
# diy-part2.sh — 默认值定制（编译期固化，无开机脚本、无补丁）
#   1) 时区/NTP：固化到 config_generate（不影响首次开机的面板灯生成）
#   2) 固件版本：追加作者与构建时间
#   3) 默认 SSID/国家码：固化 mac80211.uc（机型占位符由 workflow 替换）
# 运行目录：上游源码根目录；时机：.config 已写入、make defconfig 之前。
set -euo pipefail

FW_AUTHOR="${FW_AUTHOR:-squallmp5-maker}"
MODEL_SSID="${MODEL_SSID:-PT1500-H10}"
FW_BUILD_TIME="${FW_BUILD_TIME:-}"
GITHUB_WORKSPACE="${GITHUB_WORKSPACE:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

echo "=========================================="
echo "默认值定制 (diy-part2.sh)"
echo "机型 SSID: $MODEL_SSID | 作者: $FW_AUTHOR"
echo "=========================================="

# 1. 时区/NTP：编译期固化到 config_generate。
#    关键：不固化 /etc/config/system 本身，否则 config_generate 的
#    [ -s network -a -s system ] && exit 0 会提前退出，01_leds 无法生成网口灯。
CFG_GEN="package/base-files/files/bin/config_generate"
if [ -f "$CFG_GEN" ]; then
  sed -i "s/set system\.@system\[-1\]\.timezone='GMT0'/set system.@system[-1].timezone='CST-8'/" "$CFG_GEN"
  sed -i "s/set system\.@system\[-1\]\.zonename='UTC'/set system.@system[-1].zonename='Asia\/Shanghai'/" "$CFG_GEN"
  sed -i "s/add_list system\.ntp\.server='time\.apple\.com'/add_list system.ntp.server='ntp.aliyun.com'/" "$CFG_GEN"
  sed -i "s/add_list system\.ntp\.server='time1\.google\.com'/add_list system.ntp.server='time.google.com'/" "$CFG_GEN"
  sed -i "/add_list system\.ntp\.server='time\.cloudflare\.com'/d; /add_list system\.ntp\.server='pool\.ntp\.org'/d" "$CFG_GEN"
  grep -q "timezone='CST-8'" "$CFG_GEN" || { echo "::error::config_generate 时区固化失败"; exit 1; }
  echo "✅ 时区 CST-8 / NTP 阿里+谷歌 已固化"
else
  echo "::warning::未找到 $CFG_GEN，跳过时区固化"
fi

# 2. 默认 SSID + 国家码 CN：固化 mac80211.uc（若本仓库提供固化文件）
UC="package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc"
SRC_UC="$GITHUB_WORKSPACE/configs/ucode/mac80211.uc"
if [ -f "$SRC_UC" ] && [ -f "$UC" ]; then
  cp -f "$SRC_UC" "$UC"
  sed -i "s/__MODEL_SSID__/${MODEL_SSID}/g" "$UC"
  grep -q '__MODEL_SSID__' "$UC" && { echo "::error::SSID 占位符未替换"; exit 1; }
  echo "✅ mac80211.uc 已固化（SSID=${MODEL_SSID}_2.4G/_5G，国家码 CN）"
else
  echo "::warning::未找到 mac80211.uc 固化文件，使用上游默认 SSID（可开机后手动改）"
fi

# 3. 固件版本信息：作者 + 构建时间
[ -z "$FW_BUILD_TIME" ] && FW_BUILD_TIME="$(TZ="${TZ:-Asia/Shanghai}" date '+%Y-%m-%d %H:%M')"
VER_CODE="$(sed -n 's/^CONFIG_VERSION_CODE="\(.*\)"$/\1/p' .config 2>/dev/null || true)"
if [ -n "$VER_CODE" ]; then DESC_BODY='%D %V %C'; else DESC_BODY='%D %V'; fi
FW_DESC_LINE="DISTRIB_DESCRIPTION='${DESC_BODY} · ${FW_AUTHOR} · ${FW_BUILD_TIME}'"
OSREL_LINE="OPENWRT_RELEASE=\"${DESC_BODY} · ${FW_AUTHOR} · ${FW_BUILD_TIME}\""
export FW_DESC_LINE OSREL_LINE

replace_line() {
  local file="$1" pattern="$2" value="$3"
  if command -v perl >/dev/null 2>&1; then
    REPLACE_FILE="$file" REPLACE_PATTERN="$pattern" REPLACE_VALUE="$value" \
      perl -i -pe 's/$ENV{REPLACE_PATTERN}/$ENV{REPLACE_VALUE}/' "$file"
  else
    REPLACE_FILE="$file" REPLACE_PATTERN="$pattern" REPLACE_VALUE="$value" \
      python3 -c 'import os,re
p=os.environ["REPLACE_FILE"]; s=open(p,encoding="utf-8").read()
s=re.sub(os.environ["REPLACE_PATTERN"],lambda m:os.environ["REPLACE_VALUE"],s,flags=re.M)
open(p,"w",encoding="utf-8").write(s)'
  fi
}
RELEASE_TPL="package/base-files/files/etc/openwrt_release"
OSREL_TPL="package/base-files/files/usr/lib/os-release"
[ -f "$RELEASE_TPL" ] && { replace_line "$RELEASE_TPL" '^DISTRIB_DESCRIPTION=.*' "$FW_DESC_LINE"; echo "✅ 固件版本已更新"; }
[ -f "$OSREL_TPL" ] && replace_line "$OSREL_TPL" '^OPENWRT_RELEASE=.*' "$OSREL_LINE"

echo "🎉 diy-part2.sh 完成"
