#!/bin/sh
# Copyright (C) zhemed

#卸载
uninstall() {
    read -p "确认卸载ShellCrash？(警告：该操作不可逆！)[1/0] > " res
    if [ "$res" = '1' ]; then
        #停止服务并关闭自启
        "$CRASHDIR"/start.sh stop 2>/dev/null
        #移除安装目录
        if [ -n "$CRASHDIR" ] && [ "$CRASHDIR" != '/' ]; then
            read -p "是否保留脚本配置及订阅文件？[1/0] > " res
            if [ "$res" = '1' ]; then
                mv -f "$CRASHDIR"/configs /tmp/ShellCrash/configs_bak
                mv -f "$CRASHDIR"/jsons /tmp/ShellCrash/jsons_bak
                rm -rf "$CRASHDIR"/*
                mv -f /tmp/ShellCrash/configs_bak "$CRASHDIR"/configs
                mv -f /tmp/ShellCrash/jsons_bak "$CRASHDIR"/jsons
            else
                rm -rf "$CRASHDIR"
            fi
        else
            echo -e "\033[31m环境变量配置有误，请尝试手动移除安装目录！\033[0m"
            sleep 1
        fi
        #移除环境变量与快捷命令
        sed -i "/alias $my_alias=*/"d /etc/profile 2>/dev/null
        sed -i '/alias crash=*/'d /etc/profile 2>/dev/null
        sed -i '/export CRASHDIR=*/'d /etc/profile 2>/dev/null
        sed -i '/all_proxy/'d /etc/profile 2>/dev/null
        sed -i '/ALL_PROXY/'d /etc/profile 2>/dev/null
        rm -rf /tmp/ShellCrash
        rm -f /usr/local/bin/crash /usr/local/bin/sc /usr/local/bin/mm 2>/dev/null
        echo "-----------------------------------------------"
        echo -e "\033[36m已卸载ShellCrash相关文件！有缘再会！\033[0m"
        echo -e "\033[33m请手动关闭当前窗口以重置环境变量！\033[0m"
        echo "-----------------------------------------------"
        exit
    else
        echo -e "\033[31m操作已取消！\033[0m"
    fi
}
