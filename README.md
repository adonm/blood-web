# blood-web

Pure-Blood (zero `unsafe`, zero FFI) modular web-platform engine workspace: 10 coupled packages covering HTML5, CSS3/4, Layout, Paint, ES2025 JavaScript + DOM/CSSOM/Web APIs, WebIDL, capability-gated URL/network policy, persistent origin storage, multi-process IPC, and an embeddable headless browser engine.

## Workspace Packages

| Directory | Package | Capabilities | Scope |
|---|---|---|---|
| `pkg/html` | `html` | `[]` | WHATWG HTML5 tokenizer, tree builder, named entities, flat-arena DOM |
| `pkg/css` | `css` | `[]` | CSS3 / Cascade L5 parser, Selectors L4 matcher, Bloom-filtered `RuleIndex` |
| `pkg/layout` | `layout` | `[]` | CSS Box, Block/Inline IFC, Flexbox, 2D Grid, Table, Float, Positioned layout & CSSOM metrics |
| `pkg/paint` | `paint` | `[]` | Display-list builder, box/border/shadow/clip/opacity painter, Canvas2D recorder, hit-tester, SVG rasterizer |
| `pkg/webidl` | `webidl` | `[]` | WHATWG WebIDL parser, embedded browser spec registry, Blood binding codegen |
| `pkg/web-cap` | `web_cap` | `[]` | WHATWG URL & origin helpers, charset decoding, decompression, `Net`/`AssetNet`/`PermissionPolicy` |
| `pkg/web-storage` | `web_storage` | `[.Clock, .Fs, .Stdio]` | RFC 6265bis cookie jar, origin-scoped KV, HTML `<form>` submission, TOML settings, SQLite history/storage |
| `pkg/browser-ipc` | `browser_ipc` | `[]` | Length-prefixed JSON IPC framing, Base64 codec, site-isolation policy, Net/Tab wire protocol |
| `pkg/js` | `js` | `[]` | ES2025 bytecode VM, GC heap, built-ins, DOM/CSSOM/Web APIs engine |
| `pkg/browser` | `browser` | `[.Clock, .Fs, .Stdio]` | Embeddable headless browser (HTML/CSS/Layout/JS/Paint/Storage/IPC, `@import`, `<base>`, `<meta refresh>`, `view-source:`, PDF viewer) |

## Conformance & Performance

- **HTML5:** `100%` html5lib (`1,792/1,792`)
- **CSS Selectors & Cascade:** `100%` WPT CSS (`227/227`)
- **Flexbox Layout:** `94.8%` WPT Flexbox
- **JavaScript (ES2025):** `99.74%` Test262-25k
- **Web Platform Tests:** `94.1%` WPT Expanded subtests
- **Speedups:** `2.27x` CSS style resolution, `2.41x` Paint display-list pipeline

## Usage

Import any individual package directly from this workspace via `--path`:

```sh
blood pkg add github:adonm/blood-web@v0.7.0 --path pkg/html
blood pkg add github:adonm/blood-web@v0.7.0 --path pkg/css
blood pkg add github:adonm/blood-web@v0.7.0 --path pkg/layout
blood pkg add github:adonm/blood-web@v0.7.0 --path pkg/paint
blood pkg add github:adonm/blood-web@v0.7.0 --path pkg/js
blood pkg add github:adonm/blood-web@v0.7.0 --path pkg/browser --caps Clock,Fs,Stdio
```

## Development

Requires Blood `0.0.21` and Clang 16+:

```sh
blood pkg fetch
blood check --all-errors
blood lint pkg
blood test pkg/html pkg/css pkg/layout pkg/paint pkg/webidl pkg/web-cap pkg/web-storage pkg/browser-ipc pkg/js pkg/browser
```

## License

Apache-2.0 — see [LICENSE](LICENSE).
