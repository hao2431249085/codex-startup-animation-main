# Codex Startup Animation for Windows

Windows launcher that plays the included HTML and Canvas animation inside the official Codex window. On a fresh start it attempts to keep the app window hidden until the animation layer attaches. A brief Codex loading frame may still appear on some systems. The animation scales to the Codex content area; it does not open a separate full-screen browser window. After playback, the chosen artwork stays as the Codex page background.

## Install

Open PowerShell in this folder and run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\windows\Install-Windows.ps1
```

This creates **Codex Startup Animation** shortcuts in the Start Menu and on the desktop. Keep the extracted project folder in the same place after installing; the shortcuts run the launcher from that folder. Click either shortcut to start Codex with the animation.

Requirements: Windows 10 or 11 and the official OpenAI Codex / ChatGPT Windows app installed for the current user. The launcher uses the Node runtime bundled with that app. It does not require Edge, npm packages, administrator access, or a startup task.

## Use and settings

- If Codex is already running from this launcher, clicking the shortcut replays the animation in that window. If Codex was opened normally without the launcher's local animation connection, close it fully and open the shortcut.
- After playback, use the gear at the bottom right of the Codex window, or press **Ctrl+Alt+B**, to change the images, text, or background strength.
- Settings are stored locally in the Codex app's IndexedDB. They are not uploaded.
- Use **关闭美化，恢复 Codex 外观** in the settings panel to remove the custom background and settings button.
- Press **Esc** during playback to skip.

## Uninstall

Run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\windows\Uninstall-Windows.ps1
```

This removes the two shortcuts. It does not remove Codex or the project folder.

## Project files

```text
windows/                 Windows launcher, shortcut installer, and cleanup
extension/               Codex page injection, animation frame, and wallpaper layer
assets/                  Default artwork, avatar, and contour data
index.html               Animation and image settings UI
animation.js             Timeline, drawing, and playback
image-settings.js        Local image import and persistence
style.css                Animation and settings appearance
```

The launcher verifies the installed app signature and restricts its temporary debugging endpoint to loopback. It injects a temporary iframe into the official app window and does not modify the installed Codex package.

## Before publishing or redistributing

This project is adapted from [panding999/codex-startup-animation](https://github.com/panding999/codex-startup-animation). Its upstream README says the code has no open-source license and that included artwork and icons do not grant redistribution rights. Confirm permission from the original author and obtain rights for every bundled image before making a public release. This repository currently has no `LICENSE` file; do not select MIT or another license for upstream-derived files without permission.
