#!/bin/bash
# 将一个 OpenWrt / ImmortalWrt x86-64 固件镜像（.img.gz / .img / .zip / .img.xz）
# 封装成可启动的 Debian Live 安装器 ISO。
#
# 入参：
#   $1  固件镜像路径（必填）
# 环境变量（可选，带默认值）：
#   ISO_NAME    输出 ISO 文件名，默认 custom-installer-x86_64.iso
#   VOLUME_ID   ISO 卷标 / 根标记文件名，默认 DEBIAN_CUSTOM
#   MENU_TITLE  启动菜单标题，默认 Custom OpenWrt Installer
set -e

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FIRMWARE="$1"

ISO_NAME="${ISO_NAME:-custom-installer-x86_64.iso}"
VOLUME_ID="${VOLUME_ID:-DEBIAN_CUSTOM}"
MENU_TITLE="${MENU_TITLE:-Custom OpenWrt Installer}"

if [ -z "$FIRMWARE" ] || [ ! -f "$FIRMWARE" ]; then
  echo "❌ 固件镜像不存在: $FIRMWARE" >&2
  exit 1
fi

mkdir -p "$HERE/imm" "$HERE/output"
filename="$(basename "$FIRMWARE")"
cp "$FIRMWARE" "$HERE/imm/$filename"
OUTPUT_PATH="$HERE/imm/$filename"

echo "保存路径: $OUTPUT_PATH"
echo "✅ 验证文件类型!"
file "$OUTPUT_PATH"

# 根据扩展名解压
extension="${filename##*.}"
case "$extension" in
  gz)
    echo "gz 正在解压 $OUTPUT_PATH"
    gunzip -f "$OUTPUT_PATH" || true
    final_name="$(find "$HERE/imm" -name '*.img' -print -quit)"
    mv "$final_name" "$HERE/imm/custom.img"
    ;;
  zip)
    echo "zip 正在解压 $OUTPUT_PATH"
    unzip -j -o "$OUTPUT_PATH" -d "$HERE/imm/"
    final_name="$(find "$HERE/imm" -name '*.img' -print -quit)"
    mv "$final_name" "$HERE/imm/custom.img"
    ;;
  xz)
    echo "xz 正在解压 $OUTPUT_PATH"
    xz -d --keep "$OUTPUT_PATH"
    final_name="${OUTPUT_PATH%.*}"
    mv "$final_name" "$HERE/imm/custom.img"
    ;;
  img)
    cp "$OUTPUT_PATH" "$HERE/imm/custom.img"
    ;;
  *)
    echo "❌ 不支持的压缩格式: $extension" >&2
    exit 1
    ;;
esac

# 检查最终文件
if [ ! -f "$HERE/imm/custom.img" ]; then
  echo "❌ 错误：最终文件 imm/custom.img 不存在" >&2
  exit 1
fi

echo "✅ 解压成功"
ls -lh "$HERE/imm/"
echo "✅ 准备合成自定义安装器"

docker run --privileged --rm \
  -v "$HERE/output:/output" \
  -v "$HERE/supportFiles:/supportFiles:ro" \
  -v "$HERE/imm/custom.img:/mnt/custom.img" \
  -e ISO_NAME="$ISO_NAME" \
  -e VOLUME_ID="$VOLUME_ID" \
  -e MENU_TITLE="$MENU_TITLE" \
  debian:buster \
  /supportFiles/custom/build.sh
