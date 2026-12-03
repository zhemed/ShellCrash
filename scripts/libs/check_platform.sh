#!/bin/sh
# Copyright (C) zhemed
# 平台环境识别：仅支持本机通用 init（iKuai 的 /init）；root 以 uid 判定
#
# 提供：
#   is_root              ON/OFF（按 id -u 判定，$USER 可能被登录会话污染）
#   boot_hook            平台启动脚本路径（配置项，可为空）
#   boot_hook_get        返回实际使用的启动钩子文件（配置项优先，否则探测 /init 等）
#   boot_hook_detected   启动钩子中是否已有 ShellCrash 启动调用
#   boot_hook_add        向配置的 boot_hook 写入受管启动块
#   boot_hook_del        移除受管启动块（平台自己的调用不动）

[ -z "$CRASHDIR" ] && CRASHDIR=$(cd "$(dirname "$0")"/.. && pwd)

check_platform() {
    if [ "$(id -u 2>/dev/null)" = "0" ]; then
        is_root=ON
    else
        is_root=OFF
    fi
}
check_platform

# 受管启动块标记
__boot_hook_begin='# >>> ShellCrash autostart >>>'
__boot_hook_end='# <<< ShellCrash autostart <<<'

boot_hook_managed() {
    [ -n "$boot_hook" ] && [ -f "$boot_hook" ] && grep -q "$__boot_hook_begin" "$boot_hook" 2>/dev/null
}

boot_hook_get() {
    if [ -n "$boot_hook" ]; then
        [ -r "$boot_hook" ] && { echo "$boot_hook"; return 0; }
        return 1
    fi
    for f in /init /etc/rc.local /etc/init.d/rcS; do
        if [ -r "$f" ] && grep -q 'ShellCrash' "$f" 2>/dev/null; then
            echo "$f"
            return 0
        fi
    done
    return 1
}

boot_hook_detected() {
    boot_hook_managed && return 0
    f=$(boot_hook_get) || return 1
    [ -n "$f" ] && grep -q 'ShellCrash' "$f" 2>/dev/null
}

boot_hook_add() {
    [ -n "$boot_hook" ] && [ -f "$boot_hook" ] && [ -w "$boot_hook" ] || return 1
    boot_hook_del
    grep -q 'ShellCrash' "$boot_hook" 2>/dev/null && return 0
    cat >>"$boot_hook" <<EOF
$__boot_hook_begin
# 由 ShellCrash 自动维护，请勿手改；平台 init 执行到此文件时会拉起 ShellCrash
if [ -x "$CRASHDIR/start.sh" ] && [ ! -f "$CRASHDIR/.dis_startup" ]; then
    "$CRASHDIR/start.sh" start >/dev/null 2>&1 &
fi
$__boot_hook_end
EOF
}

boot_hook_del() {
    [ -n "$boot_hook" ] && [ -f "$boot_hook" ] && [ -w "$boot_hook" ] || return 1
    grep -q "$__boot_hook_begin" "$boot_hook" 2>/dev/null || return 0
    sed -i "/$__boot_hook_begin/,/$__boot_hook_end/d" "$boot_hook" 2>/dev/null
}
