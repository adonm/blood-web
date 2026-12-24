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

## Conformance & Performance (`v0.7.4`, Blood `0.0.22`)

- **HTML5 (`html5lib-tests`, all 57 `.dat` files):** `1,792 / 1,792` (**100.00%**) at `125.6 MB/s`
- **WHATWG URL (`urltestdata.json`):** `987 / 987` (**100.00%**)
- **CSS Selectors & Cascade (`WPT css/`):** `227 / 227` (**100.00%**), `679/679` subtests
- **DOM (`WPT dom/`):** `165 / 169` (**97.6%**), `11,168 / 11,172` (**99.96%**) subtests
- **Web Platform Tests (`WPT Expanded`, 1,145 files):** `1,034 / 1,145` (**90.3%**) files, `87,277 / 87,967` (**99.2%**) subtests (`css-flexbox` `357/368 = 97.0%` / `99.9%` subtests, `css-grid` `75/80 = 93.8%`, `dom/ranges` `62/65 = 95.4%` / `99.96%` subtests, `url/core` `9/9 = 100%`)
- **JavaScript (`TC39 Test262`):** `2,415 / 2,415` (**100.00%**) 2k · `10,491 / 10,500` (**99.91%**) 10k · `24,984 / 25,000` (**99.94%**) 25k · `40,702 / 40,839` (**99.67%**) full non-Intl/non-AnnexB ES2025
- **Performance:** `4.12×` sustained JS VM throughput (`47.2×` Map/Set, `3.43×` JSON), `2.27×` CSS stylesheet parse (`0.77 ms` / 1,000 rules), `2.41×` Paint display-list build (`75.1 µs` / 1,500 blocks), `484/484` workspace unit tests (`0` lint, `0` `unsafe`)

## Usage

Import any individual package directly from this workspace via `--path`:

```sh
blood pkg add github:adonm/blood-web@v0.7.4 --path pkg/html
blood pkg add github:adonm/blood-web@v0.7.4 --path pkg/css
blood pkg add github:adonm/blood-web@v0.7.4 --path pkg/layout
blood pkg add github:adonm/blood-web@v0.7.4 --path pkg/paint
blood pkg add github:adonm/blood-web@v0.7.4 --path pkg/js
blood pkg add github:adonm/blood-web@v0.7.4 --path pkg/browser --caps Clock,Fs,Stdio
```

## Development

Requires Blood `0.0.22` and Clang 16+ (or `mise` with the repo's `mise.toml`):

```sh
blood pkg fetch
BLOOD_DAEMON=1 blood check --all-errors
blood lint pkg
# Fast VM lane for all 8 pure (caps: []) packages (437 tests; skips LLVM codegen)
BLOOD_TEST_VM=1 blood test pkg/html pkg/css pkg/layout pkg/paint pkg/webidl pkg/web-cap pkg/browser-ipc pkg/js
# Native lane for I/O packages (.Clock/.Fs/.Stdio, 47 tests)
BLOOD_JOBS=2 blood test pkg/web-storage pkg/browser
```

Or with `mise`:

```sh
mise run check
mise run lint
mise run test-fast   # 8 pure packages on Blood VM lane (BLOOD_TEST_VM=1)
mise run test        # full 10-package suite (VM pure + native I/O)
```

## License

Apache-2.0 — see [LICENSE](LICENSE).
