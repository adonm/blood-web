# blood-web

Pure-Blood (zero `unsafe`, zero FFI) modular web-platform engine workspace: 10 coupled packages covering HTML5, CSS3/4/5, Layout, Paint, ES2025 JavaScript + DOM/CSSOM/Web Animations/Custom Elements/Web APIs, WebIDL, capability-gated URL/network policy, persistent origin storage, multi-process IPC, and an embeddable headless browser engine.

## Workspace Packages

| Directory | Package | Capabilities | Scope |
|---|---|---|---|
| `pkg/html` | `html` | `[]` | WHATWG HTML5 tokenizer, tree builder, named entities, flat-arena DOM |
| `pkg/css` | `css` | `[]` | CSS3/4/5 & Cascade L5 parser, Selectors L4 matcher, `@supports`, `@container`, `@function`, Bloom-filtered `RuleIndex` |
| `pkg/layout` | `layout` | `[]` | CSS Box, Block/Inline IFC, Flexbox, 2D Grid, Table, Float, Positioned layout & CSSOM metrics |
| `pkg/paint` | `paint` | `[]` | Display-list builder, box/border/shadow/gradient/clip/opacity painter, Canvas2D recorder, hit-tester, SVG rasterizer |
| `pkg/webidl` | `webidl` | `[]` | WHATWG WebIDL parser, embedded browser spec registry, Blood binding codegen |
| `pkg/web-cap` | `web_cap` | `[]` | WHATWG URL & origin helpers, charset decoding, decompression, `Net`/`AssetNet`/`PermissionPolicy` |
| `pkg/web-storage` | `web_storage` | `[.Clock, .Fs, .Stdio]` | RFC 6265bis cookie jar, origin-scoped KV, HTML `<form>` submission, TOML settings, SQLite history/storage |
| `pkg/browser-ipc` | `browser_ipc` | `[]` | Length-prefixed JSON IPC framing, Base64 codec, site-isolation policy, Net/Tab wire protocol |
| `pkg/js` | `js` | `[]` | ES2025 bytecode VM, GC heap, built-ins, DOM/CSSOM/Web Animations/CSS Transitions/Custom Elements/Web APIs |
| `pkg/browser` | `browser` | `[.Clock, .Fs, .Stdio]` | Embeddable headless browser (HTML/CSS/Layout/JS/Paint/Storage/IPC, `@import`, `<base>`, `<meta refresh>`, `view-source:`, PDF viewer) |

## Conformance & Performance (`v0.9.0`, Blood `0.0.22`)

- **HTML5 (`html5lib-tests`, all 57 `.dat` files):** `1,792 / 1,792` (**100.00%**) at `125.6 MB/s`
- **WHATWG URL (`urltestdata.json`):** `987 / 987` (**100.00%**)
- **CSS Selectors & Cascade (`WPT css/`):** `227 / 227` (**100.00%**), `679/679` subtests
- **DOM (`WPT dom/`):** `165 / 169` (**97.6%**), `11,168 / 11,172` (**99.96%**) subtests
- **Web Platform Tests (`WPT Expanded`, 1,145 files):** `1,117 / 1,145` (**97.6%**) files, `88,024 / 88,057` (**99.96%**) subtests (`css-variables` `65/65 = 100%`, `css-values` `245/251 = 97.6%`, `css-grid` `78/80 = 97.5%`, `css-flexbox` `357/368 = 97.0%`, `dom/ranges` `64/65 = 98.5%`, `encoding` `40/41 = 97.6%`, `dom/traversal` `6/6 = 100%`, `url/core` `9/9 = 100%`)
- **JavaScript (`TC39 Test262`):** `2,415 / 2,415` (**100.00%**) 2k · `10,491 / 10,500` (**99.91%**) 10k · `24,985 / 25,000` (**99.94%**) 25k · `40,812 / 40,839` (**99.934%**) full non-Intl/non-AnnexB ES2025
- **Web Platform Features:** Web Animations (`animate()`, `getAnimations()`, `@keyframes`, `cubic-bezier`/`steps`), CSS Transitions (`@starting-style`, `transitionend`), Custom Elements v1 (`customElements.define`/`whenDefined`/`upgrade`), CSS `@function`, `FontFace`/`document.fonts`
- **Performance:** `~6.6×` cumulative sustained JS VM throughput (`139.6 ms` suite; `3.27×` obj prop, `2.45×` 1M loop, `1.77–3.54×` RegExp), `2.27×` CSS stylesheet parse (`0.77 ms` / 1,000 rules), `2.41×` Paint display-list build (`75.1 µs` / 1,500 blocks), `471/471` unit tests, `0` lint, `0` `unsafe`

## Usage

Import any individual package directly from this workspace via `--path`:

```sh
blood pkg add github:adonm/blood-web@v0.9.0 --path pkg/html
blood pkg add github:adonm/blood-web@v0.9.0 --path pkg/css
blood pkg add github:adonm/blood-web@v0.9.0 --path pkg/layout
blood pkg add github:adonm/blood-web@v0.9.0 --path pkg/paint
blood pkg add github:adonm/blood-web@v0.9.0 --path pkg/js
blood pkg add github:adonm/blood-web@v0.9.0 --path pkg/browser --caps Clock,Fs,Stdio
```

## Development

Requires Blood `0.0.22` and Clang 16+ (or `mise install`):

```sh
mise run check        # ~135 ms warm incremental check via BLOOD_DAEMON=1
mise run lint         # 0 lint findings across all 10 packages
mise run test-fast    # VM lane (BLOOD_TEST_VM=1) across all 8 pure packages
mise run test-io      # native lane for web-storage and browser
```

## License

Apache-2.0 — see [LICENSE](LICENSE).
