#!/bin/sh
# Copyright (C) zhemed
# 安装初始化：仅适用于本机 iKuai（通用 init、iptables、Tproxy、仅劫持局域网）

#确认安装目录（由 install.sh 传入；直接执行时使用脚本所在目录）
[ -z "$CRASHDIR" ] && CRASHDIR=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$CRASHDIR"

CFG_PATH="$CRASHDIR"/configs/ShellCrash.cfg
. "$CRASHDIR"/libs/set_config.sh
. "$CRASHDIR"/libs/set_profile.sh

#配置文件
mkdir -p "$CRASHDIR"/configs
[ -f "$CFG_PATH" ] || echo '#ShellCrash配置文件，不明勿动！' >"$CFG_PATH"

#脚本解释器与授权
command -v bash >/dev/null 2>&1 && shtype=bash
[ -x /bin/ash ] && shtype=ash
for file in start.sh menu.sh starts/bfstart.sh starts/afstart.sh starts/fw_stop.sh; do
    sed -i "s|/bin/sh|/bin/$shtype|" "$CRASHDIR/$file" 2>/dev/null
    chmod +x "$CRASHDIR/$file" 2>/dev/null
done

#版本号
[ -f "$CRASHDIR"/version ] && version=$(cat "$CRASHDIR"/version)
setconfig versionsh_l "$version"

#运行目录与执行参数
[ ! -f "$CRASHDIR"/configs/command.env ] && {
    TMPDIR='/tmp/ShellCrash'
    BINDIR="$CRASHDIR"
    touch "$CRASHDIR"/configs/command.env
    setconfig TMPDIR "$TMPDIR" "$CRASHDIR"/configs/command.env
    setconfig BINDIR "$BINDIR" "$CRASHDIR"/configs/command.env
}
COMMAND='"$TMPDIR/CrashCore run -D $BINDIR -C $TMPDIR/jsons"'
setconfig COMMAND "$COMMAND" "$CRASHDIR"/configs/command.env

#本项目固定配置：iptables + Tproxy + 仅劫持局域网 + 官方 sing-box
setconfig firewall_mod iptables
setconfig redir_mod Tproxy模式
setconfig firewall_area 1
setconfig crashcore singbox
setconfig dns_mod mix
#默认启用 CN-IP 直连
setconfig cn_ip_route ON
#自动识别并启用IPv6
[ -n "$(ip a 2>&1 | grep -w 'inet6' | grep -E 'global' | sed 's/.*inet6.//g' | sed 's/scope.*$//g')" ] && {
	setconfig ipv6_redir ON
	setconfig ipv6_support ON
	setconfig ipv6_dns ON
	setconfig cn_ipv6_route ON
}
#确保IPv4转发已开启
[ "$(cat /proc/sys/net/ipv4/ip_forward 2>/dev/null)" = "0" ] && sysctl -w net.ipv4.ip_forward=1 >/dev/null 2>&1

#更新源（安装来源）
[ -n "$url" ] && setconfig update_url "$url"

#环境变量与快捷命令
profile=/etc/profile
if [ -n "$profile" ]; then
    touch "$profile" 2>/dev/null
    set_profile "$profile"
    setconfig my_alias "$my_alias"
    if [ -n "$my_alias" ] && [ -d /usr/local/bin ]; then
        cat > "/usr/local/bin/$my_alias" <<EOF
#!/bin/sh
exec bash "$CRASHDIR/menu.sh" "\$@"
EOF
        chmod +x "/usr/local/bin/$my_alias"
    fi
else
    echo -e "\033[33m无法写入环境变量！请检查安装权限！\033[0m"
    exit 1
fi

#准备运行目录
mkdir -p "$CRASHDIR"/jsons
mkdir -p "$CRASHDIR"/ruleset
#安装包根目录的公共列表归位
for file in fake_ip_filter mac fake_ip_filter.list fallback_filter.list; do
    mv -f "$CRASHDIR"/"$file" "$CRASHDIR"/configs/"$file" 2>/dev/null
done
#清理安装包缓存
rm -rf /tmp/*rash*gz

echo -e "\033[32m脚本初始化完成,请输入\033[30;47m $my_alias \033[0;33m命令开始使用！\033[0m"
