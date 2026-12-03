#!/bin/sh
# Copyright (C) zhemed
# 新手引导

[ -n "$__IS_MODULE_8_TOOLS_LOADED" ] && return
__IS_MODULE_8_TOOLS_LOADED=1

#新手引导
userguide(){
	echo "-----------------------------------------------"
	echo -e "\033[30;46m 欢迎使用ShellCrash新手引导！ \033[0m"
	echo "-----------------------------------------------"
	echo -e "\033[0m将自动配置为："
	echo -e " 运行模式：\033[32mTproxy + iptables\033[0m（仅劫持局域网流量）"
	echo -e " DNS 模式：\033[32mMIX\033[0m（CN 域名直连，其他 fake-ip）"
	echo -e " CN-IP 直连：\033[32m启用\033[0m"
	echo -e "(以上配置之后均可在设置中更改)\033[0m"
	echo "-----------------------------------------------"
	#检测到旧配置备份时询问是否还原
	if [ -f "$CFG_PATH.bak" ]; then
		read -p "检测到之前备份的设置，是否还原？(1/0) > " num
		[ "$num" = 1 ] && {
			mv -f "$CFG_PATH.bak" "$CFG_PATH"
			echo -e "\033[32m脚本设置已还原！\033[0m"
			echo -e "\033[33m请重新启动脚本！\033[0m"
			exit 0
		}
	fi
	#应用固定配置（Tproxy + iptables + 仅劫持局域网）
	redir_mod="Tproxy模式"
	crashcore=singbox
	setconfig crashcore "$crashcore"
	setconfig redir_mod "$redir_mod"
	setconfig dns_mod mix
	setconfig firewall_area '1'
	#默认启用绕过CN-IP
	setconfig cn_ip_route ON
	#自动识别IPV6
	[ -n "$(ip a 2>&1 | grep -w 'inet6' | grep -E 'global' | sed 's/.*inet6.//g' | sed 's/scope.*$//g')" ] && {
		setconfig ipv6_redir ON
		setconfig ipv6_support ON
		setconfig ipv6_dns ON
		setconfig cn_ipv6_route ON
	}
	#设置开机启动（平台启动钩子）
	. "$CRASHDIR"/menus/4_setboot.sh && allow_autostart && autostart=enable
	rm -rf "$CRASHDIR"/.dis_startup
	#检测IP转发
	if [ "$(cat /proc/sys/net/ipv4/ip_forward)" = "0" ];then
		echo "-----------------------------------------------"
		echo -e "\033[33m检测到你的设备尚未开启ip转发，局域网设备将无法正常连接网络，是否立即开启？\033[0m"
		read -p "是否开启？(1/0) > " res
		[ "$res" = 1 ] && {
			echo 'net.ipv4.ip_forward = 1' >> /etc/sysctl.conf
			sysctl -w net.ipv4.ip_forward=1
		} && echo "已成功开启ipv4转发，如未正常开启，请手动重启设备！" || echo "开启失败！请自行谷歌查找当前设备的开启方法！"
	fi
	#禁止docker启用的net.bridge.bridge-nf-call-iptables
	sysctl -w net.bridge.bridge-nf-call-iptables=0 > /dev/null 2>&1
	sysctl -w net.bridge.bridge-nf-call-ip6tables=0 > /dev/null 2>&1
	#提示导入订阅或者配置文件
	[ ! -s "$CRASHDIR"/jsons/config.json ] && {
		echo "-----------------------------------------------"
		echo -e "\033[32m是否导入配置文件？\033[0m(这是运行前的最后一步)"
		echo -e "\033[0m你必须拥有一份配置文件才能运行服务！\033[0m"
		echo "-----------------------------------------------"
		read -p "现在开始导入？(1/0) > " res
		[ "$res" = 1 ] && inuserguide=1 && {
			. "$CRASHDIR"/menus/6_core_config.sh && set_core_config
			inuserguide=""
		}
	}
	#回到主界面
	echo "-----------------------------------------------"
	echo -e "\033[36m很好！现在只需要执行启动就可以愉快的使用了！\033[0m"
	echo "-----------------------------------------------"
	read -p "立即启动服务？(1/0) > " res
	[ "$res" = 1 ] && start_core && sleep 2
	return 0
}
