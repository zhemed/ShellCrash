#!/bin/sh
# Copyright (C) zhemed
# 自启状态检测：以实际生效的机制为准
#  1. 存在 .dis_startup → 用户显式禁止
#  2. 平台启动钩子（iKuai 的 /init 或配置的 boot_hook）中存在 ShellCrash 调用 → 已设置

[ -z "$CRASHDIR" ] && CRASHDIR=$(cd "$(dirname "$0")"/.. && pwd)
. "$CRASHDIR"/libs/check_platform.sh

check_autostart() {
    [ -f "$CRASHDIR"/.dis_startup ] && return 1
    boot_hook_detected
}
