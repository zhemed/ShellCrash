#!/bin/sh
# Copyright (C) zhemed
# 平台环境识别（供各脚本复用）
#
# 提供：
#   is_root              ON/OFF，按 uid 判定（$USER/$LOGNAME 可能被登录会话污染，
#                        例如 iKuai 以 sshd 登录但 uid 为 0）
#   init_sys             systemd / procd / openrc / generic（其他或自定义 init，如 iKuai 的 /init）
#   boot_hook            平台启动脚本路径（配置项 boot_hook，可为空）
#   boot_hook_get        返回实际使用的启动钩子文件（配置项优先，generic 平台自动探测）
#   boot_hook_detected   启动钩子中是否已有 ShellCrash 启动调用
#   boot_hook_add        向配置的 boot_hook 写入 ShellCrash 受管启动块
#   boot_hook_del        移除 ShellCrash 受管启动块（平台自己的调用不动）

check_platform() {
    if [ "$(id -u 2>/dev/null)" = "0" ]; then
        is_root=ON
    else
        is_root=OFF
    fi
    if grep -q 'systemd' /proc/1/comm 2>/dev/null && [ -d /etc/systemd/system ]; then
        init_sys=systemd
    elif grep -q 'procd' /proc/1/comm 2>/dev/null; then
        init_sys=procd
    elif rc-status -r >/dev/null 2>&1; then
        init_sys=openrc
    else
        init_sys=generic
    fi
}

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
    [ "$init_sys" = "generic" ] || return 1
    for f in /init /etc/init.d/rcS /etc/rc.local; do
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
    # 平台自己已经写了启动调用时不重复写入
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
