# blood-web

Pure-Blood (**zero `unsafe`, zero FFI**) modular web-platform engine workspace — 10 coupled Apache-2.0 packages covering HTML5, CSS3/4/5, Layout, Paint, ES2025 JavaScript + DOM/CSSOM/Shadow DOM/Observers/Custom Elements/Web Animations/WebCrypto/Streams/Fetch, WebIDL, capability-gated URL/network policy, persistent origin storage, multi-process IPC, and an embeddable headless browser engine.

## Design Principles

1. **Zero `unsafe`, zero FFI:** Every package in this workspace compiles with Blood's pure safe subset — no raw pointers, no C shims, no platform windowing coupling.
2. **Explicit capabilities (`caps: []` by default):** 8 of 10 packages declare empty capabilities (`caps: []`); only `web-storage` and `browser` request `[.Clock, .Fs, .Stdio]`. Network and filesystem access flow through explicit Blood `service` / `layer` / `needs` / `fails` effects.
3. **Flat arenas, `Copy` `u32` handles:** `html.Arena` (`NodeId`), `css.Tree`, `layout.DisplayDoc` (`BlockId`), `paint.DisplayList`, and `js.Heap` (`ObjId`/`StrId`/`FnId`) live in contiguous `Vec`s with zero reference-counting cycles.
4. **Deterministic offline testing:** Every stage is verified with `Net.Offline`, `MemFs`, and `Clock.Fixed` via `provide {}` (`490/490` workspace tests, `0` lint findings).

---

## Architecture

<p align="center">
  <img src="docs/diagrams/engine-pipeline.svg" alt="blood-web Flat-Arena Rendering and Script Pipeline" />
</p>

<p align="center">
  <img src="docs/diagrams/ecosystem-tiers.svg" alt="3-Tier Zero-Unsafe Blood Browser Stack" />
</p>

See [`ARCHITECTURE.md`](ARCHITECTURE.md) for package dependencies, capability boundaries, arena layouts, and planned modularization.

## Workspace Packages

| Directory | Package | Capabilities | Scope |
|---|---|---|---|
| `pkg/web-cap` | `web_cap` | `[]` | WHATWG `Url` (`100%` WPT), charset decode, decompression, `Net`/`AssetNet`/`PermissionPolicy` |
| `pkg/html` | `html` | `[]` | HTML5 tokenizer & 21-mode tree builder (`100%` `html5lib` at `125.6 MB/s`), flat `Arena` |
| `pkg/css` | `css` | `[]` | Selectors L4, Color 4/5, `@layer`/`@scope`/`@container`/`@function`/Nesting, Bloom `RuleIndex` |
| `pkg/layout` | `layout` | `[]` | BFC, IFC, Flexbox, 2D Grid, Tables, Floats, Positioned (`sticky`/`fixed`/abspos), CSSOM metrics |
| `pkg/paint` | `paint` | `[]` | Flat GPU `DisplayList`, gradients, SDF shadows, borders, hit-testing, SVG & Canvas2D recorder |
| `pkg/js` | `js` | `[]` | ES2025 bytecode VM (`99.934%` Test262-full), handle GC, DOM/CSSOM/Shadow/Observers/CE/Streams/Fetch/WebCrypto |
| `pkg/webidl` | `webidl` | `[]` | WHATWG WebIDL parser, embedded browser spec registry, Blood binding codegen |
| `pkg/browser-ipc` | `browser_ipc` | `[]` | Length-prefixed JSON IPC framing, Base64 codec, strict origin `site_key_for_url` policy |
| `pkg/web-storage` | `web_storage` | `[.Clock, .Fs, .Stdio]` | RFC 6265bis `CookieJar`, `bsqlite` `BrowserDb`, HTML `<form>` encoding, TOML settings |
| `pkg/browser` | `browser` | `[.Clock, .Fs, .Stdio]` | Embeddable headless multi-tab engine (history, subresources, `@import`, `view-source:`, PDF) |

---

## Conformance (`v0.11.0`, Blood `0.0.22`)

<p align="center">
  <img src="docs/diagrams/conformance-overview.svg" alt="blood-web v0.11.0 Official Spec Conformance Scoreboard" />
</p>

- **HTML5 (`html5lib-tests`, 57 `.dat`):** `1,792 / 1,792` (**100.0%**) at `125.6 MB/s`
- **WHATWG URL (`urltestdata.json`):** `987 / 987` (**100.0%**)
- **WPT `css/` + `dom/`:** `227/227` (**100.0%**) · `165/169` (**97.6%**, `99.96%` subtests)
- **WPT Expanded (`1,145` files):** `1,117 / 1,145` (**97.6%**) files · `88,028 / 88,061` (**99.96%**) subtests (`0` timeouts)
- **WPT Round 2 (`2,280` files across 27 suites):** `1,581 / 2,280` (**69.3%**) files · `53,969 / 58,206` (**92.7%**) subtests (Modern CSS `69.9%`/`81.8%`, DOM/WebComp `61.6%`/`89.0%`, Web APIs `92.3%`/`99.2%` incl. pure-Blood modern + PQC WebCrypto `99.6%`)
- **All 3,821 official WPT files combined:** `3,090 / 3,821` (**80.9%**) files · `153,844 / 158,118` (**97.3%**) subtests
- **TC39 Test262:** `2,415/2,415` (**100%**) 2k · `40,812/40,839` (**99.934%**) full non-Intl/non-AnnexB ES2025
- **Workspace Gate:** `490/490` tests passing · `0` lint findings · `0` `unsafe`

---

## Usage

Import any package directly via `--path`:

```sh
blood pkg add github:adonm/blood-web@v0.11.0 --path pkg/html
blood pkg add github:adonm/blood-web@v0.11.0 --path pkg/css
blood pkg add github:adonm/blood-web@v0.11.0 --path pkg/layout
blood pkg add github:adonm/blood-web@v0.11.0 --path pkg/paint
blood pkg add github:adonm/blood-web@v0.11.0 --path pkg/js
blood pkg add github:adonm/blood-web@v0.11.0 --path pkg/browser --caps Clock,Fs,Stdio
```

## Development

Toolchain management uses **[Thorn](https://github.com/anomalyco/thorn)** (`project.js`, `thorn/blood.js`, `thorn.lock` pinning Blood `0.0.22`) plus Clang 16+:

```sh
thorn install                           # install locked Blood 0.0.22
thorn run -- ./scripts/dev.sh check     # incremental check via BLOOD_DAEMON=1
thorn run -- ./scripts/dev.sh lint      # 0 lint findings across all 10 packages
thorn run -- ./scripts/dev.sh test-fast # VM lane across all 8 pure packages
thorn run -- ./scripts/dev.sh test-io   # native lane for web-storage and browser
thorn run -- ./scripts/dev.sh verify    # full CI gate
```

## License

Apache-2.0 — see [`LICENSE`](LICENSE).
