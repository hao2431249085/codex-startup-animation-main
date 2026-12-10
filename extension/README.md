# Codex 页面接入模块

本目录负责将动画页面接入 Codex 主窗口，以及在动画结束后保留背景和设置入口。Windows 启动入口位于 `../windows/Launch-Codex.ps1`；启动脚本最终由 `../windows/run.mjs` 使用 Codex 自带的 Node 运行环境执行。

## 文件职责

| 文件 | 用途 |
| --- | --- |
| `cdp.mjs` | 检查调试目标页面和 WebSocket 地址，并通过 Chrome DevTools Protocol 与指定页面通信。只接受本机 `127.0.0.1` 地址和预期调试端口。 |
| `payload.mjs` | 读取动画 HTML、CSS、JavaScript、默认图片和轮廓数据，并组装为页面可执行的注入内容。 |
| `renderer.mjs` | 在 Codex 页面创建全窗口动画 iframe，处理动画消息、设置入口、背景更新和动画层移除。 |
| `wallpaper.css` | 动画结束后应用于 Codex 页面的背景样式。 |
| `../windows/run.mjs` | 通过调试连接找到目标 Codex 页面并执行页面接入逻辑。 |
| `../windows/Launch-Codex.ps1` | 查找并校验 Windows Codex 应用，启动应用并准备受限的本机调试连接。 |

## 页面接入流程

1. Windows 启动器找到当前用户安装的 Codex，并验证可执行文件签名。
2. 启动器使用仅绑定到 `127.0.0.1` 的调试端口启动 Codex，并确认端口由目标进程监听。
3. `run.mjs` 读取本机调试页面列表；`cdp.mjs` 验证目标页面后建立 WebSocket 通信。
4. `payload.mjs` 将项目自带的资源整理为注入内容，`renderer.mjs` 在目标页面添加动画覆盖层。
5. 动画通过页面消息回传播放结束、设置和背景变化等操作。结束后移除动画 iframe，保留静态背景与设置入口。

## 开发注意事项

- 页面接入依赖 Codex 当前的应用包、主窗口结构和调试能力；Codex 更新后可能需要适配。
- 导入图片、裁切、轮廓提取及保存由页面本地代码完成。
- 调试连接只用于本机 Codex 页面，不需要外部动画服务器。
- 修改注入流程后，应先完全退出 Codex，再从 **Codex Startup Animation** 启动，以便重新建立连接并载入代码。
- 如果接入失败，可完全退出后通过官方图标正常打开 Codex；启动器不会修改官方应用安装文件。
