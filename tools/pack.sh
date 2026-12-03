#!/bin/sh
# ShellCrash 运行包打包脚本
# 用法：tools/pack.sh [commit]
#   commit：内核/数据库资产的固定提交号，默认为当前 HEAD
# 产物：仓库根目录 ShellCrash.tar.gz（可重复构建，内容确定）
set -eu

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"

COMMIT=${1:-$(git rev-parse HEAD)}
OUT=${OUT:-ShellCrash.tar.gz}

die() { echo "打包失败：$*" >&2; exit 1; }

# 固定提交号必须指向包含当前资产的真实提交，因此资产目录不允许有未提交改动
[ -z "$(git status --porcelain -- bin rules public version)" ] || die "bin/、rules/、public/、version 存在未提交改动，请先提交后再打包"
for cmd in git tar gzip; do
    command -v "$cmd" >/dev/null 2>&1 || die "缺少命令：$cmd"
done

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# 1. 运行时脚本：scripts/ 内容直接作为包根目录
cp -a scripts/. "$TMP"/

# 2. 公共列表与数据文件（与 install.sh/init.sh 既有约定一致）
cp -f public/fake_ip_filter.list "$TMP"/fake_ip_filter.list
cp -f public/fallback_filter.list "$TMP"/fallback_filter.list
cp -f public/servers.list "$TMP"/servers.list
cp -f public/task.list "$TMP"/task.list
cp -f rules/singbox_providers/singbox_providers.list "$TMP"/singbox_providers.list
cp -f bin/geodata/china_ip_list.txt "$TMP"/cn_ip.txt
cp -f bin/geodata/china_ipv6_list.txt "$TMP"/cn_ipv6.txt
cp -f version "$TMP"/version

# 3. 注入资产固定提交号（运行包内的 web_get_bin.sh 使用该值拉取内核/数据库）
sed -i "s|^core_assets_commit=.*|core_assets_commit=$COMMIT|" "$TMP"/libs/web_get_bin.sh
grep -qx "core_assets_commit=$COMMIT" "$TMP"/libs/web_get_bin.sh || die "固定提交号注入失败"

# 4. 语法检查
for f in $(find "$TMP" -type f -name '*.sh'); do
    bash -n "$f" || die "语法错误：$f"
done

# 5. 权限：包内脚本统一设为可执行
find "$TMP" -type f -name '*.sh' -exec chmod 755 {} +

# 6. 确定性打包（固定排序/属主/时间戳，重复打包结果一致）
(
    cd "$TMP"
    tar --sort=name --owner=0 --group=0 --numeric-owner --mtime='@1704067200' -cf - *
) | gzip -9n > "$OUT.tmp"
mv -f "$OUT.tmp" "$OUT"

echo "打包完成：$OUT"
echo "  - 文件数：$(tar -tzf "$OUT" | wc -l)"
echo "  - 资产固定提交号：$COMMIT"
echo "  - 校验和：$(sha256sum "$OUT" 2>/dev/null | cut -d' ' -f1)"
