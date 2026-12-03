# ShellCrash（自维护精简版）

基于 ShellCrash 1.9.4 的 iKuai 专用自维护版本（版本号 1.9.4-ikuai），使用 **官方 sing-box（Linux musl 静态构建）** 内核，固定 **Tproxy 模式 + iptables**，**仅劫持局域网流量**。

> 与上游版本的区别：不提供 Clash / Meta / SingBoxR 内核，不包含 Redir / 混合 / Tun / 旁路转发模式，不包含内置面板与 Docker 部署。

## 特性

- 仅服务本机 iKuai（arm64，musl 用户态），官方 SagerNet sing-box 内核（1.13.18，linux-arm64-musl 静态构建，无运行库依赖）
- Tproxy 透明代理（TCP + UDP），iptables 后端
- 仅劫持局域网流量（不改本机流量、无旁路由转发）
- 支持 IPv6、CN-IP 绕过、QUIC 过滤
- 与 iKuai 平台集成：`/init` 启动钩子，按平台约定开机自启
- 开机自启：平台 init 调用 `start.sh start`（iKuai 的 `/init`），尊重 `.dis_startup`
- 内核、CN-IP、规则集等资源均由本仓库托管，更新源固定为本仓库

## 环境要求

- **root 权限（uid = 0）**
- 依赖：`curl` 或 `wget`、`tar`、`gzip`；`iptables`（需 TPROXY 模块）、`ipset`；可选 `netstat`
- shell：`bash` 或 `ash`

> **关于 root**：本机（iKuai KVM）SSH 登录用户是 `sshd`，但 uid 为 0，**没有 sudo、也没有 root 账号**。直接在当前登录会话里粘贴执行即可，**不需要** `sudo -i`、`su` 或切换用户。
> 标准 Linux 设备请确保以 uid=0 的用户执行（脚本会检查 `id -u`）。

## 安装

### GitHub 直连

```sh
export url='https://raw.githubusercontent.com/zhemed/ShellCrash/main' && bash -c "$(curl -kfsSl $url/install.sh)" && . /etc/profile &> /dev/null
```

### 备用镜像（无法直连 GitHub 时）

```sh
export url='https://zrco.cc/gh/zhemed/ShellCrash/main' && bash -c "$(curl -kfsSl $url/install.sh)" && . /etc/profile &> /dev/null
```

> 该镜像由本项目自建，仅反代本仓库的 GitHub raw 内容；安装后 `update_url` 会指向镜像，更新与内核/数据库下载同样走镜像。

### 无 curl 时（wget）

```sh
export url='https://raw.githubusercontent.com/zhemed/ShellCrash/main' && wget -q --no-check-certificate -O /tmp/install.sh $url/install.sh && bash /tmp/install.sh && . /etc/profile &> /dev/null
```

安装脚本固定使用：

- 安装目录：`/usr/share/ShellCrash`（可用环境变量 `CRASHDIR` 覆盖）
- 命令别名：默认 `sc`（可用环境变量 `my_alias` 覆盖，如 `my_alias=crash`）

## 使用

```sh
crash        # 进入对话菜单（按安装时选择的别名调用）
crash -h     # 查看帮助
```

安装后 Tproxy + iptables + 仅劫持局域网的配置已自动完成，导入配置文件（菜单 5）后启动即可。

配置文件目录：安装时选择的 `$CRASHDIR`（如 `/usr/share/ShellCrash`）。

## 开机自启

- 平台 init 调用

  ```sh
  "$CRASHDIR"/start.sh start
  ```

  ShellCrash 会自动识别该启动钩子（也支持在「启动设置 → 3 平台启动钩子」中指定 `boot_hook` 文件）。
  平台约定与 `.dis_startup` 语义见 [docs/autostart.md](docs/autostart.md)。

## 更新 / 卸载

菜单「6 更新与支持」：

- 更新管理脚本、内核、数据库文件
- 卸载 ShellCrash

## 与上游版本的差异

| 项 | 本版本 | 上游 |
|---|---|---|
| 内核 | 仅官方 sing-box（musl 静态构建） | Clash / Meta / SingBoxR / sing-box |
| 代理模式 | 仅 Tproxy（iptables） | Redir / 混合 / Tproxy / Tun / 旁路转发 |
| 劫持范围 | 仅局域网 | 本机 / 局域网+本机 / 纯净模式 / 主-旁转发 |
| 内置面板 | 无（无内置面板与 Clash API） | 部分版本带面板 |
| 架构 | 仅 arm64 | 多架构 |
| 附加功能 | 无 TG Bot / DDNS / 网关分享 / 定时任务 | 视版本而定 |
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
