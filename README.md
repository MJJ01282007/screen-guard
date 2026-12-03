# screen-guard · Windows 屏幕与输入守护工具集

一套给 Windows 用的**纯 PowerShell + VBScript** 小工具，拷走就能用。给谁用：经常拿笔记本开会/投屏的人、录屏时不想被通知弹窗打扰的人、擦键盘时需要临时锁住输入的人、远程桌面断开后想让屏幕别一直亮着的人。

它解决几件日常烦人的事：开会时一键黑屏、笔记本合盖不想睡、远程桌面断开后屏幕还亮着、热键守护进程莫名其妙挂了。

不装任何软件，不写注册表（除了一个可选的电源项备份/恢复），拷走就用。

## 工具清单

| 文件 | 干什么 |
|---|---|
| `blackout.ps1` / `blackout.vbs` | **一键黑屏**：把屏幕变成纯黑但系统不睡眠，敲任意键或点鼠标恢复。开会投屏、临时离座用 |
| `blackout-dim.vbs` | 黑屏的柔和版：降到最低亮度而不是纯黑 |
| `toggle-blackout.ps1` | 黑屏开关切换（同一个热键按两次回到原状） |
| `monitor-off.ps1` / `monitor-on.ps1` | 只关显示器 / 只开显示器（走 `SendMessage`，不动系统电源状态） |
| `keep-awake.ps1` | 阻止息屏，用 `SetThreadExecutionState`，退出即恢复 |
| `input-guard.ps1` | 输入守卫：指定时间内屏蔽键鼠（清洁键盘、擦屏幕时用） |
| `hotkey-daemon.ps1` | 热键守护：注册全局热键并常驻，收到就调其它脚本 |
| `hotkey-watchdog.ps1` | 守护那个守护：检测 `hotkey-daemon` 是否还活着，挂了自动拉起来 |
| `fix-s0.ps1` | 修「睡眠变 S0 现代待机」导致合盖不休眠/掉电快的问题 |
| `install.ps1` | 一键把所有 `.vbs` 注册成开机自启（放进启动文件夹，不写服务） |
| `mpo-off.cmd` / `mpo-restore.cmd` | 关/开 MPO（Multi-Plane Overlay），修部分显卡的闪屏、花屏 |

每个 `.ps1` 都配了一个同名 `.vbs`——**VBS 的作用只是静默启动**，避免每次双击弹一个蓝框 PowerShell 窗口。想看到输出就直接跑 `.ps1`。

## 用法

```powershell
# 黑屏
wscript blackout.vbs

# 关显示器
powershell -ExecutionPolicy Bypass -File monitor-off.ps1

# 常驻热键守护（建议配合 watchdog）
wscript hotkey-daemon.vbs
wscript hotkey-watchdog.vbs

# 开机自启
powershell -ExecutionPolicy Bypass -File install.ps1
```

脚本全部是**无参数即默认行为**，需要改热键、改时长就打开文件改顶部那几行常量。

## 实现要点

- 黑屏用的是一个铺满所有显示器的 `TopMost` 无边框窗体，不是关背光——所以在投屏/录制里是纯黑，本地也不会因为「显示器无信号」而跳动。
- 关显示器走 `user32.dll` 的 `SendMessage(HWND_BROADCAST, WM_SYSCOMMAND, SC_MONITORPOWER, 2)`，不碰 `powercfg`，不会改你的电源计划。
- 阻止息屏用 `SetThreadExecutionState(ES_CONTINUOUS | ES_DISPLAY_REQUIRED)`，脚本退出时系统自动恢复，不需要善后。
- 输入守卫用 `BlockInput`，**必须管理员权限**，并且它有个坑：脚本被强杀时输入可能一直是锁的——所以加了 5 秒超时自动解锁。

## 注意

- `.ps1` 首次运行可能被执行策略拦住，用 `powershell -ExecutionPolicy Bypass -File xxx.ps1`，或者先 `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`。
- `input-guard` 和 `hotkey-daemon` 需要管理员权限。
- 这些脚本只对本机生效，不联网、不写日志（原目录里的 `.log` 已经在 `.gitignore` 里）。

## 相关项目

同系列的独立小工具，每个都能单独用：

| 项目 | 干什么 |
| --- | --- |
| [habit-log](https://github.com/MJJ01282007/habit-log) | 自律记录 + 局域网面板（依赖 localnet-kit） |

本项目的定位：一键黑屏/息屏 + 热键守护工具集。

## License

MIT
