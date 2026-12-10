# Codex Windows 启动画面

这是一个适用于 Windows 的非官方 Codex 启动动画项目。启动器会打开本机已安装的官方 Codex 应用，并将动画显示在 Codex 主窗口中；动画结束后，可保留自定义背景并继续使用 Codex。

## 快速安装

### 使用前需要

- Windows 10 或 Windows 11。
- 当前 Windows 用户已安装官方 Codex / ChatGPT 桌面应用。
- 无需另外安装 Node.js、npm 或 Edge，也不需要管理员权限。

### 安装步骤

1. 在 GitHub 仓库页面点击 **Code → Download ZIP**，下载并解压项目。
2. 把解压后的项目文件夹放到一个固定位置，例如 `E:\Apps\codex-startup-animation`。安装快捷方式后不要移动或删除这个文件夹。
3. 在 PowerShell 中进入项目根目录，也就是能看到 `windows` 文件夹的位置。
4. 执行：

   ```powershell
   powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File .\windows\Install-Windows.ps1
   ```

安装程序会在桌面和开始菜单创建 **Codex Startup Animation** 快捷方式，不会添加 Windows 登录启动任务。

## 启动与设置

1. 如果 Codex 已通过普通图标打开，请先完全退出 Codex。
2. 点击桌面或开始菜单中的 **Codex Startup Animation**。
3. 动画结束后，Codex 会显示正常页面；窗口右下角会出现设置按钮。

如果 Codex 已由本启动器打开，再点快捷方式会在现有窗口重播动画。动画层接入期间，启动器会尝试隐藏 Codex 窗口；部分电脑仍可能短暂看到 Codex 加载画面。

设置面板可以更换头像、背景、显示文字和背景强度。也可以按 **Ctrl+Alt+B** 打开设置，播放时按 **Esc** 跳过动画。导入的图片和设置保存在本机 Codex 数据中，不会由本项目上传。

## 卸载

在 PowerShell 的项目根目录运行：

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File .\windows\Uninstall-Windows.ps1
```

卸载脚本只删除本项目创建的桌面和开始菜单快捷方式，不会卸载 Codex，也不会删除项目文件夹或 Codex 中保存的设置。

## 常见问题

### 提示 Codex 已经运行，但无法播放动画

完全退出所有 Codex 窗口后，再点 **Codex Startup Animation**。普通方式启动的 Codex 没有本启动器创建的本地调试连接，启动器无法事后接入动画。

### 启动失败或没有动画

先确认项目文件夹没有被移动，且官方 Codex 已安装在当前 Windows 用户下。启动器日志位于：

```text
%LOCALAPPDATA%\CodexStartupAnimation\launcher.log
```

本项目不修改官方 Codex 安装包。Codex 更新后如果改变了内部页面或调试能力，启动器可能需要更新适配。

## 项目结构

```text
windows/                 Windows 启动器、快捷方式安装和卸载脚本
extension/               页面注入、动画 iframe 与背景层
assets/                  默认图片和轮廓数据
index.html               动画和图片设置界面
animation.js             动画时间轴、描线和播放逻辑
image-settings.js        图片导入与本机设置保存
style.css                动画和设置界面的样式
```

启动器会校验已安装 Codex 程序的签名，并把临时调试连接限制在本机回环地址。动画以临时 iframe 接入官方窗口，不会修改 Codex 安装目录中的程序文件。

## 来源与授权说明

本项目由 [panding999/codex-startup-animation](https://github.com/panding999/codex-startup-animation) 改编而来。项目维护者表示已获得原作者修改和发布本项目的许可。若要继续分发上游代码或素材，请确认授权范围确实包含相关内容。

当前仓库尚未附带 `LICENSE` 文件。若希望其他人能明确地修改、再发布或将代码用于其他项目，请与原作者确认适用的许可证条款，再添加相应的 `LICENSE` 文件。Codex 名称和随附素材仍可能受各自权利人的规则约束；本项目与 OpenAI 无隶属关系。
