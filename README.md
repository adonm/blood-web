# blood-web

Pure-Blood (**zero `unsafe`, zero FFI**) modular web-platform engine workspace for Blood `0.0.28` — 12 coupled Apache-2.0 packages covering HTML5, CSS3/4/5, Layout, Paint, DOM/CSSOM/Shadow DOM/Observers/Custom Elements/Web Animations/Streams/Fetch/Canvas2D/IndexedDB/Workers, capability-gated URL/network policy, persistent origin storage, multi-process browser IPC, embeddable headless browser engine, and CDP / WebDriver BiDi / MCP automation.

Powers the [`adonm/vixen`](https://github.com/adonm/vixen) native GPU desktop browser and standalone `blood-headless` CLI.

> **Note:** Historical tag [`v0.14.0`](https://github.com/adonm/blood-web/tree/v0.14.0) remains intact for legacy pinned references; standalone engines now live in dedicated Blood `0.0.28` repositories: [`blood-js`](https://github.com/adonm/blood-js), [`blood-webidl`](https://github.com/adonm/blood-webidl), [`blood-sandbox-ipc`](https://github.com/adonm/blood-sandbox-ipc), [`blood-http-cache`](https://github.com/adonm/blood-http-cache) (`http_cache`, `http_cache_disk`, `web_charset`, `web_encoding`), and [`blood-crypto`](https://github.com/adonm/blood-crypto) (`web_crypto`).

## Workspace Packages

| Directory | Package | Capabilities | Scope |
|---|---|---|---|
| `pkg/web_cap` | `web_cap` | `[]` | WHATWG `Url`, decompression, `Net`/`AssetNet`/`PermissionPolicy` |
| `pkg/browser_ipc` | `browser_ipc` | `[]` | Browser IPC protocol, framing, site isolation (`site_key_for_url`) |
| `pkg/web_html` | `web_html` | `[]` | HTML5 tokenizer & 21-mode tree builder, flat `Arena` |
| `pkg/css` | `css` | `[]` | Selectors L4, Color 4/5, `@layer`/`@scope`/`@container`/`@function`/Nesting, Bloom `RuleIndex` |
| `pkg/layout` | `layout` | `[]` | BFC, IFC, Flexbox, 2D Grid, Tables, Floats, Positioned (`sticky`/`fixed`/abspos), CSSOM metrics |
| `pkg/paint` | `paint` | `[]` | Flat GPU `DisplayList`, gradients, SDF shadows, borders, hit-testing, SVG, tile cache, viewport compositor |
| `pkg/web_runtime` | `web_runtime` | `[]` | DOM, CSSOM, Shadow DOM, Observers, Custom Elements, Web Animations, Streams, Fetch, Canvas2D, IndexedDB, Workers, WebCrypto/Encoding JS bindings |
| `pkg/tab_plan` | `tab_plan` | `[]` | DOM preorder, `<base href>`, script planning, responsive images, Canvas2D command conversion |
| `pkg/web_storage` | `web_storage` | `[.Clock, .Fs, .Random, .Stdio]` | RFC 6265bis `CookieJar`, `bsqlite` `BrowserDb`, HTML `<form>` encoding, settings |
| `pkg/browser` | `browser` | `[.Clock, .Fs, .Random, .Stdio, .Scheduler]` | Embeddable headless multi-tab engine (history, subresources, `@import`, `view-source:`, PDF) |
| `pkg/automation` | `automation` | `[.Clock, .Fs, .Random, .Stdio, .Scheduler]` | Multi-page `SessionPool`, Markdown/A11y/JSON extraction, audit, CDP, W3C WebDriver BiDi, MCP |
| `pkg/vixen_driver` | `vixen_driver` | `[.Clock, .Fs, .Net, .Random, .Scheduler, .Stdio]` | Loopback HTTP/1.1 + RFC 6455 WebSocket driver for CDP/BiDi/MCP |

## Tools

| Directory | Package | Scope |
|---|---|---|
| `tools/blood-headless` | `blood_headless` | Standalone headless browser CLI & CDP/BiDi/MCP server |
| `tools/wpt-runner` | `wpt_runner` | Minimal headless WPT, JS, and Paint conformance runner |
| `tools/js-bench` | `js_bench` | JS & DOM microbenchmarks and PGO training workload |
| `tools/dev` | `dev` | Workspace verification, WPT orchestration, safety audit, and benchmark CLI |

## Quickstart

```bash
blood pkg fetch
blood --frozen check --all-errors
blood --frozen lint pkg tools
bandage --fail-on warn --baseline bandage-baseline.json
blood run dev.main -- verify
```

## License

Apache-2.0.
