#!/bin/sh
# Copyright (C) zhemed
# 启动后处理：配置 Tproxy 防火墙、记录启动时间、还原面板配置

#初始化目录
[ -z "$CRASHDIR" ] && CRASHDIR=$( cd $(dirname $0);cd ..;pwd)
. "$CRASHDIR"/libs/get_config.sh
#加载工具
. "$CRASHDIR"/libs/check_cmd.sh
. "$CRASHDIR"/libs/logger.sh
#延迟启动
[ ! -f "$TMPDIR"/crash_start_time ] && [ -n "$start_delay" ] && [ "$start_delay" -gt 0 ] && {
	logger "ShellCrash将延迟$start_delay秒启动" 31
	sleep "$start_delay"
}
#设置循环检测面板端口以判定服务启动是否成功
. "$CRASHDIR"/libs/start_wait.sh
if [ -n "$test" -o -n "$(pidof CrashCore)" ]; then
	. "$CRASHDIR"/starts/fw_start.sh            #配置防火墙流量劫持
	date +%s >"$TMPDIR"/crash_start_time       #标记启动时间
	#后台还原面板配置
	[ -s "$CRASHDIR"/configs/web_save ] && {
		. "$CRASHDIR"/libs/web_restore.sh
		web_restore >/dev/null 2>&1 &
	}
	#推送日志
	{
		sleep 5
		logger ShellCrash服务已启动！
	} &
	exit 0
else
	. "$CRASHDIR"/starts/start_error.sh
fi
