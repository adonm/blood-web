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

## Conformance & Performance (`v0.11.0`, Blood `0.0.22`)

- **HTML5 (`html5lib-tests`, all 57 `.dat` files):** `1,792 / 1,792` (**100.00%**) at `125.6 MB/s`
- **WHATWG URL (`urltestdata.json`):** `987 / 987` (**100.00%**)
- **CSS Selectors & Cascade (`WPT css/`):** `227 / 227` (**100.00%**), `679/679` subtests
- **DOM (`WPT dom/`):** `165 / 169` (**97.6%**), `11,168 / 11,172` (**99.96%**) subtests
- **Web Platform Tests (`WPT Expanded`, 1,145 files):** `1,117 / 1,145` (**97.6%**) files, `88,028 / 88,061` (**99.96%**) subtests (`0` timeouts, `0` regressions vs `v0.10.0`; `css-variables` `65/65 = 100%`, `css-values` `245/251 = 97.6%`, `css-grid` `78/80 = 97.5%`, `css-flexbox` `357/368 = 97.0%`, `dom/ranges` `64/65 = 98.5%`, `dom/traversal` `6/6 = 100%`, `url/core` `9/9 = 100%`)
- **Web Platform Tests (`WPT Round 2`, 2,280 files across 27 suites):** `1,581 / 2,280` (**69.3%**, `+490` files vs `v0.10.0`) files, `53,969 / 58,206` (**92.7%**, `+11,192` subtests vs `v0.10.0`) subtests — `webcrypto` `125/133 (94.0% / 99.6% subtests, pure-Blood AES-OCB, ChaCha20-Poly1305, SHA3, cSHAKE, KMAC, Argon2, ML-KEM, Hybrid-KEM, ML-DSA)`, `css-nesting` `24/26 (98.5%)`, `css-position` `98/110 (96.3%)`, `css-container-queries` `168/207 (91.1%)`, `css-cascade` `76/95 (80.0%)`, `css-tables` `112/149 (84.1%)`, `cssom` `172/272 (74.0%)`, `css-animations` `79/138 (79.4%)`, `css-transitions` `59/131 (72.6%)`, `shadow-dom` `108/154 (97.4%)`, `custom-elements` `105/206 (89.1%)`, `dom/nodes` `184/274`, `dom/events` `38/62 (81.7%)`, `intersection-observer` `83/150`, `resize-observer` `24/34`, `streams/*` `65/70 (98.8%)`, `html/innertext` `9/10`, `fetch/request` `12/13 (99.5%)`, `html/timers` `18/18 (100%)`, `html/microtask-queuing` `4/4 (100%)`, `urlpattern` `5/5 (100%)`
- **All 3,821 official WPT files combined:** `3,090 / 3,821` (**80.9%**) files, `153,844 / 158,118` (**97.3%**) subtests
- **JavaScript (`TC39 Test262`):** `2,415 / 2,415` (**100.00%**) 2k · `10,491 / 10,500` (**99.91%**) 10k · `24,985 / 25,000` (**99.94%**) 25k · `40,812 / 40,839` (**99.934%**) full non-Intl/non-AnnexB ES2025
- **Unit Tests:** `490/490` workspace tests passing, `0` lint findings, `0` `unsafe`

## Usage

Import any individual package directly from this workspace via `--path`:

```sh
blood pkg add github:adonm/blood-web@v0.11.0 --path pkg/html
blood pkg add github:adonm/blood-web@v0.11.0 --path pkg/css
blood pkg add github:adonm/blood-web@v0.11.0 --path pkg/layout
blood pkg add github:adonm/blood-web@v0.11.0 --path pkg/paint
blood pkg add github:adonm/blood-web@v0.11.0 --path pkg/js
blood pkg add github:adonm/blood-web@v0.11.0 --path pkg/browser --caps Clock,Fs,Stdio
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
