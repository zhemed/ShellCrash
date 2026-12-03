#!/bin/sh
# Copyright (C) zhemed

[ -n "$__IS_MODULE_9_UPGRADE_LOADED" ] && return
__IS_MODULE_9_UPGRADE_LOADED=1

. "$CRASHDIR"/libs/check_dir_avail.sh
. "$CRASHDIR"/libs/check_cpucore.sh
. "$CRASHDIR"/libs/web_get_bin.sh

error_down(){
	echo -e "\033[33m请检查网络后重新下载！\033[0m"
	sleep 1
}

# 更新/卸载功能菜单
upgrade() {
    while true; do
        echo "-----------------------------------------------"
        [ -z "$version_new" ] && checkupdate
        [ -z "$core_v" ] && core_v=$crashcore
        core_v_new=$(eval echo \$"$crashcore"_v)
        echo -e "\033[30;47m欢迎使用更新功能：\033[0m"
        echo "-----------------------------------------------"
        echo -e "当前目录(\033[32m$CRASHDIR\033[0m)剩余空间：\033[36m$(dir_avail "$CRASHDIR" -h)\033[0m"
        echo "-----------------------------------------------"
        echo -e " 1 更新\033[36m管理脚本    \033[33m$versionsh_l\033[0m > \033[32m$version_new\033[0m"
        echo -e " 2 \033[33m更新内核文件    \033[33m$core_v\033[0m > \033[32m$core_v_new\033[0m"
        echo -e " 3 更新\033[32m数据库文件\033[0m	> \033[32m$GeoIP_v\033[0m"
        echo "-----------------------------------------------"
        echo -e " 4 \033[31m卸载ShellCrash\033[0m"
        echo "-----------------------------------------------"
        echo -e " 99 \033[36m鸣谢！\033[0m"
        echo "-----------------------------------------------"
        echo -e " 0 返回上级菜单"
        echo "-----------------------------------------------"
        read -p "请输入对应数字 > " num
        case "$num" in
        ""|0)
            break
            ;;
        1)
            setscripts
            ;;
        2)
            setcore
            ;;
        3)
            setgeo
            ;;
        4)
            . "$CRASHDIR"/menus/uninstall.sh && uninstall
            ;;
        99)
            echo "-----------------------------------------------"
            echo -e "感谢：\033[32msing-box项目 \033[0m作者\033[36m SagerNet\033[0m 项目地址：\033[32mhttps://github.com/SagerNet/sing-box\033[0m"
            echo "-----------------------------------------------"
            echo -e "特别感谢：\033[36m所有帮助及赞助过此项目的同仁们！\033[0m"
            echo "-----------------------------------------------"
            sleep 2
            ;;
        *)
            errornum
			sleep 1
			break
            ;;
        esac
    done
}

#检查更新
checkupdate(){
	echo -ne "\033[32m正在检查更新！\033[0m\r"
	get_bin "$TMPDIR"/version_new bin/version echooff
	if [ "$?" = "0" ];then
		. "$TMPDIR"/version_new 2>/dev/null
		version_new=$versionsh
	else
		echo -e "\033[31m检查更新失败！请检查网络或安装源后重试！\033[0m"
		sleep 1
	fi
	rm -rf "$TMPDIR"/version_new
}

#更新脚本
getscripts(){ 
	get_bin "$TMPDIR"/ShellCrash.tar.gz ShellCrash.tar.gz
	if [ "$?" != "0" ];then
		echo -e "\033[33m文件下载失败！\033[0m"
		error_down
	else
		"$CRASHDIR"/start.sh stop 2>/dev/null
		#解压
		echo "-----------------------------------------------"
		echo "开始解压文件！"
		mkdir -p "$CRASHDIR" > /dev/null
		tar -zxf "$TMPDIR/ShellCrash.tar.gz" ${tar_para} -C "$CRASHDIR"/
		if [ $? -ne 0 ];then
			echo -e "\033[33m文件解压失败！\033[0m"
			error_down
		else
			. "$CRASHDIR"/init.sh >/dev/null
			echo -e "\033[32m脚本更新成功！\033[0m"
		fi
	fi
	rm -rf "$TMPDIR"/ShellCrash.tar.gz
	exit
}
setscripts(){
	echo "-----------------------------------------------"
	echo -e "当前脚本版本为：\033[33m $versionsh_l \033[0m"
	echo -e "最新脚本版本为：\033[32m $version_new \033[0m"
	echo -e "注意更新时会停止服务！"
	echo "-----------------------------------------------"
	read -p "是否更新脚本？[1/0] > " res
	if [ "$res" = '1' ]; then
		#下载更新
		getscripts
		#提示
		echo "-----------------------------------------------"
		echo -e "\033[32m管理脚本更新成功!\033[0m"
		echo "-----------------------------------------------"
		exit;
	fi
}

#更新内核
setcoretype(){ #自定义内核固定为sing-box类型
	crashcore=singbox
}
getcore(){ #下载内核文件
	. "$CRASHDIR"/libs/core_tools.sh #调用下载工具
	crashcore=singbox
	[ -z "$cpucore" ] && check_cpucore
	#获取在线内核文件
	echo "-----------------------------------------------"
	echo "正在在线获取$crashcore核心文件……"
	core_webget 
	case "$?" in
	0)
		echo -e "\033[32m$crashcore核心下载成功！\033[0m"
		sleep 1
	;;
	1)
		echo -e "\033[31m核心文件下载失败！\033[0m"
		error_down
	;;
	*)
		echo -e "\033[31m核心文件下载成功但校验失败！请检查内核文件是否匹配 arm64 架构\033[0m"
		rm -rf ${TMPDIR}/core_new
		rm -rf ${TMPDIR}/core_new.tar.gz
	;;
	esac
}
# 内核选择菜单
setcore() {
    while true; do
        crashcore=singbox
        zip_type=tar.gz
        [ -z "$cpucore" ] && check_cpucore
        echo "-----------------------------------------------"
        echo -e "当前内核：\033[42;30m $crashcore \033[47;30m$core_v\033[0m"
        echo -e "当前系统处理器架构：\033[32m $cpucore \033[0m"
        echo "-----------------------------------------------"
        echo -e " 1 \033[32m更新官方内核\033[0m\t> \033[32m$singbox_v\033[0m"
        echo "-----------------------------------------------"
        echo " 0 返回上级菜单"
        read -p "请输入对应数字 > " num
        case "$num" in
        "" | 0)
            break
            ;;
        1)
            getcore
            break
            ;;
        *)
            errornum
            sleep 1
            break
            ;;
        esac
    done
}

#数据库
getgeo(){ #下载Geo文件
	#生成链接
	echo "-----------------------------------------------"
	echo "正在从服务器获取数据库文件…………"
	get_bin "$TMPDIR"/${geoname} bin/geodata/$geotype
	if [ "$?" = "1" ];then
		echo "-----------------------------------------------"
		echo -e "\033[31m文件下载失败！\033[0m"
		error_down
	else
		echo "$geoname" | grep -Eq '.mrs|.srs|.tar.gz' && {
			geofile='ruleset/'
			[ ! -d "$BINDIR"/ruleset ] && mkdir -p "$BINDIR"/ruleset
		}
		if echo "$geoname" | grep -Eq '.tar.gz';then
			tar -zxf "$TMPDIR"/${geoname} ${tar_para} -C "$BINDIR"/${geofile} > /dev/null
			[ $? -ne 0 ] && echo "文件解压失败！" && rm -rf "$TMPDIR"/${geoname} && exit 1
			rm -rf "$TMPDIR"/${geoname}
		else
			mv -f "$TMPDIR"/${geoname} "$BINDIR"/${geofile}${geoname}
		fi
		echo "-----------------------------------------------"
		echo -e "\033[32m$geotype数据库文件下载成功！\033[0m"
		geo_v="$(echo $geotype | awk -F "." '{print $1}')_v"
		setconfig $geo_v $GeoIP_v
	fi
	sleep 1
}

setgeo() {
	while true; do
		. $CFG_PATH > /dev/null
		echo "-----------------------------------------------"
		echo -e "\033[36m请选择需要更新的Geo数据库文件：\033[0m"
		echo -e "在线数据库最新版本（本项目自托管，随仓库更新）：\033[32m$GeoIP_v\033[0m"
		echo "-----------------------------------------------"
		echo -e " 1 CN-IP绕过文件(约0.1mb)	\033[33m$china_ip_list_v\033[0m"
		echo -e " 2 CN-IPV6绕过文件(约30kb)	\033[33m$china_ipv6_list_v\033[0m"
		echo "-----------------------------------------------"
		echo -e " 3 \033[31m清理数据库文件\033[0m"
		echo " 0 返回上级菜单"
		echo "-----------------------------------------------"
		read -p "请输入对应数字 > " num
		case "$num" in
		""|0)
			break
		;;
		1)
			geotype=china_ip_list.txt
			geoname=cn_ip.txt
			getgeo
		;;
		2)
			geotype=china_ipv6_list.txt
			geoname=cn_ipv6.txt
			getgeo
		;;
		3)
			echo "-----------------------------------------------"
			echo -e "\033[33m这将清理$CRASHDIR目录及/ruleset目录下所有数据库文件！\033[0m"
			echo -e "\033[36m清理后启动服务即可自动下载所需文件~\033[0m"
			echo "-----------------------------------------------"
			read -p "确认清理？[1/0] > " res
			[ "$res" = '1' ] && {
				for file in cn_ip.txt cn_ipv6.txt geoip.db geosite.db;do
					rm -rf $CRASHDIR/$file
				done
				for var in china_ip_list_v china_ipv6_list_v;do
					setconfig $var
				done
				rm -rf $CRASHDIR/ruleset/*
				echo -e "\033[33m所有数据库文件均已清理！\033[0m"
				sleep 1
			}
		;;
		*)
			errornum
			sleep 1
			break
		;;
	esac
done
}
