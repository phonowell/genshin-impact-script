# GIS 原生版 · Windows x64 隔离测试

**尚未通过实机安全验收，请勿用于真实账号。** [原神官方说明](https://genshin.hoyoverse.com/m/zh-tw/news/detail/103714)列出了脚本等第三方程序可能导致的警告和账号封锁。禁止关闭系统防护或以管理员权限运行。

## 本版能做什么

- 仅观察疑似拾取、对话界面。提示不能确认物品、选项或交易语义，程序不发送按键或鼠标输入。`--run` 被拒绝，退出码为 6。
- 窗口定位仅在显式使用 `--apply` 时移动指定实例的窗口。预览不移动任何窗口。
- 请使用来源可信的完整构建，解压至本机固定磁盘的全新目录。禁止混用旧版文件。宿主内置四个官方 DLL 的摘要，拒绝任意插件路径和不匹配的内容。摘要不能验证宿主本身的来源。权限检查失败返回 7。

## 观察

在隔离桌面打开 PowerShell，将下方路径换成受控测试窗口程序的绝对路径。测试程序的文件名须为 YuanShen.exe 或 GenshinImpact.exe。

```powershell
.\gis.exe --observe "C:\GIS-Test\YuanShen.exe"
```

启动后处于暂停状态。将目标窗口置于前台，再按 Ctrl+Alt+P。路径不符、窗口被遮挡或采集失败时停止观察。失焦后需手动重新绑定。识别结果只显示候选类型，不保存图片。

| 快捷键 | 作用 |
|---|---|
| Ctrl+Alt+P | 绑定当前目标并开始观察，或暂停 |
| Ctrl+Alt+1 | 切换对话观察并暂停 |
| Ctrl+Alt+2 | 切换拾取观察并暂停 |
| Ctrl+Alt+Q | 退出 |

## 窗口定位

```powershell
.\gis.exe center --preview
.\gis.exe left --preview
.\gis.exe center --apply "C:\GIS-Test\YuanShen.exe"
```

定位命令只接受 `center` 和 `left`。旧脚本请把 `plugins/center.dll`、`plugins/left.dll` 及其反斜杠写法改成对应的短命令。传入 DLL 路径会返回 2。

预览使用固定负坐标副屏样例。应用命令等待 3 秒供切换窗口。目标及工作区必须通过复核，拒绝最大化窗口。
