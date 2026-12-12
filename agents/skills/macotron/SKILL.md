---
name: macotron
description: "Eric's Mac automation multitool (Macotron): JavaScript plugins for launcher commands, global hotkeys, window tiling, menu bar items and link routing (it's the default browser, and sends links to Chrome profiles). Use when Eric asks about something his Mac does on its own, wants a small new automation, hotkey, launcher command or menu bar item, or asks which browser or Chrome profile a link opens in. Build it as a Macotron plugin instead of installing a one-off utility."
---

# Macotron: Mac automation

[Macotron](https://github.com/statico/macotron) is Eric's multitool for Mac automation: a host for JavaScript plugins that handles launcher commands, global hotkeys, window tiling, menu bar items, and link routing (it's the default browser). When Eric asks about something his Mac does on its own, or wants a small new automation, look in Macotron first. Build it as a plugin; don't install a one-off utility. He'd rather have one multitool than a pile of single-purpose apps.

Where to start:
- **What's installed:** `~/.config/macotron/plugins/*.js`, one file per feature. `grep -h -A3 'macotron.plugin({' ~/.config/macotron/plugins/*.js | grep -E 'title:|description:'` lists them.
- **How plugins work:** read `~/.config/macotron/AGENTS.md` (the plugin guide) and `~/.config/macotron/.cache/macotron.d.ts` (the typed API) before writing or changing a plugin. Example plugins are in `/Applications/Macotron.app/Contents/Resources/Catalog/`. Source: `opensrc path github:statico/macotron`.
- **Hotkeys, plugin options, disabled plugins:** `~/.config/macotron/settings.json`. Change plugin options in Settings → Plugins, not in the JSON.
- **Version control:** `~/.config/macotron` is a git repo (private: `vpr99/macotron-config`). Commit and push plugin changes there. Shared plugins also have a public repo each (`vpr99/macotron-<name>`, GitHub topic `macotron-plugin`, which is what Macotron's Community catalog searches for). Keep both copies the same, and keep anything personal out of the public one.
- **Logs:** `/usr/bin/log show --info --last 10m --style compact --predicate 'subsystem == "io.statico.macotron"'`. Add `AND category == "plugin"` to see only plugin output. Use the full path: zsh's `log` builtin shadows it.

Rules:
- Any new or edited plugin file is parked until Eric approves it in Settings → Plugins (a SHA-256 per file, stored in the Keychain). Put settings that change often in a data file the plugin reads on each use, as `chrome-routes.json` does, so routine changes need no approval. When a code change needs his click, say so.
- Never turn on hot reload to skip approval. It auto-approves everything on disk.
- Don't edit `AGENTS.md` or `CLAUDE.md` in `~/.config/macotron/`. Macotron overwrites them.
- Plugins may use only what ships with macOS: no Homebrew or npm tools (see its `AGENTS.md`).
- `Macotron --check` crashes on a resource-bundle path. Instead, give a plugin a `node`-runnable self-test (see `chrome-profiles.js`).
- `macotron.url.open(url, bundleId, profile)` honors a Chromium `profile` even while the browser is running (fixed in 1.0.5). `chrome-profiles.js` still uses `/usr/bin/open -n` through `macotron.shell.run`, which also works. `shell.run` runs commands through `zsh -c` with single-quoted arguments, so pass untrusted input only as arguments, never as part of the command.

## Browser routing

The `chrome-profiles` plugin sends each link to a Chrome profile using the rules in `~/code/personal/dotfiles/config/macotron/chrome-routes.json` (symlinked to `~/.config/macotron/chrome-routes.json`). To change routing, edit only that JSON file. The plugin reads it on every link, so there's nothing to reload.

- If the plugin code has to change, run `node ~/.config/macotron/plugins/chrome-profiles.js` (its self-test) first, and tell Eric it needs approval.
- Rule format: `{ "host", "profile", "path"?, "from"? }`. First match wins, otherwise `default`. `host` matches the domain and its subdomains. `path` is a prefix matched on `/` segment boundaries. `from` is the bundle ID of the app that sent the link.
- Profiles are folder names (`Default`, `Profile 1`), never display names. Two profiles are both called "NPS".
- `Default` = personal (eric@skram.com). `Profile 1` = work (eric@northpole.security), and it's the `default` route for now. Only YouTube is forced to personal. The explicit NPS rules are redundant for now, but kept on purpose: Eric may switch the default back. `Profile 2` = svc-hermey: don't route anything there unless Eric asks.
- Each routed link logs one `route <host> -> <profile>` line (see Logs above). A broken rules file sends every link to `Default` and shows an orange warning on the plugin in Settings.
- Only links opened from other apps (and `open <url>`) go through the router. A link clicked inside Chrome stays in that profile.

<!-- nps-harness -->
