---
name: tongs-widget
description: Build or change a tongs widget so it lines up with the tile it sits in. Covers the edge grid every tile shares (content starts 12px in; right-aligned text ends 20px in, under the ×'s glyph; 24px icon buttons end 12px in, centered under the ×), the Paper/Night tokens, and the single-file rules for HTML widgets pinned from the Vault. Use when making a new tongs widget, tile, or HTML artifact shown on a project page (like the for-sale listings), when adding a column, price, age, count or icon button to one, or when Eric says something in a widget "doesn't line up". Triggers on "tongs widget", "new widget", "tile", "pinned HTML", "line up", "align with the ×".
---

# tongs widget

Every tile on a project page has a 32px bar: the title starts 12px in, and the × is a 24px button whose box ends 12px in. Its 14px glyph ends 20px in. Everything in the body lines up with those edges, so columns in stacked tiles share one vertical line. This has been got wrong in five widgets. Get it right the first time.

## The edge grid

Measured from the tile's edges, not the body's:

| What | Where |
| --- | --- |
| Left content (thumbs, chevrons, first text) | starts **12px** in, on the tile title |
| Right-aligned text (prices, ages, counts, flags) | ends **20px** in, under the × glyph |
| Icon buttons (24px box: refresh, archive, filter) | box ends **12px** in, so the icon is centered under the × |
| Rows | full bleed: dividers and hover backgrounds run edge to edge; the insets live in the row's padding |

So a row is `padding-inline: 12px 20px`. A row that ends in a button and a row that ends in text get different right padding: don't give them one shared value.

The reference implementation is the board (`.ledger-row` in tongs `web/assets/css/globals.css`: `padding-inline: 0.75rem 1.25rem`, archive buttons `margin-right: -0.5rem`).

## Controls go in the tile bar

A widget's own buttons (refresh, mark read, filter toggles) sit in the 32px tile bar, left of the ×, 4px apart, not in a header row inside the body. Don't add a summary or "checked" line above the content either: the tile title names it, and a tooltip can carry the date. The files tile is the reference: `filesBarButtons` in `web/pages/vault.templ`, rendered by `tile` in `web/pages/widgets.templ`. A new templ widget adds its buttons there the same way.

## In the tongs app (templ)

`.tile-body` pads 12px on every side. That is right for left-aligned content and for buttons, and 8px short for right-aligned text. Widgets with full-bleed rows set `.tile[data-widget="<kind>"] > .tile-body { padding: 0; }` and put the 12px / 20px insets on the rows, as the board does. Use the tokens (`--foreground`, `--muted-foreground`, `--accent`, `--border`, `--tile`) from `globals.css`, never raw colors.

## In a single-file HTML widget (Vault)

A pinned HTML file fills the tile body with **no padding** (`.tile[data-widget^="file:"] > .tile-body` and `.file-tile > .vault-body[data-kind="html"]` both drop it), so the iframe's edges are the tile's edges and the numbers above apply as-is inside the page.

- Copy the `:root` token blocks and the Inter `@font-face` from `Vault/Tongs/for-sale/artifacts/listings/template.html`. It is the worked example of everything here: rows `padding: 8px 20px 8px 12px`, no header.
- Single file: inline scripts, styles, data and fonts, or use classic `<script src>`/`<link>`/`<img>`. The sandbox has no origin, so `fetch` and module imports fail. Keep a `template.html` plus a build script that inlines data into the shipped file, and edit only the template.
- Body text 13px/1.4 Inter at weight 450, `tabular-nums` on anything numeric, `-webkit-font-smoothing: antialiased`.
- No refresh control in the page. tongs puts a Reload in the bar of every pinned HTML file (it reloads the frame, which re-reads the file), so the page starts with its content at the top. The page can't reach the tile bar from its sandbox; if it ever needs another bar button, that's a tongs change, not page markup.

## Check it

Open the project page (`http://localhost:7331/p/<project>`) at a desktop width and screenshot the right edge with another tile above or below. The × centers, the button icons, and the right edges of text should form two straight vertical lines through every tile. The iframe is sandboxed, so you can't measure inside it from the parent page: read the screenshot. Also load the emil-ui-polish skill for the rest of the polish pass.
