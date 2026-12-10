# Windows launcher

The launcher starts the installed OpenAI Codex app through its registered Windows app identity and attaches the animation to its main page. It uses the app's bundled Node runtime, so Edge and separate Node.js installs are not needed.

## Install

From the project folder, run in PowerShell:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\windows\Install-Windows.ps1
```

The installer creates a Start Menu shortcut and a Desktop shortcut. It does not add a logon task or background monitor.

## Launch behavior

- A fresh launch opens Codex with a temporary loopback-only debugging port. The launcher attempts to hide its window until the animation layer attaches; a brief loading frame may still appear on some systems. It verifies that the port belongs to the signed Codex executable.
- The animation is a borderless, viewport-sized iframe inside Codex. It does not create a separate Edge window.
- When playback ends, the iframe is removed. The selected wallpaper remains on Codex, and a gear button appears at the lower-right corner to reopen settings. **Ctrl+Alt+B** also opens settings.
- If Codex is already running from this launcher, the shortcut replays the animation in that window. If Codex is open without the launcher's local debugging connection, the launcher leaves that window alone and explains that it must be closed before a fresh animated launch. When no Codex window is open but hidden processes remain from a closed session, the launcher clears those stale processes and starts a fresh animated session.
- If attachment fails, Codex remains usable and the launcher writes details to `%LOCALAPPDATA%\CodexStartupAnimation\launcher.log`.

The official app package is not modified. Windows app updates may change the internal page structure; if that happens, the launcher can be adapted without replacing Codex files.

## Remove shortcuts

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\windows\Uninstall-Windows.ps1
```
