# ShellCrash（自维护精简版）

基于 ShellCrash 1.9.4 的自维护版本，使用 **官方 sing-box** 内核，固定 **Tproxy 模式 + iptables**，**仅劫持局域网流量**。

> 与上游版本的区别：不提供 Clash / Meta / SingBoxR 内核，不包含 Redir / 混合 / Tun / 旁路转发模式，不包含内置面板与 Docker 部署。

## 特性

- 官方 SagerNet sing-box 内核（1.13.18，amd64 / arm64）
- Tproxy 透明代理（TCP + UDP），iptables 后端
- 仅劫持局域网流量（不改本机流量、无旁路由转发）
- 支持 IPv6、CN-IP 绕过、QUIC 过滤、容器/虚拟机网段劫持
- 支持 Clash API，可自行接入在线面板
- 开机自启：systemd / procd / OpenRC / 平台自定义 init（如 iKuai 的 `/init`）
- 内核、CN-IP、规则集等资源均由本仓库托管，更新源固定为本仓库

## 环境要求

- **root 权限（uid = 0）**
- 依赖：`curl` 或 `wget`、`tar`、`gzip`；`iptables`（需 TPROXY 模块）、`ipset`；可选 `cron`、`netstat`
- shell：`bash` 或 `ash`

> **关于 root**：本机（iKuai KVM）SSH 登录用户是 `sshd`，但 uid 为 0，**没有 sudo、也没有 root 账号**。直接在当前登录会话里粘贴执行即可，**不需要** `sudo -i`、`su` 或切换用户。
> 标准 Linux 设备请确保以 uid=0 的用户执行（脚本会检查 `id -u`）。

## 安装

### GitHub 直连（主源，推荐）

```sh
export url='https://raw.githubusercontent.com/zhemed/ShellCrash/main' && bash -c "$(curl -kfsSl $url/install.sh)" && . /etc/profile &> /dev/null
```

### jsDelivr CDN（备用源）

```sh
export url='https://fastly.jsdelivr.net/gh/zhemed/ShellCrash@main' && bash -c "$(curl -kfsSl $url/install.sh)" && . /etc/profile &> /dev/null
```

> jsDelivr 有 CDN 缓存，版本更新可能滞后；安装后 `update_url` 会指向本次使用的安装源。

### 无 curl 时（wget）

```sh
export url='https://raw.githubusercontent.com/zhemed/ShellCrash/main' && wget -q --no-check-certificate -O /tmp/install.sh $url/install.sh && bash /tmp/install.sh && . /etc/profile &> /dev/null
```

安装过程中按提示选择：

1. 安装目录（如 `/usr/share/ShellCrash`）
2. 命令别名（`crash` / `sc` / `mm` 或自定义）

## 使用

```sh
crash        # 进入对话菜单（按安装时选择的别名调用）
crash -h     # 查看帮助
```

首次进入会有新手引导，选择「路由设备配置局域网透明代理」即可完成 Tproxy 模式初始化。

配置文件目录：安装时选择的 `$CRASHDIR`（如 `/usr/share/ShellCrash`）。

## 开机自启

- 系统有 systemd / procd / OpenRC：菜单「4 启动设置」中启用；
- 无系统守护进程的平台（如 iKuai 的 `/init`）：由平台 init 调用

  ```sh
  "$CRASHDIR"/start.sh start
  ```

  ShellCrash 会自动识别该启动钩子（也支持在「启动设置 → 7 平台启动钩子」中指定 `boot_hook` 文件）。
  平台约定与 `.dis_startup` 语义见 [docs/autostart.md](docs/autostart.md)。

## 更新 / 卸载

菜单「9 更新与支持」：

- 更新管理脚本、内核、数据库文件
- 切换安装源
- 卸载 ShellCrash

## 与上游版本的差异

| 项 | 本版本 | 上游 |
|---|---|---|
| 内核 | 仅官方 sing-box | Clash / Meta / SingBoxR / sing-box |
| 代理模式 | 仅 Tproxy（iptables） | Redir / 混合 / Tproxy / Tun / 旁路转发 |
| 劫持范围 | 仅局域网 | 本机 / 局域网+本机 / 纯净模式 / 主-旁转发 |
| 内置面板 | 无（可用 Clash API 接入在线面板） | 部分版本带面板 |
| 资源托管 | 全部自托管于本仓库 | 依赖上游/第三方源 |

## 开发与打包

运行时脚本位于 `scripts/`，安装包 `ShellCrash.tar.gz` 由打包脚本生成：

```sh
./tools/pack.sh
```

打包会自动完成：合并 `scripts/` 与公共列表/数据文件、注入内核资产的固定提交号、语法检查、确定性压缩。
更新内核或数据库时，先更新 `bin/` 与 `bin/version`，再执行打包并提交。

## 许可

GPLv3，见 [LICENSE.txt](LICENSE.txt)。
