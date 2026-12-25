# blood-web

Pure-Blood (zero `unsafe`, zero FFI) modular web-platform engine workspace: 10 coupled packages covering HTML5, CSS3/4/5, Layout, Paint, ES2025 JavaScript + DOM/CSSOM/Shadow DOM/Observers/Web Animations/Custom Elements/WebCrypto/Streams/Fetch, WebIDL, capability-gated URL/network policy, persistent origin storage, multi-process IPC, and an embeddable headless browser engine.

## Workspace Packages

| Directory | Package | Capabilities | Scope |
|---|---|---|---|
| `pkg/html` | `html` | `[]` | WHATWG HTML5 tokenizer, tree builder, declarative Shadow DOM, named entities, flat-arena DOM |
| `pkg/css` | `css` | `[]` | CSS3/4/5 & Cascade L5 (`@layer`, `@scope`, `@import`), Nesting, Container Queries, `@function`, Selectors L4, Bloom-filtered `RuleIndex` |
| `pkg/layout` | `layout` | `[]` | CSS Box, Block/Inline IFC, Flexbox, 2D Grid, Table (fixed/auto/collapse/captions), Float, Positioned (`sticky`/`fixed`/abspos) & CSSOM metrics |
| `pkg/paint` | `paint` | `[]` | Display-list builder, box/border/shadow/gradient/clip/opacity painter, Canvas2D recorder, hit-tester, SVG rasterizer |
| `pkg/webidl` | `webidl` | `[]` | WHATWG WebIDL parser, embedded browser spec registry, Blood binding codegen |
| `pkg/web-cap` | `web_cap` | `[]` | WHATWG URL & origin helpers, charset decoding, decompression, `Net`/`AssetNet`/`PermissionPolicy` |
| `pkg/web-storage` | `web_storage` | `[.Clock, .Fs, .Stdio]` | RFC 6265bis cookie jar, origin-scoped KV, HTML `<form>` submission, TOML settings, SQLite history/storage |
| `pkg/browser-ipc` | `browser_ipc` | `[]` | Length-prefixed JSON IPC framing, Base64 codec, site-isolation policy, Net/Tab wire protocol |
| `pkg/js` | `js` | `[]` | ES2025 bytecode VM, GC heap, built-ins, DOM/Shadow DOM/Observers/Custom Elements v1/CSSOM/Web Animations/WebCrypto/WHATWG Streams/Fetch/URLPattern |
| `pkg/browser` | `browser` | `[.Clock, .Fs, .Stdio]` | Embeddable headless browser (HTML/CSS/Layout/JS/Paint/Storage/IPC, `@import`, `<base>`, `<meta refresh>`, `view-source:`, PDF viewer) |

## Conformance & Performance (`v0.10.0`, Blood `0.0.22`)

- **HTML5 (`html5lib-tests`, all 57 `.dat` files):** `1,792 / 1,792` (**100.00%**) at `125.6 MB/s`
- **WHATWG URL (`urltestdata.json`):** `987 / 987` (**100.00%**)
- **CSS Selectors & Cascade (`WPT css/`):** `227 / 227` (**100.00%**), `679/679` subtests
- **DOM (`WPT dom/`):** `165 / 169` (**97.6%**), `11,168 / 11,172` (**99.96%**) subtests
- **Web Platform Tests (`WPT Expanded`, 1,145 files):** `1,117 / 1,145` (**97.6%**) files, `88,036 / 88,069` (**99.96%**) subtests (`0` timeouts, `0` regressions vs `v0.9.0`; `css-variables` `65/65 = 100%`, `css-values` `245/251 = 97.6%`, `css-grid` `78/80 = 97.5%`, `css-flexbox` `357/368 = 97.0%`, `dom/ranges` `64/65 = 98.5%`, `dom/traversal` `6/6 = 100%`, `url/core` `9/9 = 100%`)
- **Web Platform Tests (`WPT Round 2`, 2,280 files across 27 suites):** `1,091 / 2,280` (**47.9%**, `+652` files vs `v0.9.0`) files, `42,777 / 57,458` (**74.4%**, `+32,132` subtests vs `v0.9.0`) subtests — `css-nesting` `24/26 (98.5%)`, `css-position` `86/110 (95.3%)`, `css-cascade` `61/95 (86.2%)`, `css-container-queries` `123/207 (83.5%)`, `css-tables` `100/149 (83.0%)`, `shadow-dom` `68/154 (94.9%)`, `streams/*` `62/70 (97.2%)`, `webcrypto` `83/133 (70.0%, 18,354 subtests)`, `fetch/request` `12/13 (99.5%)`, `fetch/response` `12/17 (96.1%)`, `html/timers` `18/18 (100%)`, `html/microtask-queuing` `4/4 (100%)`, `urlpattern` `5/5 (100%)`
- **JavaScript (`TC39 Test262`):** `2,415 / 2,415` (**100.00%**) 2k · `10,491 / 10,500` (**99.91%**) 10k · `24,985 / 25,000` (**99.94%**) 25k · `40,812 / 40,839` (**99.934%**) full non-Intl/non-AnnexB ES2025
- **Unit Tests:** `490/490` workspace tests passing, `0` lint findings, `0` `unsafe`

## Usage

Import any individual package directly from this workspace via `--path`:

```sh
blood pkg add github:adonm/blood-web@v0.10.0 --path pkg/html
blood pkg add github:adonm/blood-web@v0.10.0 --path pkg/css
blood pkg add github:adonm/blood-web@v0.10.0 --path pkg/layout
blood pkg add github:adonm/blood-web@v0.10.0 --path pkg/paint
blood pkg add github:adonm/blood-web@v0.10.0 --path pkg/js
blood pkg add github:adonm/blood-web@v0.10.0 --path pkg/browser --caps Clock,Fs,Stdio
```

## Development

Toolchain management uses [Thorn](https://github.com/anomalyco/thorn) (`project.js` + `thorn.lock` pinning `blood-bin@0.0.22`) plus Clang 16+:

```sh
thorn run -- ./scripts/dev.sh check       # incremental check via BLOOD_DAEMON=1
thorn run -- ./scripts/dev.sh lint        # 0 lint findings across all 10 packages
thorn run -- ./scripts/dev.sh test-fast   # VM lane (BLOOD_TEST_VM=1) across all 8 pure packages
thorn run -- ./scripts/dev.sh test-io     # native lane for web-storage and browser
thorn run -- ./scripts/dev.sh verify      # full CI gate
```

## License

Apache-2.0 — see [LICENSE](LICENSE).
