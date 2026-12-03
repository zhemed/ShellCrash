#!/bin/sh
# Copyright (C) zhemed
# 防火墙启动：Tproxy 模式、iptables 后端、仅劫持局域网流量

#获取局域网host地址
. "$CRASHDIR"/starts/fw_getlanip.sh && getlanip
#缺省值
[ -z "$macfilter_type" ] && macfilter_type='黑名单'
[ -z "$common_ports" ] && common_ports='ON'
[ -z "$multiport" ] && multiport='22,80,443,8080,8443'
[ "$common_ports" = "ON" ] && ports="-m multiport --dports $multiport"
[ -z "$redir_mod" ] && redir_mod='Tproxy模式'
[ -z "$dns_mod" ] && dns_mod='redir_host'

#设置策略路由（Tproxy）
ip route add local default dev lo table $table 2>/dev/null
ip rule add fwmark $fwmark table $table 2>/dev/null
[ "$ipv6_redir" = "ON" ] && {
	ip -6 route add local default dev lo table $((table + 1)) 2>/dev/null
	ip -6 rule add fwmark $fwmark table $((table + 1)) 2>/dev/null
}
#防火墙配置
. "$CRASHDIR"/starts/fw_iptables.sh && start_iptables
#移除openwrt-dnsmasq的DNS重定向
[ "$(uci get dhcp.@dnsmasq[0].dns_redirect 2>/dev/null)" = 1 ] && {
		uci del dhcp.@dnsmasq[0].dns_redirect
		uci commit dhcp.@dnsmasq[0]
}
