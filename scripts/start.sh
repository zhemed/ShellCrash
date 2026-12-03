#!/bin/sh
# Copyright (C) zhemed

#初始化目录
[ -z "$CRASHDIR" ] && CRASHDIR=$(
    cd $(dirname $0)
    pwd
)
. "$CRASHDIR"/libs/get_config.sh
#加载工具
. "$CRASHDIR"/libs/set_config.sh
. "$CRASHDIR"/libs/set_cron.sh
. "$CRASHDIR"/libs/check_cmd.sh
. "$CRASHDIR"/libs/compare.sh
. "$CRASHDIR"/libs/logger.sh
. "$CRASHDIR"/libs/web_save.sh
. "$CRASHDIR"/libs/check_platform.sh
#平台/权限识别（root 以 uid 判定，避免 $USER 被登录会话污染）
check_platform
#特殊脚本
bfstart(){
	"$CRASHDIR"/starts/bfstart.sh
}
afstart(){
	"$CRASHDIR"/starts/afstart.sh
}
stop_firewall(){
	"$CRASHDIR"/starts/fw_stop.sh
}
#保守模式启动
start_l(){
	bfstart && {
		. "$CRASHDIR"/starts/start_legacy.sh
		start_legacy "$COMMAND" 'shellcrash'	
	} && afstart &
}

case "$1" in

start)
    [ -n "$(pidof CrashCore)" ] && $0 stop #禁止多实例
    stop_firewall                          #清理路由策略
	rm -f "$CRASHDIR"/\.start_error #移除自启失败标记
    #使用不同方式启动服务
	if [ "$firewall_area" = "5" ]; then #主旁转发
        . "$CRASHDIR"/starts/fw_start.sh
    elif [ "$start_old" = "ON" ]; then
        start_l
    elif [ "$init_sys" = "procd" ]; then
        /etc/init.d/shellcrash start
    elif [ "$is_root" = "ON" ] && [ "$init_sys" = "systemd" ]; then
		FragmentPath=$(systemctl show -p FragmentPath shellcrash | sed 's/FragmentPath=//')
		[ -f "$FragmentPath" ] && {
			sed -i "s#^ExecStart=.*#ExecStart=$COMMAND >/dev/null#" "$FragmentPath"
			systemctl daemon-reload
		}
		systemctl start shellcrash.service || . "$CRASHDIR"/starts/start_error.sh
    elif [ "$init_sys" = "openrc" ]; then
        rc-service shellcrash stop >/dev/null 2>&1
        rc-service shellcrash start
    elif [ "$init_sys" = "generic" ]; then
        #通用/自定义 init（如 iKuai 的 /init）：使用 legacy 启动方式
        #开机自启由平台 init 调用 start.sh start 负责，约定见 docs/autostart.md
        start_l
    else
        start_l
    fi
    ;;
stop)
    logger ShellCrash服务即将关闭……
    [ -n "$(pidof CrashCore)" ] && web_save #保存面板配置
    #清理定时任务
	cronload | grep -vE '^$|start_legacy_wd.sh|运行时每' > "$TMPDIR"/cron_tmp
	cronadd "$TMPDIR"/cron_tmp
	rm -f "$TMPDIR"/cron_tmp
    #停止tg_bot
    . "$CRASHDIR"/menus/bot_tg_service.sh && bot_tg_stop
    #多种方式结束进程
    if [ -f "$TMPDIR/shellcrash.pid" ];then
        kill -TERM "$(cat "$TMPDIR/shellcrash.pid")" 2>/dev/null
        rm -f "$TMPDIR/shellcrash.pid"
        stop_firewall
    elif [ "$is_root" = "ON" ] && [ "$init_sys" = "systemd" ]; then
        systemctl stop shellcrash.service >/dev/null 2>&1
    elif [ "$init_sys" = "procd" ]; then
        /etc/init.d/shellcrash stop >/dev/null 2>&1
    elif [ "$init_sys" = "openrc" ]; then
        rc-service shellcrash stop >/dev/null 2>&1
    else
        stop_firewall
    fi
    killall CrashCore 2>/dev/null
    #清理缓存目录
    rm -rf "$TMPDIR"/CrashCore
    ;;
restart)
    $0 stop
    $0 start
    ;;
init)
    . "$CRASHDIR"/starts/general_init.sh
    ;;
daemon)
    if [ -f $TMPDIR/crash_start_time ]; then
        $0 start
    else
        sleep 60 && touch $TMPDIR/crash_start_time
    fi
    ;;
debug)
    [ -n "$(pidof CrashCore)" ] && $0 stop >/dev/null #禁止多实例
    stop_firewall >/dev/null                          #清理路由策略
    bfstart
    if [ -n "$2" ]; then
        if echo "$crashcore" | grep -q 'singbox'; then
            sed -i "s/\"level\": \"info\"/\"level\": \"$2\"/" "$TMPDIR"/jsons/log.json 2>/dev/null
        fi
        [ "$3" = flash ] && dir="$CRASHDIR" || dir="$TMPDIR"
        $COMMAND >"$dir"/debug.log 2>&1 &
        sleep 2
        logger "已运行debug模式!如需停止，请使用重启/停止服务功能！" 33
    else
        $COMMAND >/dev/null 2>&1 &
    fi
    afstart
    ;;
*)
    "$1" "$2" "$3" "$4" "$5" "$6" "$7"
    ;;

esac
