#!/bin/sh
# Copyright (C) zhemed

[ -n "$__IS_MODULE_1_START_LOADED" ] && return
__IS_MODULE_1_START_LOADED=1

#启动相关
startover() {
    echo -ne "                                   \r"
    echo -e "\033[32m服务已启动！\033[0m"
    return 0
}
start_core() {
    core_config="$CRASHDIR"/jsons/config.json
    echo "-----------------------------------------------"
    if [ -s $core_config -o -n "$Url" -o -n "$Https" ]; then
        "$CRASHDIR"/start.sh start
        #等待服务启动（最多15秒）
        i=1
        while [ -z "$(pidof CrashCore)" -a "$i" -lt 15 ]; do
            sleep 1
            i=$((i + 1))
        done
        [ -n "$(pidof CrashCore)" ] && startover
    else
        echo -e "\033[31m没有找到${crashcore}配置文件，请先导入配置文件！\033[0m"
        . "$CRASHDIR"/menus/6_core_config.sh && set_core_config
    fi
}
start_service() {
    start_core
}
