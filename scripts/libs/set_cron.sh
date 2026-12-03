#!/bin/sh
# Copyright (C) zhemed
# 定时任务工具：自动识别 crond 目录与当前用户的任务文件
#  - 任务文件按 id -un 判定，不使用 $USER/$LOGNAME（登录会话可能被污染，例如 iKuai 的 sshd）
#  - 目录探测顺序：crond -h 的 Default > /etc/crontabs > /etc/storage/cron/crontabs
#                  > /var/spool/cron/crontabs > /var/spool/cron
#  - 写入后尝试通知 crond 重载（cru / SIGHUP），失败时提示重启；
#    不使用 crond -h / crontab -h 作为能力判断（部分 BusyBox 不支持这些参数）

tmpcron=/tmp/cron_tmp
__cron_inited=''

cron_init() {
    [ -n "$__cron_inited" ] && return 0
    __cron_inited=1
    cron_user="$(id -un 2>/dev/null)"
    [ -z "$cron_user" ] && cron_user=root
    cron_dir=''
    for d in "$(crond -h 2>&1 | grep -oE 'Default:.*' | awk -F ':' '{print $2}' | tr -d ' ')" \
        /etc/crontabs /etc/storage/cron/crontabs /var/spool/cron/crontabs /var/spool/cron; do
        [ -n "$d" ] && [ -d "$d" ] && [ -w "$d" ] && { cron_dir="$d"; break; }
    done
    [ -z "$cron_dir" ] && return 1
    cron_file="$cron_dir/$cron_user"
    return 0
}

cron_available() { # cron 是否可用
    cron_init
}

cron_reload() { # 通知 crond 重新加载任务
    if ckcmd cru; then
        cru a REFRESH "0 0 1 1 * /bin/true" 2>/dev/null && return 0
    fi
    if pidof crond >/dev/null 2>&1; then
        kill -HUP "$(pidof crond | awk '{print $1}')" 2>/dev/null || killall -HUP crond 2>/dev/null
        return $?
    fi
    return 1
}

cronadd() { #定时任务工具：参数1=任务文件
    if ! cron_init; then
        echo "找不到可用的crond或者crontab应用！No available crond or crontab application can be found!"
        return 1
    fi
    if [ -f "$cron_file" ] && [ -w "$cron_file" ]; then
        cat "$1" >"$cron_file" || return 1
    elif ckcmd crontab; then
        crontab "$1" || return 1
    elif [ -w "$cron_dir" ]; then
        (umask 077; cat "$1" >"$cron_file") || return 1
    else
        echo "找不到可用的crond或者crontab应用！No available crond or crontab application can be found!"
        return 1
    fi
    cron_reload || echo "定时任务已写入，但未能通知crond重载，请重启crond或设备后生效！"
    return 0
}

cronload() { #定时任务工具
    if ! cron_init; then
        return 1
    fi
    if [ -f "$cron_file" ]; then
        cat "$cron_file" 2>/dev/null
        return 0
    fi
    if ckcmd crontab; then
        crontab -l 2>/dev/null
        return $?
    fi
    return 1
}

cronset() { #定时任务设置
    # 参数1代表要移除的关键字,参数2代表要添加的任务语句
    cronload | grep -v '^$' | grep -vF "$1" >"$tmpcron"
    [ -n "$2" ] && echo "$2" >>"$tmpcron"
    cronadd "$tmpcron"
    #华硕/Padavan固件存档在本地,其他则删除
    if [ -d /jffs ] || [ -d /etc/storage/ShellCrash ];then
        mv -f "$tmpcron" "$CRASHDIR"/task/cron
    else
        rm -f "$tmpcron"
    fi
}
