# Codex 页面接入模块

`payload.mjs` 会把本地动画、样式、设置代码、轮廓数据和默认图片打包成页面注入脚本。

`renderer.mjs` 负责创建和移除全窗口动画 iframe、在 Codex 页面保留所选背景，以及添加持续显示的设置按钮。`cdp.mjs` 会检查目标页面和本机回环 WebSocket；通过检查后，Windows 启动器才发送页面注入内容。

Windows 启动入口是 `../windows/Launch-Codex.ps1`，使用 Codex 自带 Node 运行环境的接入脚本是 `../windows/run.mjs`。这些模块不会改写 Codex 安装包，也不会向外部网络发起请求；调试通信仅限本机回环地址。
