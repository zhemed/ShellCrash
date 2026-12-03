. "$CRASHDIR"/libs/web_get.sh

#本项目托管的sing-box核心、数据库及版本文件固定到已发布提交地址，避免分支缓存导致拉不到最新文件。
#该提交号由 tools/pack.sh 在打包时自动注入（取打包时的 HEAD），无需手工维护。
core_assets_commit=

get_bin() { #专用于项目内部文件的下载
    [ -z "$update_url" ] && update_url=https://raw.githubusercontent.com/zhemed/ShellCrash/main
    case "$2" in
        bin/singbox/*|bin/geodata/*|bin/version)
            [ -n "$core_assets_commit" ] && bin_url="https://raw.githubusercontent.com/zhemed/ShellCrash/$core_assets_commit/$2" || bin_url="$update_url/$2"
            webget "$1" "$bin_url" "$3" "$4" "$5" "$6" && return 0
            ;;
    esac
    bin_url="$update_url/$2"
    webget "$1" "$bin_url" "$3" "$4" "$5" "$6"
}
