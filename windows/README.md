# Windows 启动器说明

本启动器通过 Windows 已注册的应用标识打开官方 Codex，并将动画接入 Codex 主页面。它使用 Codex 应用自带的 Node 运行环境，不需要单独安装 Node.js 或 Edge。

## 安装

在项目根目录打开 PowerShell，运行：

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File .\windows\Install-Windows.ps1
```

安装程序会创建桌面和开始菜单快捷方式，不会添加登录任务或常驻后台监控。安装后请保持项目文件夹位置不变；如果移动了文件夹，请重新运行安装脚本。

## 启动流程

- 新启动时，启动器为 Codex 创建仅监听 `127.0.0.1` 的临时调试端口，并确认该端口属于已签名的 Codex 程序。
- 启动器会尝试在动画接入前隐藏 Codex 窗口，再显示动画。部分电脑仍可能短暂出现 Codex 加载画面。
- 动画显示在 Codex 窗口内的无边框 iframe 中，不会另外打开 Edge 或全屏播放器。
- 动画结束后，iframe 会移除；所选背景和右下角设置入口会保留。可按 **Ctrl+Alt+B** 再次打开设置。
- 如果 Codex 是通过本启动器打开的，快捷方式会在现有窗口重播动画。
- 如果已有 Codex 窗口是普通方式打开的，启动器会提示先退出 Codex。若只剩已关闭窗口后的隐藏进程，启动器会尝试清理残留进程后重新启动。

## 故障日志

启动器日志位于：

```text
%LOCALAPPDATA%\CodexStartupAnimation\launcher.log
```

如果接入失败，Codex 安装文件不会被修改。官方应用更新可能改变内部页面结构或调试能力，届时需要相应调整启动器。

## 卸载快捷方式

在项目根目录运行：

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File .\windows\Uninstall-Windows.ps1
```

此脚本只移除本项目创建的桌面和开始菜单快捷方式。
