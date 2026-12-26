# blood-web Roadmap

`blood-web` is a pure-Blood (**zero `unsafe`**, `9/13` core packages strictly `caps: []`, single audited `dl_loader` FFI boundary in `pkg/js-blood-aot`, **`349k` LoC verified `13/13 PASS` by `blood-web-dev audit-safety`**) web-platform engine workspace.

Our twin north stars:
1. **Standards Conformance:** 97%+ WPT Round 2 (**97.1%**, `2,213/2,280`, target 98%+), 99%+ WPT Expanded (currently **98.3%**, `1,126/1,145`, `100.0%` subtests), 99.9%+ TC39 Test262, 100% `html5lib` & WHATWG URL.
2. **Engine Speed & Maintainability:** Become the **fastest pure-safe JS engine on earth** (matching or beating QuickJS, QuickJS-NG, Boa, Nova, Hermes, and V8 `--jitless` at `1.00×` in pure `caps: []` Blood), then rival **V8 / JavaScriptCore / Bun** via **Tier 0 + Tier 2** (`pkg/js` Register VM + `pkg/js-blood-aot` JS → Pure Safe Blood `caps: []` → LLVM `-O3`), backed by SIMD parsers, unified parallel CSS, incremental Fragment-Tree layout, WebIDL-generated bindings, and an agent-native headless automation surface.

---

## Completed Milestones

- [x] **v0.1–v0.12.0:** 10-package pure-Blood web stack (`html`, `css`, `layout`, `paint`, `js`, `webidl`, `web-cap`, `browser-ipc`, `web-storage`, `browser`), `100%` `html5lib` (`125.6 MB/s`), `100%` WHATWG URL, `99.934%` Test262-full, `97.6%` WPT Expanded (`1,118/1,145`), `83.9%` WPT Round 2 (`1,914/2,280`), `490/490` tests, `0` lint findings, `0` `unsafe`.
- [x] **Sprint 15 (`s15-integration`):**
  - Modularized `pkg/js` into 28 domain files + centralized `native_ids.blood` + promoted hot `Vm` fields.
  - Modularized `pkg/css` (9 files) and `pkg/layout` (11 files) + sparse table span tracks (`span-limits`) + hot-path speedups.
  - Built first-class workspace `tools/wpt-runner`, unified `scripts/wpt_cli.py` (`--smoke`, `--failing-from`, `--diff --fail-on-regression`), and upgraded toolchain to **Blood `0.0.23`** with **btrfs-reflink warm worktree cache seeding** (`2.85s` warm `--dev` builds, `0.18s` incremental no-op).

---

## Sprint 16 (Completed on `s15-integration`) — WPT Round 2 90%+ Conformance Swarm

Five file-disjoint parallel tracks pushed WPT Round 2 past **91%+** (**+162 all-pass files** combined with **0 regressions** across all 5 tracks):

- [x] **16A (`s16-cssom-cascade`, `3a9004e`):** **+36** all-pass files (`cssom` `209→243/272` 89.3%, `css-cascade` `82→84/95` 88.4%, `css-nesting` `25/26`), `+169` subtests, `0` regressions.
- [x] **16B (`s16-ce-shadow`, `99eb330`):** **+16** all-pass files (`custom-elements` `153→166/206` 80.6%, `shadow-dom` `127→130/154` 84.4%), `+93` subtests, `0` regressions.
- [x] **16C (`s16-dom-events-apis`, `b6fb785`):** **+45** all-pass files (`dom/nodes` `222→256/274` 93.4%, `dom/events` `46→56/62` 90.3%, `streams/readable` `19→20/20` 100%), `+118` subtests, `0` regressions.
- [x] **16D (`s16-observers-geom`, `d9b4758`):** **+32** all-pass files (`intersection-observer` `107→133/150` 88.7%, `resize-observer` `26→32/34` 94.1%), `+69` subtests, `0` regressions.
- [x] **16E (`s16-anim-layout`, `5213441`):** **+34** all-pass files (`css-animations` `115→128/138` 92.8%, `css-transitions` `104→114/131` 87.0%, `css-tables` `139→146/149` 98.0%, `css-position` `106→109/110` 99.1%, Expanded `css-flexbox` `358→359/368`), `+244` subtests, `0` regressions.

---

## Sprint 17 — Fastest Pure-Safe JS Engine (`pkg/js`, Target: Beat QuickJS & V8 `--jitless`)

Applying lessons from **Zipp**, **Ladybird LibJS**, **QuickJS**, **Nova**, **JavaScriptCore**, and **Blood `0.0.23`** zero-`unsafe` primitives:

### Wave 1 (Completed on `s15-integration` — `2.65×` Cumulative Pure-Blood Speedup!)
- [x] **17A (`s17-bench-pgo`, `8e821db`):** Pure-Blood `tools/js-bench/` (13 JS+DOM workloads, ABBA comparative harness vs `node`/`bun`/`deno`/`qjs`, `13/13 ALL_CORRECT=1`) + 0-stale 2-stage PGO+ThinLTO pipeline (**1.237× / +19.14%** geomean speedup; **1.51×** DOM).
- [x] **17B (`s17-vm-hotpath`, `5925e12`):** `@cold` unwind outlining, `@overflow(wrap)`, zero-clone views + `@budget(max_heap_allocs: 0)`, compact indexed `IcEntry` + 4-way polymorphic/proto/method ICs, cold `Object`/`Env` side-tables, Cons rope strings, and interleaved generational nursery GC — **2.141× (+53.3%)** geomean speedup on `blood-pgo` (`proto-method-hot` **8.77×**, `promise-microtask` **2.90×**, `map-set-heavy` **2.51×**, `json-roundtrip` **2.75 ms** vs Node V8 **5.25 ms**; microbench `str_concat` **104.24×**, `proto_method` **17.97×**, `-80%` RSS).

### Wave 2 (4/4 Completed on `s15-integration`!)
- [x] **17C (`s17-nanbox-regvm`, `6086560`):** 8-byte zero-`unsafe` NaN-boxed `u64` `NanVal` + immediate `i32` SMI (`pkg/js/nanval.blood`), interned `AtomId(u32)` shapes, explicit-frame 3-address Register VM (`pkg/js/regvm.blood`, 36-byte `RegFrame`, fused loop/compare ops, O(1) `StrRope`, zero-Vec Promise microtasks) — **`-38.8%` VM instructions**, **`4.11×` `loop-arith`**, **`2.64×` `typedarray-math`**, **`2.19×` `string-concat-rope`**, **`2.06×` `array-push-sum`**, **`6,911/6,911` `gethtml.html`**, `0` lint, `0` regressions.

### Wave 3B & 4B & 5A (Completed on `s15-integration`!)
- [x] **17D-core (`s19-tier0-tier2-wire`, `2a7e7d2`):** Exhaustive 256-arm `u8` threaded opcode dispatch (`op_tags`/`op_data`, zero `_` wildcard), hot-loop `mut [NanVal]` slice window, zero-frame `numeric_leaf`, `@inline(always)` NaN/heap/IC helpers, `MAX_PARSE_DEPTH = 256` `RangeError` guard, and `blood-single-pgo` (`loop-arith` **10.4×**, `proto-method-hot` **21.6×**, `typedarray-math` **6.8×**, `array-push-sum` **5.7×**).
- [x] **17D-v2 (`s17d-tier0-turbo-v2`, `7dff5e9`):** Flat contiguous 8-slot inline word pool (`0` per-object `Vec` mallocs), `std.SecureMap` HashDoS hardening across script-controlled maps, 4-way watched transition ICs + lazy `Shape.enum_keys`, zero-frame `inline_leaf`, dense `Array.copy_within`, `std.simd.u8x32` RegExp scanner, and sticky-mark-bit minor GC (**13/13** interleaved ABBA faster than `2a7e7d2`).
- [x] **17D-String (`s20-js-string-rope-100x`, `da86264`):** Fixed `JumpIfFalseKeep`/`JumpIfTrueKeep` RegVM demotion bug + O(1) ASCII `charCodeAt`/`s[i]`/`slice`/`indexOf`, zero-clone string views, 128-entry ASCII single-char intern table, O(1) in-place rope flattening, `@budget(max_heap_allocs: 0)` hot string lexer — **`rw-template` ~223× (`4,556 → 20.42 ms`)**, **`rw-js-lexer` ~154×**, **`rw-markdown` ~62×**, **`rw-yaml-ini` ~44×** (`ALL_CORRECT=1`).
- [ ] **17D-Remaining:** Lazy per-function bytecode compilation & prebuilt VM startup heap snapshot (`bind.Pack`).

---

## Sprint 18 — Whole-Engine Performance, SIMD & Maintainability (Completed on `s15-integration`!)

### Wave 1–5 (All Completed on `s15-integration`!)
- [x] **18A + 20-HTML (`48f83ec`, `733471e`):** Zero-`unsafe` `std.simd.u8x32` HTML5 tokenizer (**922.6 MB/s** `script_style`, **902.7 MB/s** `text_heavy`, **351.3 MB/s** `attrs_heavy`, **180.0 MB/s** 100KB full parse), incremental chunked `StreamingParser` (**143.0 MB/s**, 1-byte/mid-UTF-8 bit-exact parity), and Declarative Shadow DOM (`ShadowRootMeta`).
- [x] **18B + 20A-WebIDL (`7b75055`, `a32d925`):** Build-time WebIDL → Blood binding generator expanded to **79 interfaces + `WebAssembly` namespace**, **784 `HostBridgeRegistry` members** (**519 JIT-direct**, **320 pure fast getters**, **99 `node_projection`**), `0.80 ms` parse / `2.94 ms` 1 MB zero-lint Blood codegen.
- [x] **18T (`1481ea1`, `aec012e`, `ea0061f`, `4ef4ac8`):** 100% pure-Blood `tools/dev/` CLI (`wpt`, `worktree`, `audit-safety` 13/13 PASS across `339k` LoC, `bench-all`, VM-first `test-changed`, native Blood `pbt` runner with `--all-reaching` & `--skip-tag slow-aot`).
- [x] **18C + 18E + 20A-CSS + 20-CSS-SIMD (`752b5ba`, `6e90fda`, `d3beae1`, `f101616`, `17beedb`):** `std.simd.u8x32` CSS tokenizer (**227.5 MB/s**), single-pass `@layer`/`@media`/`@supports`/`@container`, 256-bit counting `AncestorBloom` (**11.8×** faster descendant restyle), Stylo `InvalidationSet` (**467.8×**), in-place `RuleIndex` splice (**68.6×–72.8×**), canonical CSSOM `DeclBlock`/shorthand/selector serializer & `@property` registry (`908.8 ns`).
- [x] **18D + 20-Layout (`9ee3684`, `3d4761c`):** Immutable `FragmentTree` + O(dirty_path) `IncrementalLayoutState` (**110.1×** faster 1,000-node relayout: `1.32 ms → 12.0 µs`, 0-ULP bit-exact), CSS Grid Subgrid, and CSS Anchor Positioning Level 1 (`~813 ns/anchor`, `flip-block`/`flip-inline`).
- [x] **20-Paint (`bcfec7a`):** Pure-safe `std.simd` RGBA span rasterizer (**21.3 GB/s / 12.61×** blend, **3,657 FPS** 720p full-frame), 64×64 incremental damage-rect `TileCache` (**11.17 µs / 179.3× vs scalar**, `99.2%` tile reuse), and direct `FragmentTree` → `DisplayList` (`@budget(max_heap_allocs: 0)` `HeadlessNoPaint`).
- [x] **19-Browser + 20-Browser/Auto (`01683f2`, `e05aea7`):** Wired `IncrementalLayoutState` + `RuleIndex` splice + `HeadlessNoPaint` end-to-end into `pkg/browser` (**40.1×** 1,000-node inline mutation `25.9 µs`, **30.8×** rule splice `33.7 µs`) & `pkg/automation` (**55.7×** CDP style mutation `56.7 µs`).
- [x] **19-Harness + 20-WPT (`7936890`, `aea7d67`, `7ce525f`, `5aaa200`):** Pure-Blood WPT harness + zero-regression sweeps pushing **WPT Round 2 to `97.1%` (`2,213/2,280`, +54 files in Wave 5E)** and **WPT Expanded to `98.3%` (`1,126/1,145`, `100.0%` subtests)** with `0` regressions (`566/566` workspace tests).
- [x] **19-SIMD-WebCap + 20-URL/Net (`2ae1241`) & 20-Storage/IPC (`bce4814`):** `std.simd.u8x32` WHATWG URL (**666.9 MB/s / 98.9 ns/URL**), percent-encode (**361.8 MB/s**), `UrlPattern` (**249.2 ns/match**), RFC 9111 `HttpCache`, Fetch CORS & CSP3 (`pkg/web-cap`, `caps: []`); cyclic binary structured-clone (**1.56M/s**), IDB `KeyRange`/secondary index (**1.53M/s**), `StorageQuotaManager`, and BLAKE3 constant-time `OriginCapToken` SPSC `IpcRingBuffer` (**6.73M frames/s**).

---

## Sprint 19 — Tier 0 + Tier 2: JS → Pure Safe Blood (`caps: []`) → LLVM `-O3` (`pkg/js-blood-aot`)

Primary architecture: **Tier 0** (world-class pure-Blood NaN-boxed Register VM + Lite Loop, 0 ms compile) + **Tier 2** (**JS → Pure Safe Blood (`caps: []`, zero `unsafe`) → LLVM `-O3` `cdylib` with BLAKE3-256 disk cache + static AOT mode**) — delivering full LLVM `-O3` + AVX2/NEON peak throughput with **zero hand-written assembly**, **zero W^X `mprotect` attack surface**, full cross-arch portability (x86-64, ARM64, Wasm), and **compile-time Blood safety/capability verification of every JIT-compiled JS function**:

- [x] **19T2 (`0ca5fde`) & 19T2-Fast (`8a62aa7`):** Typed RegIR + verifier + structured `while` emitter (`caps: []`, zero `unsafe`, `0` lint), persistent `BLOOD_DB` + `BLOOD_DAEMON=1` (**152 ms** Dev / **224 ms** Peak cold compile; **45 µs** BLAKE3 disk cache + **155 µs** `dlopen`), `std.simd` (`f64x4`/`i32x4`).
- [x] **19B-1 & 19B-2 & 19B-3 (`2a7e7d2`, `48bc25a`, `29516b6`):** Live inverted-dep Tier-0 RegVM ↔ Tier-2 `Tier2Engine` wired into `pkg/js-blood-aot` and `tools/js-bench --tier2` — **8/8 real-JS kernels promoted with 100% bit-exact parity & live mid-loop deopt** (`fib-rec` **0.40 ms** vs Node `1.02 ms`, `loop-arith` **0.33 ms** vs Node `0.75 ms`, `prop-ic-mono` **0.47 ms** vs Node `0.81 ms`, `prop-ic-poly` **0.47 ms** vs Node `0.88 ms`, `typedarray-math` **0.22 ms**, `proto-method-hot` **0.31 ms**, `array-push-sum` **0.24 ms** beats Node `0.25 ms`, `matrix-dot-simd` **0.28 ms**), plus **50/50** differential fuzzer (`Tier-0 == Tier-2 == Node`, `13` live deopts, `3/3` stack safety).
- [x] **19B-4 (`50afe76`):** Expanded live Tier-2 lowering to 4 real-world kernels with 100% lockstep parity & verified mid-loop live deopts (`Map.prototype.get` mutation & non-ASCII `GuardAscii`): `map-set-heavy` (**0.42 ms** / **9.94×**, **2.5× faster than Node**), `string-concat-rope` (**0.20 ms** / **13.07×**, **3.5× faster than Node**), `rw-matrix-simd` (**0.66 ms** / **49.71×**), and `charcode-scan` (**0.54 ms** / **8.72×** over `17D-String` Tier-0). Remaining: off-thread background compilation & direct `HostMember` Tier-2 fast entries.

---

## Sprint 20 — Pure-Blood Wasm, Single-Module IR, Headless Automation & Core Unification

- [x] **20A-Prep (`a32d925`, `d3beae1`):** Canonical `pkg/css` CSSOM `DeclBlock`/`@property`/`RuleIndex` splice API + 79-interface `pkg/webidl` `HostBridgeRegistry` codegen ready for `pkg/js` deduplication.
- [x] **20B (`580b937`, `d71366b`):** Pure-Blood `caps: []` zero-`unsafe` WebAssembly 1.0 + SIMD128 VM (`pkg/wasm`, ~525M instrs/s) **plus Wasm → Pure Safe Blood (`caps: []`, zero `unsafe`, `0` lint) → LLVM `-O3` AOT compiler (`36.7×–899.8×` speedup: `sum(1M)` 899.8×, `sort256` 173.6×, `simd_dot_100k` 168.1×, `fib(28)` 103.2×)** and `WebAssembly` JS host bridge.
- [x] **20C (`48bc25a`):** Single-module LLVM IR + 2-stage PGO + tail-dup + `ld.lld --symbol-ordering-file` (`--single`, `--single-pgo`), 8 real-world JS app workloads (`--realworld`), and seeded differential random-JS fuzzer (`--fuzz --fuzz-node`).
- [x] **20D (`30e8d5f`, `e05aea7`):** Pure-Blood headless automation (`pkg/automation`: `SessionPool`, CDP, WebDriver BiDi, 11-tool MCP server, Markdown/A11y/JSON extraction on `HeadlessNoPaint` + `FragmentTree` + incremental relayout).
- [ ] **20E — Decouple `pkg/js` → `pkg/web-runtime` & Extract Standalone `adonm/blood-js` Repo (Unblocked — ready next):**
  - **Step 1 (In-Repo Package Split):** Separate the pure ES2025 JS engine (`pkg/js`, ~30–40k LoC, dep: `regex` only, `caps: []`, zero `unsafe`) + Tier-2 compiler (`pkg/js-blood-aot`) + `tools/js-bench` from the ~140k LoC browser DOM/CSSOM/Web APIs layer (`pkg/web-runtime`), connecting via a clean `HostBridge` / `NativeRegistry` + `pkg/webidl` codegen boundary (cuts native rebuild & VM test times **4–5×** and removes all `html`/`css`/`layout` deps from `pkg/js`).
  - **Step 2 (CSSOM Unification, Standalone `adonm/blood-js` & Zero-Import `wasm32` Target):** Delegate `pkg/web-runtime` CSSOM/shorthands/`@property` onto `pkg/css/cssom_api.blood` & `property_registry.blood`; extract `pkg/js` + `pkg/js-blood-aot` + `pkg/wasm` + `tools/js-bench` + Test262 into standalone **`adonm/blood-js`** with a clean `SandboxHost` boundary (`maxSteps`, `maxMemoryBytes`, `deadline_ms`, `determinism: { nowMs, seed }`) and a zero-import `wasm32-unknown-unknown` `cdylib` target (`-z stack-size=8388608` + `wasm-opt -Os --all-features`) for npm/Workers embedding.

---

## Sprint 21 — Agent-Native Automation, Standalone Headless CLI, VM-First PBT, JS Tier-0.5/Snapshots & OS Sandboxing

Incorporating Blood-native property testing and high-leverage architectural ideas (agent-native diff UX, drop-in Playwright BiDi binary, `bloodjs`-inspired pure-interpreter/AOT/snapshot upgrades, kernel-sealed per-document process isolation):

- [x] **21-PBT-Core (`e510efc`, `674fe5e`, `4ef4ac8`):** VM-first `blood-web-dev test-changed` & `blood-web-dev pbt` CLI (`--engine vm --tag pbt`, 7 pure non-JS packages in **22s** warm, `pbt` in **4s**) + **29 Blood-native `@tag("pbt")` `(seed: u64, mut t: std.Tape)` VM-lane oracle suites** across `html`, `css`, `layout`, `paint`, `web-cap`, `wasm`, `webidl`, `browser-ipc`, and `web-storage` (`9,568+` `--fuzz 3s` trials, already caught & fixed a real CSSOM `var()` longhand collapse bug in `17beedb`).
- [x] **21-PBT-JS (`e239be5`):** **5 Blood-native `--engine vm` `@tag("pbt")` differential suites** in `pkg/js/pbt_tests.blood` (`34` total workspace-wide: RegVM vs StackVM parity, ASCII/rope vs UTF-16 equivalence, flat inline-slot heap + transition IC + sticky minor GC, `SecureMap` `Map`/`Set` + dense `Array`, and lexer/parser/VM crash-freedom; `140` `--fuzz 3s` cases / `34,859` edges, `0` lint).
- [ ] **21A (In Flight — `s20-agent-diff-audit`) — Agent-Native Diff Snapshots, Monotonic Refs, Occlusion Refusal & Visual `browser_audit` (`pkg/automation`):**
  - Token-minimal semantic diffs (`+` added, `-` removed, `~` mutated, `!` console/network/focus/overflow warnings) returned on actions instead of re-dumping full trees.
  - Monotonic never-reused `@eN` element refs + `"text=..."` locators.
  - Layout-backed actionability checks refusing clicks/typing on hidden, disabled, zero-size, or `FragmentTree`-occluded controls with exact reasons.
  - `browser_audit` MCP/API command flagging occluded interactive controls, horizontal overflow, `overflow: hidden` clipping, missing accessible names, and zero-size controls.
- [x] **21B (`4415053`) — Standalone `tools/blood-headless` CLI & Drop-In Playwright/Puppeteer BiDi/CDP/MCP Server:**
  - Single pure-Blood binary (`0` `unsafe`/`extern`, `10/10` tests) supporting `blood-headless mcp` (stdio MCP), `blood-headless cdp`, `blood-headless bidi`, `blood-headless driver [--port 4444]` (`std.sys.Poll`-multiplexed loopback HTTP/1.1 + RFC 6455 WebSocket server with DNS-rebinding `Host`/`Origin` 403 guards for drop-in Playwright/Puppeteer/Selenium WebDriver BiDi & CDP), and `blood-headless run <file> then <action>...` chained agent CLI.
- [ ] **21C — Pure-Safe JS Tier-0.5, General AOT Range/SIMD & Resumable VM Snapshots (`pkg/js` + `pkg/js-blood-aot` → `adonm/blood-js`, queued right after 20E):**
  - **Unboxed Numeric/TypedArray Sub-Interpreter (`num_loop`):** Lower hot numeric/TypedArray loops into compact `u64` micro-ops executing on stack `[i64; 64]` + `[f64; 64]` register files with `std.mem.take`-borrowed TypedArray slices, hoisted loop invariants, adaptive `i64 → f64` widening retry on overflow, and atomic exact-PC bailout back to `RegVM` (zero machine code, 0 ms compile).
  - **Zero-Frame Inline Callback Evaluator (`cb_fast`):** Evaluate straight-line `<= 32`-op / `<= 16`-reg closures passed to `Array.prototype.{forEach, map, filter}` on a stack `[u64; 16]` array with a local 2-shape polymorphic property IC (plus tight specializations like `arr.filter(o => o.prop)`), bailing at exact index `i` on getter/Proxy/miss.
  - **Self-Validating Prototype-Chain Shape ICs (`ChainIc`) & Fast `{...obj}` / `Object.keys`:** 2-way associative `(receiver_shape, proto_shape_1..4, slot, depth)` + `CHAIN_MISSING` table (`64 → 4,096` entries, zero prototype invalidation tracking) plus cached `plain_shape` bitset for O(1) `{ ...from }` shape-copying and `Object.keys`/`for..in` fast paths.
  - **Fixed-Point Value/Range Analysis (`aot_range`) & General 4-Wide `f64` SIMD (`pkg/js-blood-aot`):** Widening + 2-round narrowing fixed-point over `AV { lo, hi, int, nan, nz, und, t, f }` proving exact integer bounds (`±2^53-1`), absence of `NaN`/`-0`/`undefined`, proved bounds-check elimination, and general `std.simd.f64x4` auto-vectorization beyond pattern-matched kernels.
  - **Resumable `BJSS`-Style VM Snapshots & Deterministic Confined Sandbox (`pkg/js` + `pkg/automation`):** Checksummed binary serialization of live VM heap, call frames, and suspended `async`/`await` host-call promises for pause/save/restore/resume across processes or machines, paired with `determinism: { nowMs, seed }`, bit-identical cross-arch `Math.*`, and `maxSteps`/`maxMemoryBytes` budgets.
- [ ] **21D — Kernel-Sealed Per-Document Process Sandboxing (`pkg/browser` + `pkg/browser-ipc`):**
  - Pair Blood's compile-time `caps: []` guarantee with Linux OS-level per-site-instance child processes (`seccomp`/Landlock syscall confinement blocking fs/net/exec after startup), communicating exclusively over `pkg/browser-ipc`'s BLAKE3 `OriginCapToken` SPSC ring buffer while the browser process enforces cookies, origins, CORS, CSP3, and storage.
- [ ] **21E — Optional Desktop Shell & Pure-Blood Typography/Media (Future):**
  - Native Linux Wayland/X11 window host, engine-rendered browser chrome, pure-Blood OpenType font shaper/rasterizer, and PDF viewer/exporter.
