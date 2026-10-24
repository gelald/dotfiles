#!/bin/bash
# jenv-sync-temurin —— temurin JDK 升级后，同步 jenv 的具体版本号条目
#
# 原理: /Library/Java/JavaVirtualMachines 下的 JDK 目录名固定（如 temurin-17.jdk），
#       升级只替换目录内容、不换路径；而 jenv 条目只是 ~/.jenv/versions 下的符号链接，
#       名字停留在当初 add 时的版本号。本脚本删掉旧链接，再按当前 release 文件重新生成。
# 用法: 每次 temurin 升级后执行一次，无参数。
set -euo pipefail

JENV_ROOT_DIR="${JENV_ROOT:-$HOME/.jenv}"
VERSIONS_DIR="$JENV_ROOT_DIR/versions"
JVM_ROOT="/Library/Java/JavaVirtualMachines"

for jdk_home in "$JVM_ROOT"/*/Contents/Home; do
  [ -d "$jdk_home" ] || continue

  # 1) 删除所有指向该 JDK 的旧条目（含 17、17.0 等短别名，下一步 add 会重建）
  for link in "$VERSIONS_DIR"/*; do
    if [ "$(readlink "$link")" = "$jdk_home" ]; then
      rm "$link"
    fi
  done

  # 2) 按当前 release 文件里的版本号重新注册
  jenv add "$jdk_home" >/dev/null
done

# 3) 若 jenv global 引用的是被替换的具体版本号（如 17.0.19），提醒手动更新；
#    若是短别名（如 17.0）则会被重建，无需处理
current=$(cat "$JENV_ROOT_DIR/version" 2>/dev/null || true)
if [ -n "$current" ] && [ ! -e "$VERSIONS_DIR/$current" ]; then
  echo "注意: jenv global 当前为 $current，该条目已被新版本替换，请执行: jenv global <新版本名>"
fi

echo "同步完成，当前 jenv versions:"
jenv versions