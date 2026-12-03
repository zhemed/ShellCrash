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
#等待内核启动（最多15秒）
i=1
while [ -z "$(pidof CrashCore)" -a "$i" -lt 15 ]; do
	sleep 1
	i=$((i + 1))
done
if [ -n "$(pidof CrashCore)" ]; then
	sleep 1                                     #等待内核完成端口绑定
	. "$CRASHDIR"/starts/fw_start.sh            #配置防火墙流量劫持
	date +%s >"$TMPDIR"/crash_start_time       #标记启动时间
	#推送日志
	{
		sleep 5
		logger ShellCrash服务已启动！
	} &
	exit 0
else
	. "$CRASHDIR"/starts/start_error.sh
fi
