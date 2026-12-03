# ShellCrash 开机自启（iKuai 通用 init）

本版本只服务本机 iKuai（arm64，`/init` 为自定义 bash init），不再包含 systemd / procd / OpenRC
等系统守护进程适配，也不使用 cron 守护进程。

## 1. 平台契约

平台 init（iKuai 的 `/init`）在开机流程中调用一次：

```sh
for d in /usr/share/ShellCrash; do
    if [ -x "$d/start.sh" ] && [ ! -f "$d/.dis_startup" ]; then
        "$d/start.sh" start >/tmp/ShellCrash-boot.log 2>&1 &
        break
    fi
done
```

约定：

- 调用前检查 `$CRASHDIR/.dis_startup`，存在则跳过（尊重“禁止自启”）；
- `start.sh start` 可重复调用（会先停旧实例）；
- 启动方式为 legacy 方式，内核在后台运行。

## 2. 自启状态检测

`check_autostart` 只按实际机制判断：

1. 存在 `$CRASHDIR/.dis_startup` → 未设置（已显式禁止）；
2. 平台启动钩子（自动探测 `/init`、`/etc/rc.local`、`/etc/init.d/rcS`，或配置项
   `boot_hook` 指定的文件）中存在 `ShellCrash` 调用 → 已设置。

菜单「4 启动设置」：

| 项 | 说明 |
|---|---|
| 1 开机启动 | 允许/禁止自启；禁止时写入 `.dis_startup` |
| 2 自启延时 | 启动后延迟 N 秒再拉起服务（`start_delay`） |
| 3 平台启动钩子 | 指定 `boot_hook` 文件；ShellCrash 会在其中维护受管启动块 |

## 3. boot_hook（可选）

若平台 init 不是 `/init`，或希望由 ShellCrash 维护启动块，可在「启动设置 → 3」指定一个文件：

- “允许开机启动”时：文件中已有 ShellCrash 调用则复用，否则在文件末尾写入受管块
  （以 `# >>> ShellCrash autostart >>>` 标记）；
- “禁止开机启动”时：只移除受管块，同时写入 `.dis_startup`；平台自己的调用不会被删除；
- 该文件必须是平台 init 实际会执行到的脚本；若文件末尾有 `exec` 语句，需要把启动块放在
  `exec` 之前。

iKuai 的 `/init` 已直接包含启动调用，因此通常不需要配置 `boot_hook`，ShellCrash 会自动识别。

## 4. 相关文件

- `scripts/libs/check_platform.sh`（启动钩子探测与维护）
- `scripts/starts/check_network.sh`（开机首次启动前的网络就绪检查，固定启用）
- `scripts/libs/check_autostart.sh`（自启状态检测）
- `scripts/menus/4_setboot.sh`（启动设置菜单）
- `scripts/start.sh`（`start` / `stop` / `restart`）
