#!/bin/sh
# Copyright (C) zhemed
# 自启状态检测：以实际生效的机制为准，不再仅凭 start_old=ON 判定“已设置”
#  1. 显式禁止（.dis_startup）优先
#  2. 平台启动钩子（通用/自定义 init，如 iKuai 的 /init）
#  3. 保守模式：确认 crontab 中确有守护行
#  4. 系统守护进程：systemd / procd / openrc

[ -z "$CRASHDIR" ] && CRASHDIR=$(cd "$(dirname "$0")"/.. && pwd)
. "$CRASHDIR"/libs/check_platform.sh
. "$CRASHDIR"/libs/set_cron.sh

check_autostart() {
    [ -z "$init_sys" ] && check_platform
    [ -f "$CRASHDIR"/.dis_startup ] && return 1
    boot_hook_detected && return 0
    if [ "$start_old" = "ON" ]; then
        cronload 2>/dev/null | grep -q 'start_legacy_wd.sh' && return 0
        return 1
    fi
    case "$init_sys" in
    procd)
        [ -n "$(find /etc/rc.d -name '*shellcrash' 2>/dev/null)" ] && return 0
        ;;
    systemd)
        [ "$(systemctl is-enabled shellcrash.service 2>&1)" = "enabled" ] && return 0
        ;;
    openrc)
        rc-update show default 2>/dev/null | grep -q 'shellcrash' && return 0
        ;;
    esac
    return 1
}
