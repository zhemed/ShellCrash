#日志工具
#$1日志内容$2显示颜色$3是否推送(保留参数)$4是否覆盖上一条
logger() {
	TMPDIR=/tmp/ShellCrash
    [ -n "$2" -a "$2" != 0 ] && printf "\033[%sm%s\033[0m\n" "$2" "$1"
    log_text="$(date "+%G-%m-%d_%H:%M:%S")~$1"
	[ "$4" = on ] && sed -i "/$1/d" "$TMPDIR"/ShellCrash.log
    echo "$log_text" >>"$TMPDIR"/ShellCrash.log
    [ "$(wc -l "$TMPDIR"/ShellCrash.log | awk '{print $1}')" -gt 199 ] && sed -i '1,20d' "$TMPDIR"/ShellCrash.log
}
