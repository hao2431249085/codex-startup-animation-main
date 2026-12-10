# Windows 启动器教程

本目录包含 Codex Startup Animation 的 Windows 启动、安装和卸载脚本。启动器会使用当前 Windows 用户已安装的官方 Codex 应用，在 Codex 主窗口中接入项目动画。动画结束后，覆盖层移除，背景样式和设置入口继续留在页面。

## 使用前检查

- 系统为 Windows 10 或 Windows 11。
- 已为当前 Windows 用户安装官方 Codex 桌面应用。
- 项目文件夹已解压到固定位置，且保留了 `windows`、`extension`、`assets` 等目录。
- 不需要管理员权限，也不需要额外安装 Node.js、npm、Edge 或 WebView2。

快捷方式会直接调用项目目录中的脚本。安装后若移动项目目录，需要在新位置重新运行安装脚本。

## 安装快捷方式

在项目根目录打开 PowerShell，运行：

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File .\windows\Install-Windows.ps1
```

脚本会在桌面和开始菜单创建 **Codex Startup Animation** 快捷方式。它不会设置 Windows 登录启动项，也不会启动常驻监视进程。若你只想临时使用，也可以从项目根目录手动运行：

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File .\windows\Launch-Codex.ps1
```

## 启动时会发生什么

1. PowerShell 启动脚本查找当前用户安装的 Codex 应用。
2. 启动器验证目标应用的签名，准备一个只监听本机 `127.0.0.1` 的临时调试端口。
3. 启动器等待 Codex 主窗口和页面可用，并检查调试端口属于目标 Codex 进程。
4. `run.mjs` 使用 Codex 应用附带的 Node 运行环境连接页面。
5. `renderer.mjs` 在 Codex 页面创建全窗口动画层。动画结束后移除该层，保留背景和设置按钮。

Codex 页面需要先完成初始化，所以部分电脑可能短暂看到加载画面。启动器会尝试延后显示 Codex 窗口，但无法保证所有设备都完全不显示初始化画面。

## 重播动画

- 如果当前 Codex 窗口由本启动器打开，再次运行启动器会尝试在该窗口重播动画。
- 如果 Codex 是从官方图标或其他普通方式打开的，它没有本启动器的页面调试连接。请先从 Codex 菜单完全退出，再运行本启动器。
- 仅关闭窗口但让进程继续运行时，调试连接可能仍存在。遇到“Codex 已经运行”提示时，完全退出所有 Codex 窗口后再试。
- 直接使用官方 Codex 图标启动，不会播放本项目的动画。

动画播放时按 `Esc` 跳过。动画结束后，可点击 Codex 右下角设置图标，或按 `Ctrl+Alt+B` 打开设置。

## 查看日志与排错

启动器日志保存在：

```text
%LOCALAPPDATA%\CodexStartupAnimation\launcher.log
```

### 找不到 Codex

确认官方 Codex 已安装在当前 Windows 用户下，而不是只为另一个用户安装。项目不会下载或安装 Codex。

### 无法连接或动画没有显示

先完全退出 Codex，再从项目快捷方式启动。确认项目目录没有移动、`assets` 仍在项目目录中，并查看日志末尾的错误。若 Codex 刚更新过，应用包、页面结构或调试能力的变化可能需要项目适配。

启动失败不会修改 Codex 安装目录。必要时完全退出后，可直接从官方图标打开 Codex。

## 卸载快捷方式

在项目根目录运行：

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File .\windows\Uninstall-Windows.ps1
```

卸载脚本只移除本项目创建的桌面和开始菜单快捷方式。它不会删除项目文件、卸载 Codex，也不会清除 Codex 内保存的图片和设置。
