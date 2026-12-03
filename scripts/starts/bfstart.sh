#!/bin/sh
# Copyright (C) zhemed
# 启动前准备：生成内核配置、检查内核与数据库、准备面板占位文件

#初始化目录
[ -z "$CRASHDIR" ] && CRASHDIR=$( cd $(dirname $0);cd ..;pwd)
. "$CRASHDIR"/libs/get_config.sh
[ -z "$BINDIR" -o -z "$TMPDIR" -o -z "$COMMAND" ] && . "$CRASHDIR"/init.sh >/dev/null 2>&1
[ ! -f "$TMPDIR" ] && mkdir -p "$TMPDIR"

#当上次启动失败时终止自启动
[ -f "$CRASHDIR"/.start_error ] && exit 1
#加载工具
. "$CRASHDIR"/libs/check_cmd.sh
. "$CRASHDIR"/libs/check_target.sh
. "$CRASHDIR"/libs/logger.sh
. "$CRASHDIR"/libs/web_get_bin.sh
. "$CRASHDIR"/libs/compare.sh
. "$CRASHDIR"/starts/check_geo.sh
. "$CRASHDIR"/starts/check_core.sh
#缺省值
[ -z "$redir_mod" ] && redir_mod='Tproxy模式'
[ -z "$dns_mod" ] && dns_mod='mix'
routing_mark=$((fwmark + 2))

#检测网络连接
[ "$network_check" != "OFF" ] && [ ! -f "$TMPDIR"/crash_start_time ] && ckcmd ping && . "$CRASHDIR"/starts/check_network.sh && check_network
[ -z "$crashcore" ] && crashcore=singbox
#检查内核配置文件
if [ ! -f "$core_config" ]; then
	if [ -n "$Url" -o -n "$Https" ]; then
		logger "未找到配置文件，正在下载！" 33
		. "$CRASHDIR"/starts/core_config.sh && get_core_config
	else
		logger "未找到配置文件链接，请先导入配置文件！" 31
		exit 1
	fi
fi
#内核及内核配置文件检查
. "$CRASHDIR"/starts/singbox_check.sh && singbox_check
[ -d "$TMPDIR"/jsons ] && rm -rf "$TMPDIR"/jsons/* || mkdir -p "$TMPDIR"/jsons #准备目录
if [ "$disoverride" != "1" ];then
	. "$CRASHDIR"/starts/singbox_modify.sh && modify_json
else
	ln -sf "$core_config" "$TMPDIR"/jsons/config.json
fi
#检查下载cnip绕过相关文件
[ "$cn_ip_route" = "ON" ] && [ "$dns_mod" != "fake-ip" ] && {
	ckcmd ipset && {
		. "$CRASHDIR"/starts/check_cnip.sh
		ck_cn_ipv4
		[ "$ipv6_redir" = "ON" ] && ck_cn_ipv6
	}
}
exit 0
