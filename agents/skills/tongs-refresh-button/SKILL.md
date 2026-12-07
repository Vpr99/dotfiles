---
name: tongs-refresh-button
description: The one refresh button for tongs. Use when a tongs widget, tile, page or HTML artifact (a file pinned on a project page, like the for-sale listings) needs a refresh or reload control. Covers the templ component in the tongs app (pages.Refresh), which goes in the tile bar, and the snippet for a standalone HTML page (not one pinned as a widget: those get a Reload in their tile bar for free). Triggers on "refresh button", "reload button", "add refresh", "re-check", "update now" in a tongs widget.
---

# tongs refresh button

Every refresh control in tongs looks and moves the same: a 24px ghost button, a 14px single-arc arrow, a 36px hit area, a 0.92 press scale, a 600ms linear spin while busy that always ends on a whole turn, a tooltip, and no spin (dimmed arrow instead) under reduced motion. Don't draw another icon, pick another speed, or use a loader. Use one of the two forms below.

## In the tongs app (templ)

Use `pages.Refresh` (`web/pages/refresh.templ`). Put the request in `Attributes`:

```go
@Refresh(RefreshProps{
	ID: "usage-refresh", Label: "Refresh usage", Path: "usage-refresh",
	Attributes: templ.Attributes{"hx-post": "/usage", "hx-swap": "none"},
})
```

- `ID` must be stable across renders: the tooltip and the spin are keyed on it, so the spin survives a swap that replaces the button.
- `Label` is the `aria-label` and the tooltip. `Tip` overrides the tooltip, for example `"Checked Dec 6"`.
- `Path` is the `data-path` (every part of a page needs one).
- The styles are `.refresh` in `web/assets/css/globals.css`; the spin is the `pages.Refresh` block in `web/pages/live.js`. Change them there, and change the snippet below to match.

In a widget, the button goes in the tile bar left of the ×, like the files tile (`filesBarButtons` in `web/pages/vault.templ`), never in a header row inside the body.

## In an HTML file pinned as a widget

Add nothing. tongs renders a Reload in the tile bar of every pinned HTML file (`reloadable` in `web/pages/widgets.templ`; the click handler is in the `pages.Refresh` block of `live.js`). It reloads the frame, which re-reads the file, so a rebuilt widget shows its new data.

## In a standalone HTML page

Only for an HTML artifact opened on its own, not pinned. Paste this. It needs the tongs tokens `--fg`, `--muted-fg` and `--accent` (copy the `:root` blocks from `Vault/Tongs/for-sale/artifacts/listings/template.html`). Set the tooltip text (`#refresh-tip`) to when the data was last read.

```html
<style>
.refresh {
  position: relative; display: grid; place-items: center; flex: none; width: 24px; height: 24px;
  margin: 0; padding: 0; border: 0; border-radius: 6px; background: transparent;
  color: var(--muted-fg); cursor: pointer; -webkit-tap-highlight-color: transparent;
  transition: background-color 100ms ease-out, color 100ms ease-out;
}
.refresh::after { content: ""; position: absolute; inset: -6px; }
.refresh svg { display: block; width: 14px; height: 14px; transition: scale 150ms ease-out; }
.refresh:focus-visible { outline: 2px solid var(--fg); outline-offset: 1px; }
.refresh:active svg { scale: 0.92; }
.refresh[aria-busy="true"] { cursor: progress; }
.refresh[aria-busy="true"] svg { animation: refresh-spin 600ms linear infinite; }
@keyframes refresh-spin { to { transform: rotate(360deg); } }
.refresh .tip {
  position: absolute; top: calc(100% + 4px); right: 0; z-index: 1; padding: 4px 7px; border-radius: 5px;
  font-size: 11px; font-weight: 500; line-height: 1.3; white-space: nowrap; pointer-events: none;
  color: var(--bg); background: var(--fg); opacity: 0; transform: translateY(-2px);
  transition: opacity 120ms ease-out, transform 120ms ease-out;
}
.refresh:focus-visible .tip { opacity: 1; transform: none; }
@media (hover: hover) {
  .refresh:hover { color: var(--fg); background: var(--accent); }
  .refresh:hover .tip { opacity: 1; transform: none; transition-delay: 350ms; }
}
@media (prefers-reduced-motion: reduce) {
  .refresh .tip { transform: none; }
  .refresh[aria-busy="true"] svg { animation: none; opacity: 0.5; transition: opacity 150ms ease-out; }
}
</style>
<button type="button" class="refresh" id="refresh" aria-label="Refresh" aria-describedby="refresh-tip"><svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M13.5 8a5.5 5.5 0 1 1-1.61-3.89"/><path d="M13.5 2.5v3h-3"/></svg><span class="tip" id="refresh-tip" role="tooltip"></span></button>
<script>
// refresh(button, work): spin until work's promise settles, then to the end
// of the turn. With no work, reload the page after one turn: tongs re-reads
// the file, so a rebuilt widget shows its new data.
function refresh(b, work) {
  if (b.getAttribute("aria-busy") === "true") return;
  var start = performance.now(), turn = 600;
  b.setAttribute("aria-busy", "true");
  Promise.resolve(work ? work() : new Promise(function (r) { setTimeout(r, turn); })).finally(function () {
    setTimeout(function () {
      if (work) b.removeAttribute("aria-busy"); else location.reload();
    }, (turn - (performance.now() - start) % turn) % turn);
  });
}
document.getElementById("refresh").addEventListener("click", function () { refresh(this); });
</script>
```

The widget runs in a sandbox with no origin, so `work` can't `fetch` sibling files. A reload is the usual refresh: whatever rebuilds the HTML (a script, an agent) writes the file, and the reload shows it.
