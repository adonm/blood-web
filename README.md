# blood-web

Pure-Blood (**zero `unsafe`, zero FFI**) modular web-platform engine workspace — 13 coupled Apache-2.0 packages covering HTML5, CSS3/4/5, Layout, Paint, ES2025 JavaScript + DOM/CSSOM/Shadow DOM/Observers/Custom Elements/Web Animations/WebCrypto/Streams/Fetch, WebIDL, capability-gated URL/network policy, WebAssembly + Tier-2 JS→Blood AOT, persistent origin storage, multi-process IPC, agent automation, and an embeddable headless browser engine.

## Design Principles

1. **Zero `unsafe`, zero FFI:** Every package in this workspace compiles with Blood's pure safe subset — no raw pointers, no C shims, no platform windowing coupling.
2. **Explicit capabilities (`caps: []` by default):** 9 of 13 packages declare empty capabilities (`caps: []`); only `web-storage` `[.Clock, .Fs, .Stdio]`, `browser` `[.Clock, .Fs, .Stdio, .Scheduler]`, `automation` `[.Clock, .Fs, .Stdio, .Scheduler]`, and `js-blood-aot` `[.Fs, .Process, .Env]` request capabilities. Network and filesystem access flow through explicit Blood `service` / `layer` / `needs` / `fails` effects.
3. **Flat arenas, `Copy` `u32` handles:** `web_html.Arena` (`NodeId`), `css.Tree`, `layout.DisplayDoc` (`BlockId`), `paint.DisplayList`, and `js.Heap` (`ObjId`/`StrId`/`FnId`) live in contiguous `Vec`s with zero reference-counting cycles.
4. **Deterministic offline testing:** Every stage is verified with `Net.Offline`, `MemFs`, and `Clock.Fixed` via `provide {}` (`699/699` package tests, `0` lint findings).

---

## Architecture

<p align="center">
  <img src="docs/diagrams/engine-pipeline.svg" alt="blood-web Flat-Arena Rendering and Script Pipeline" />
</p>

<p align="center">
  <img src="docs/diagrams/ecosystem-tiers.svg" alt="3-Tier Zero-Unsafe Blood Browser Stack" />
</p>

See [`ARCHITECTURE.md`](ARCHITECTURE.md) for package dependencies, capability boundaries, and arena layouts, and [`ROADMAP.md`](ROADMAP.md) for the multi-sprint conformance, pure-safe JS VM performance, SIMD/parallel engine, and opt-in JIT roadmap.

## Workspace Packages

| Directory | Package | Capabilities | Scope |
|---|---|---|---|
| `pkg/web-cap` | `web_cap` | `[]` | WHATWG `Url` (`100%` WPT), charset decode, decompression, `Net`/`AssetNet`/`PermissionPolicy` |
| `pkg/html` | `web_html` | `[]` | HTML5 tokenizer & 21-mode tree builder (`100%` `html5lib` at `125.6 MB/s`), flat `Arena` |
| `pkg/css` | `css` | `[]` | Selectors L4, Color 4/5, `@layer`/`@scope`/`@container`/`@function`/Nesting, Bloom `RuleIndex` |
| `pkg/layout` | `layout` | `[]` | BFC, IFC, Flexbox, 2D Grid, Tables, Floats, Positioned (`sticky`/`fixed`/abspos), CSSOM metrics |
| `pkg/paint` | `paint` | `[]` | Flat GPU `DisplayList`, gradients, SDF shadows, borders, hit-testing, SVG & Canvas2D recorder |
| `pkg/js` | `js` | `[]` | ES2025 bytecode VM + SMI/NaN-boxed RegVM, handle GC, DOM/CSSOM/Shadow/Observers/CE/Streams/Fetch/WebCrypto |
| `pkg/webidl` | `webidl` | `[]` | WHATWG WebIDL parser, embedded browser spec registry, Blood binding codegen |
| `pkg/browser-ipc` | `browser_ipc` | `[]` | Length-prefixed JSON IPC framing, Base64 codec, strict origin `site_key_for_url` policy, Landlock/SHM ring plan |
| `pkg/wasm` | `wasm` | `[]` | Pure-Blood WebAssembly 1.0 + SIMD128 VM and Wasm→Blood `-O3` AOT compiler |
| `pkg/js-blood-aot` | `js_blood_aot` | `[.Fs, .Process, .Env]` | TIER-2 JS/RegIR → pure-safe Blood → LLVM `-O3` `cdylib`, BLAKE3 disk cache, live deopt |
| `pkg/web-storage` | `web_storage` | `[.Clock, .Fs, .Stdio]` | RFC 6265bis `CookieJar`, `bsqlite` `BrowserDb`, HTML `<form>` encoding, TOML settings |
| `pkg/browser` | `browser` | `[.Clock, .Fs, .Stdio, .Scheduler]` | Embeddable headless multi-tab engine (history, subresources, `@import`, `view-source:`, PDF) |
| `pkg/automation` | `automation` | `[.Clock, .Fs, .Stdio, .Scheduler]` | Headless automation: `SessionPool`, CDP, WebDriver BiDi, MCP server, semantic diff snapshots & audit |

---

## Conformance (`v0.13.0`, Blood `0.0.25`)

<p align="center">
  <img src="docs/diagrams/conformance-overview.svg" alt="blood-web v0.13.0 Official Spec Conformance Scoreboard" />
</p>

- **HTML5 (`html5lib-tests`, 57 `.dat`):** `1,792 / 1,792` (**100.0%**) at `125.6 MB/s`
- **WHATWG URL (`urltestdata.json`):** `987 / 987` (**100.0%**)
- **WPT `css/` + `dom/`:** `227/227` (**100.0%**) · `165/169` (**97.6%**, `99.96%` subtests)
- **WPT Expanded (`1,145` files):** `1,126 / 1,145` (**98.3%**) files · `88,029 / 88,062` (**99.96%**) subtests (`0` timeouts)
- **WPT Round 2 (`2,280` files across 27 suites):** `2,214 / 2,280` (**97.1%**) files · `55,992 / 58,319` (**96.0%**) subtests (Modern CSS `86.4%`/`94.1%`, DOM/WebComp `77.4%`/`91.8%`, Web APIs incl. pure-Blood modern + PQC WebCrypto, KangarooTwelve `148/148`)
- **All 3,821 official WPT files combined:** `3,425 / 3,821` (**89.6%**) files · `155,868 / 158,232` (**98.5%**) subtests
- **TC39 Test262:** `2,415/2,415` (**100%**) 2k · `40,839/40,839` (**100.0%**) full non-Intl/non-AnnexB ES2025
- **Workspace Gate:** `699/699` package tests passing · `0` lint findings · `0` `unsafe`

---

## Usage

Import any package directly via `--path`:

```sh
blood pkg add github:adonm/blood-web@v0.13.0 --path pkg/web-cap
blood pkg add github:adonm/blood-web@v0.13.0 --path pkg/html
blood pkg add github:adonm/blood-web@v0.13.0 --path pkg/css
blood pkg add github:adonm/blood-web@v0.13.0 --path pkg/layout
blood pkg add github:adonm/blood-web@v0.13.0 --path pkg/paint
blood pkg add github:adonm/blood-web@v0.13.0 --path pkg/js
blood pkg add github:adonm/blood-web@v0.13.0 --path pkg/webidl
blood pkg add github:adonm/blood-web@v0.13.0 --path pkg/browser-ipc
blood pkg add github:adonm/blood-web@v0.13.0 --path pkg/wasm
blood pkg add github:adonm/blood-web@v0.13.0 --path pkg/js-blood-aot --caps Clock,Fs,Process,Env
blood pkg add github:adonm/blood-web@v0.13.0 --path pkg/web-storage --caps Clock,Fs,Stdio
blood pkg add github:adonm/blood-web@v0.13.0 --path pkg/browser --caps Clock,Fs,Stdio,Scheduler
blood pkg add github:adonm/blood-web@v0.13.0 --path pkg/automation --caps Clock,Fs,Stdio,Scheduler
```

## Development

Toolchain management uses **[Thorn](https://github.com/anomalyco/thorn)** (`project.js`, `thorn/blood.js`, `thorn.lock` pinning Blood `0.0.25`) plus Clang 16+. All workspace tooling is 100% pure Blood under `tools/dev/`, `tools/wpt-runner/`, and `tools/js-bench/` (zero Bash/Python scripts):

```sh
thorn install                                         # install locked Blood 0.0.25
thorn run -- blood build --release dev.main -o .tmp/blood-web-dev
thorn run -- .tmp/blood-web-dev check                 # incremental check via BLOOD_DAEMON=1
thorn run -- .tmp/blood-web-dev lint                  # 0 lint findings across pkg/ and tools/
thorn run -- .tmp/blood-web-dev lint-changed main     # lint only packages touched since main
thorn run -- .tmp/blood-web-dev test-fast             # VM lane across all 9 pure packages
thorn run -- .tmp/blood-web-dev test-io               # native lane for web-storage and browser
thorn run -- .tmp/blood-web-dev verify                # full CI gate
```

### Pure-Blood WPT Harness, JS Benchmarks & Swarm Worktrees

`tools/wpt-runner/`, `tools/js-bench/`, and `tools/dev/` are first-class pure-Blood workspace binaries linking `pkg/*` directly:

```sh
# Build wpt-runner (--dev fastest inner loop, --fast --opt 1, --release, --pgo)
thorn run -- .tmp/blood-web-dev wpt-build --dev
thorn run -- .tmp/blood-web-dev wpt-build --release

# Curated 42-file cross-track canary suite (tools/dev/wpt_canary.json)
thorn run -- .tmp/blood-web-dev wpt --dev --smoke

# Re-run ONLY failing files from a previous JSON run and print exact delta
thorn run -- .tmp/blood-web-dev wpt --dev --failing-from /tmp/prev_wpt.json --suite css-nesting,fetch/request

# Run target suites and diff against a baseline JSON (non-zero exit on regression)
thorn run -- .tmp/blood-web-dev wpt --dev --suite css-cascade --diff /tmp/baseline.json --fail-on-regression

# Pure-Blood JS + DOM comparative benchmark suite (--release & --pgo vs node/bun/deno/qjs)
thorn run -- .tmp/blood-web-dev bench-build --pgo
thorn run -- .tmp/blood-web-dev bench --compare --out /tmp/bench.json

# Bootstrap & clean isolated swarm worktrees with btrfs-reflink warm Blood K2 caches
thorn run -- .tmp/blood-web-dev worktree my-track main
thorn run -- .tmp/blood-web-dev worktree-clean my-track
```

## License

Apache-2.0 — see [`LICENSE`](LICENSE).
