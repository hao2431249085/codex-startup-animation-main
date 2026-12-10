# Windows page integration

`payload.mjs` bundles the local animation, style, settings code, contour data, and default images for injection into the Codex main page. `renderer.mjs` creates and removes the full-viewport animation iframe, keeps the selected background on the Codex document, and adds the persistent settings button. `cdp.mjs` validates the page target and loopback WebSocket before the launcher sends the payload.

The Windows entry point is `../windows/Launch-Codex.ps1`; its bundled-Node runner is `../windows/run.mjs`. These modules do not patch the installed app package or make external network requests; debugging stays on loopback.
