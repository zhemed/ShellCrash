# ShellCrash 开机自启与通用 init 平台适配

本文说明 ShellCrash 如何判断运行环境、如何配置开机自启，以及在
**没有 systemd / procd / OpenRC 等系统守护进程**的平台上（例如 iKuai
的 `/init` 自定义 bash init）如何接入。

## 1. 运行环境识别

`scripts/libs/check_platform.sh` 提供统一识别（各脚本复用）：

| 变量/函数 | 说明 |
|---|---|
| `is_root` | `ON`/`OFF`，**按 `id -u` 判定**。不使用 `$USER`/`$LOGNAME`——登录会话可能污染它们（例如 iKuai 以 `sshd` 登录但 uid 为 0） |
| `init_sys` | `systemd` / `procd` / `openrc` / `generic`（其他或自定义 init） |
| `boot_hook` | 配置项：平台启动脚本路径，可为空 |
| `boot_hook_get` | 返回实际使用的启动钩子文件：配置项优先；`generic` 平台在未配置时自动探测 `/init`、`/etc/init.d/rcS`、`/etc/rc.local` 中是否已有 ShellCrash 调用 |
| `boot_hook_detected` | 启动钩子中是否已有 ShellCrash 启动调用 |
| `boot_hook_add` / `boot_hook_del` | 在配置的 `boot_hook` 文件中写入/移除 ShellCrash 受管启动块 |

## 2. 自启优先级

`scripts/libs/check_autostart.sh` 按实际生效的机制判断，不再仅凭
`start_old=ON` 认定“已设置”：

1. 存在 `$CRASHDIR/.dis_startup` → 用户显式禁止，判定为未设置；
2. 平台启动钩子中已有 ShellCrash 调用 → 已设置；
3. `start_old=ON`（保守模式）→ 检查 crontab 中确有 `start_legacy_wd.sh` 守护行；
4. 系统守护进程：`systemd` 服务 enabled / `procd` 的 `/etc/rc.d` 链接 /
   `openrc` 的 `rc-update` 记录。

## 3. 通用 init 平台契约

平台只需要在开机流程中调用一次：

```sh
/usr/share/ShellCrash/start.sh start
```

并遵守约定：

- `start.sh start` 会检测 `.dis_startup` 之外的全部逻辑，可重复调用（会先停旧实例）；
- 平台应在调用前检查 `$CRASHDIR/.dis_startup` 是否存在，存在则跳过（尊重“禁止自启”）；
- 调用时机由平台决定（建议 WAN/DHCP 就绪后），ShellCrash 不再依赖 cron。

iKuai 示例（`/init` 中）：

```sh
for d in /usr/share/ShellCrash /etc/ShellCrash; do
    if [ -x "$d/start.sh" ] && [ ! -f "$d/.dis_startup" ]; then
        "$d/start.sh" start >/tmp/ShellCrash-boot.log 2>&1 &
        break
    fi
done
```

满足以上条件时，ShellCrash 会自动识别到该钩子（`generic` 平台自动探测
`/init`），菜单“启动设置”显示“已设置开机启动”，关闭自启只需写入
`.dis_startup` 标记。

## 4. 平台启动钩子（boot_hook）

如果平台的 init 脚本不是 `/init`、或希望由 ShellCrash 维护启动块，可在
`启动设置 → 7 平台启动钩子` 中指定一个文件（写入配置项 `boot_hook`）：

- “允许开机启动”时：若文件中已有 ShellCrash 调用则直接复用；否则在文件
  末尾写入受管块（以 `# >>> ShellCrash autostart >>>` 标记）；
- “禁止开机启动”时：只移除受管块，同时写入 `.dis_startup`；平台自己的
  调用不会被删除；
- 注意：该文件必须是平台 init **实际会执行到**的脚本；若文件末尾有
  `exec` 语句，自动追加的块不会被执行，需要把启动块放在 `exec` 之前。

## 5. cron 适配

`scripts/libs/set_cron.sh` 的识别规则：

- 任务文件按 `id -un` 判定（不用 `$USER`），root 即 `/etc/crontabs/root` 一类路径；
- 目录探测顺序：`crond -h` 的 `Default:` > `/etc/crontabs` >
  `/etc/storage/cron/crontabs` > `/var/spool/cron/crontabs` > `/var/spool/cron`；
- 不依赖 `crond -h` / `crontab -h` 的能力判断（BusyBox 可能不支持）；
- 写入后依次尝试 `cru` 重载、向 `crond` 发 `SIGHUP`，都不可用时提示
  “请重启 crond 或设备后生效”；
- 保守模式下 cron 不可用时，服务启动会记录日志提示“保守模式可能无法自动拉起服务”。
- 保守模式下的“允许/禁止开机启动”会同步增删 crontab 中的
  `start_legacy_wd.sh shellcrash` 守护行，禁止后 crond 不会再拉起服务。
- 无系统守护进程的平台首次安装时，`init.sh` 默认开启保守模式（`start_old=已开启`）；
  **覆盖安装/升级时保留用户已有的 `start_old` 设置**，不会把已关闭的保守模式改回来。

## 6. 相关文件

- `scripts/libs/check_platform.sh`
- `scripts/libs/check_autostart.sh`
- `scripts/libs/set_cron.sh`
- `scripts/menus/4_setboot.sh`
- `scripts/start.sh`
