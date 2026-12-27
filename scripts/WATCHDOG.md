# Pomotroid 自动重启

Windows 任务计划程序和 macOS LaunchAgent 都在当前用户的图形会话里运行。安装后每分钟检查一次进程，从首次发现退出开始计时，连续满一小时后启动应用。应用最小化或隐藏在托盘时仍算运行。重新打开会清零，关机和休眠期间经过的时间也计入已记录的离线时间。脚本安装后可以移走下载的文件。

## Windows

在脚本所在目录打开 PowerShell。常规安装可自动查找程序，便携版请指定完整路径。

```powershell
.\watchdog.ps1 start
.\watchdog.ps1 install -AppPath 'D:\Software\Pomotroid\pomotroid.exe'
.\watchdog.ps1 status
.\watchdog.ps1 uninstall
```

## macOS

把 Pomotroid.app 放进“应用程序”，先手动打开一次，确认系统允许运行。在脚本所在目录执行所需命令。使用其他路径时，在 start 或 install 后加上应用的完整路径。

```sh
bash watchdog.sh start
bash watchdog.sh install
bash watchdog.sh status
bash watchdog.sh uninstall
```

只需立即启动时用 `start`。要启用后台检查用 `install`，移动应用后重新安装即可。要长期退出应用，请先运行 `uninstall`，这会保留应用、设置和统计数据。
