#!/bin/sh
# Copyright (C) zhemed
# 启动设置：开机自启（通用 init 启动钩子）、自启延时、平台启动钩子、自启网络检查

[ -n "$__IS_MODULE_4_SETBOOT_LOADED" ] && return
__IS_MODULE_4_SETBOOT_LOADED=1

[ -n "$CRASHDIR" ] && . "$CRASHDIR"/libs/check_platform.sh 2>/dev/null

allow_autostart() {
    ok=1
    # 平台 init 已有调用时直接视为已设置；否则向配置的 boot_hook 写入受管启动块
    if boot_hook_detected; then
        ok=0
    elif [ -n "$boot_hook" ] && boot_hook_add; then
        ok=0
    fi
    [ "$ok" = 0 ] && rm -rf "$CRASHDIR"/.dis_startup
    return $ok
}

disable_autostart() {
    [ -n "$boot_hook" ] && boot_hook_del
    touch "$CRASHDIR"/.dis_startup
}

# 启动设置菜单
setboot() {
    while true; do
        [ -z "$start_delay" -o "$start_delay" = 0 ] && delay=未设置 || delay="${start_delay}秒"
        check_autostart && auto_set="\033[33m禁止" || auto_set="\033[32m允许"
        [ -z "$network_check" ] && network_check=ON
        bh_file="$(boot_hook_get 2>/dev/null)"
        [ -z "$bh_file" ] && bh_file="未检测到"
        echo "-----------------------------------------------"
        echo -e "\033[30;47m欢迎使用启动设置菜单：\033[0m"
        echo "-----------------------------------------------"
        echo -e " 1 ${auto_set}\033[0mShellCrash开机启动"
        echo -e " 2 设置自启延时:	\033[36m$delay\033[0m	————用于解决自启后服务受限"
        echo -e " 3 平台启动钩子:	\033[36m$bh_file\033[0m	————通用init平台可指定启动脚本"
        echo -e " 4 自启网络检查:	\033[36m$network_check\033[0m	————禁用则跳过自启时网络检查"
        echo "-----------------------------------------------"
        echo -e " 0 \033[0m返回上级菜单\033[0m"
        read -p "请输入对应数字 > " num
        echo "-----------------------------------------------"
        case "$num" in
        "" | 0)
            break
            ;;
        1)
            if check_autostart; then
                disable_autostart
                echo -e "\033[33m已禁止ShellCrash开机启动！\033[0m"
            elif allow_autostart; then
                echo -e "\033[32m已设置ShellCrash开机启动！\033[0m"
            else
                echo -e "\033[31m未能自动设置开机启动：未检测到 ShellCrash 启动钩子。\033[0m"
                echo -e "\033[33m请让平台 init 调用 $CRASHDIR/start.sh start，或在本菜单第 3 项指定 boot_hook 文件。\033[0m"
            fi
            sleep 1
            ;;
        2)
            echo -e "\033[33m如果你的设备启动后可以正常使用，则无需设置！！\033[0m"
            echo -e "\033[36m推荐设置为30~120秒之间，请根据设备问题自行试验\033[0m"
            read -p "请输入启动延迟时间(0~300秒) > " sec
            case "$sec" in
            [0-9] | [0-9][0-9] | [0-2][0-9][0-9] | 300)
                start_delay=$sec
                setconfig start_delay $sec
                echo -e "\033[32m设置成功！\033[0m"
                ;;
            *)
                echo -e "\033[31m输入有误，或超过300秒，请重新输入！\033[0m"
                ;;
            esac
            sleep 1
            ;;
        3)
            echo -e "\033[36m当前启动钩子：$bh_file\033[0m"
            echo -e "\033[33mShellCrash 会在该文件末尾维护受管启动块，平台 init 需执行到该文件。\033[0m"
            read -p "输入 boot_hook 文件路径（0 清除，直接回车取消）> " bh
            case "$bh" in
            '')
                ;;
            0)
                setconfig boot_hook
                boot_hook=''
                echo -e "\033[32m已清除启动钩子配置！\033[0m"
                ;;
            *)
                if [ -f "$bh" ]; then
                    setconfig boot_hook "$bh"
                    boot_hook="$bh"
                    [ -w "$bh" ] && echo -e "\033[32m已设置启动钩子：$bh\033[0m" || echo -e "\033[33m已设置，但文件不可写，只能检测不能写入！\033[0m"
                else
                    echo -e "\033[31m文件不存在：$bh\033[0m"
                fi
                ;;
            esac
            sleep 1
            ;;
        4)
            echo -e "\033[33m如果你的设备启动后可以正常使用，则无需变更设置！！\033[0m"
            echo -e "\033[36m禁用时，如果使用了rule-set等在线规则，则可能会因无法联网而导致启动失败！\033[0m"
            echo -e "\033[32m启用时，会导致部分性能较差或者拨号较慢的设备可能会因查询超时导致启动失败！\033[0m"
            read -p "是否切换？(1/0) > " res
            [ "$res" = '1' ] && {
                if [ "$network_check" = "OFF" ]; then
                    network_check=ON
                else
                    network_check=OFF
                fi
                setconfig network_check "$network_check"
            }
            sleep 1
            ;;
        *)
            errornum
            sleep 1
            break
            ;;
        esac
    done
}
