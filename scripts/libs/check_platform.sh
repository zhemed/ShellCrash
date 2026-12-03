#!/bin/sh
# Copyright (C) zhemed
# 平台环境识别：仅支持本机通用 init（iKuai 的 /init）；root 以 uid 判定
#
# 提供：
#   is_root              ON/OFF（按 id -u 判定，$USER 可能被登录会话污染）
#   boot_hook            平台启动脚本路径（配置项，可为空）
#   boot_hook_get        返回实际使用的启动钩子（配置 > 固定钩子 > 已有调用 > 可写 /init）
#   boot_hook_detected   启动钩子中是否已有 ShellCrash 启动调用
#   boot_hook_add        写入受管启动块（文件含 exec 时插到 exec 之前）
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

# 平台 init 与推荐的固定钩子（测试时可用同名环境变量覆盖）
__platform_init="${__platform_init:-/init}"
__platform_hook="${__platform_hook:-/etc/ikvm/shellcrash-boot.sh}"
__boot_hook_begin='# >>> ShellCrash autostart >>>'
__boot_hook_end='# <<< ShellCrash autostart <<<'

boot_hook_managed() {
    [ -n "$boot_hook" ] && [ -f "$boot_hook" ] && grep -q "$__boot_hook_begin" "$boot_hook" 2>/dev/null
}

# 文件内是否有真正的 ShellCrash 启动调用（受管标记或 start.sh start）
boot_hook_has_call() {
    [ -n "$1" ] && [ -r "$1" ] || return 1
    grep -q "$__boot_hook_begin" "$1" 2>/dev/null && return 0
    grep -qE 'start\.sh"?[[:space:]]+start([^A-Za-z0-9_]|$)' "$1" 2>/dev/null && return 0
    return 1
}

# 镜像是否声明了固定钩子（/init 中 source 了 shellcrash-boot.sh）
boot_hook_platform_ready() {
    [ -r "$__platform_init" ] && grep -q 'shellcrash-boot' "$__platform_init" 2>/dev/null
}

boot_hook_get() {
    if [ -n "$boot_hook" ]; then
        [ -r "$boot_hook" ] && { echo "$boot_hook"; return 0; }
        [ -d "$(dirname "$boot_hook")" ] && { echo "$boot_hook"; return 0; }
        return 1
    fi
    # 推荐路径：镜像固定 source 的钩子文件，完全不碰 /init
    boot_hook_platform_ready && { echo "$__platform_hook"; return 0; }
    # 兼容镜像里已有的启动调用
    for f in "$__platform_init" /etc/rc.local /etc/init.d/rcS; do
        boot_hook_has_call "$f" && { echo "$f"; return 0; }
    done
    # 新盘兜底：/init 可写时允许首次写入（写入时会插到 exec 之前）
    [ -f "$__platform_init" ] && [ -w "$__platform_init" ] && { echo "$__platform_init"; return 0; }
    return 1
}

boot_hook_detected() {
    boot_hook_managed && return 0
    f=$(boot_hook_get) || return 1
    boot_hook_has_call "$f"
}

boot_hook_add() {
    f=$(boot_hook_get) || return 1
    boot_hook="$f"
    if [ -f "$f" ]; then
        [ -w "$f" ] || return 1
        # 平台已有自己的调用时不重复写入
        boot_hook_has_call "$f" && return 0
    else
        mkdir -p "$(dirname "$f")" 2>/dev/null
        : >"$f" 2>/dev/null || return 1
    fi
    boot_hook_del
    tmp_block="/tmp/.sc_boot_block.$$"
    cat >"$tmp_block" <<EOF
$__boot_hook_begin
if [ -x "$CRASHDIR/start.sh" ] && [ ! -f "$CRASHDIR/.dis_startup" ]; then
    "$CRASHDIR/start.sh" start >/dev/null 2>&1 &
fi
$__boot_hook_end
EOF
    if grep -qE '^[[:space:]]*exec[[:space:]]' "$f" 2>/dev/null; then
        # 插到第一条顶层 exec 之前，避免被 exec 吞掉
        awk -v bf="$tmp_block" '
            BEGIN { done = 0 }
            !done && $0 ~ /^[[:space:]]*exec[[:space:]]/ {
                while ((getline line < bf) > 0) print line
                close(bf)
                done = 1
            }
            { print }
        ' "$f" >"$f.tmp.$$" && mv -f "$f.tmp.$$" "$f"
    else
        cat "$tmp_block" >>"$f"
    fi
    rm -f "$tmp_block"
    return 0
}

boot_hook_del() {
    f=$(boot_hook_get) || return 1
    [ -f "$f" ] && [ -w "$f" ] || return 1
    grep -q "$__boot_hook_begin" "$f" 2>/dev/null || return 0
    sed -i "/$__boot_hook_begin/,/$__boot_hook_end/d" "$f" 2>/dev/null
    # 固定钩子文件删空后直接移除；平台自己的 /init 等文件绝不动
    if [ "$f" = "$__platform_hook" ] && ! grep -qv '^[[:space:]]*$' "$f" 2>/dev/null; then
        rm -f "$f"
    fi
}
