# blood-web Architecture

`blood-web` is the **Tier 2** pure-Blood web-platform engine workspace consumed by [Vixen](https://github.com/adonm/vixen), `tools/blood-headless` (drop-in Playwright/Puppeteer BiDi/CDP/MCP server), and downstream standalone JS/Wasm runtimes (`adonm/blood-js`). All **14 workspace packages** and **4 CLI tools** live in one atomic workspace with **zero `unsafe`**, `10/14` core packages strictly `caps: []`, and a single audited `dl_loader` FFI boundary in `pkg/js-blood-aot` (verified `PASS` by `blood-web-dev audit-safety` and guarded by `anveld-dev/bandage`).

---

## 1. Engineering Principles

1. **Zero `unsafe` & Minimal Capability Surface:** Every parser, cascade resolver, layout solver, JS VM, Wasm VM, crypto primitive, and paint rasterizer is 100% pure Blood. `10/14` core packages declare `caps: []` (compile-time proof of zero OS authority). Network access is abstracted behind `web_cap.Net` / `web_cap.AssetNet` services, and `pkg/js` talks to DOM/Web APIs strictly through the `js.HostBridge` effect service.
2. **Flat Arenas & `Copy` `u32` Handles:** Trees, styles, fragments, and JS heaps use contiguous `Vec` storage addressed by `@derive(Copy)` 32-bit handle types (`html.NodeId`, `layout.BlockId`, `js.ObjId`, `js.StrId`, `js.FnId`, `js.HostId`) — no pointer graphs, no reference cycles, deterministic generational handle GC, and trivial binary heap serialization (`bind.Pack` / `BJSS`).
3. **Effect-Typed & Mechanically Enforced Boundaries:** Side-effecting functions declare exact `needs { ... } fails { ... }` signatures. Architectural layering (`layers`), package isolation (`pkg/js` never imports `html`/`css`/`layout`/`web_runtime`), and capability widening (`new-access = "error"`) are mechanically enforced by `bandage.toml` (`anveld-dev/bandage`) and `blood-web-dev audit-safety`.
4. **Single Source of Truth per Spec Domain:** Conformance is gated directly against unmodified upstream `html5lib-tests`, WHATWG URL, WPT (`Expanded`, `Round 2`), and TC39 Test262 — never by editing upstream suites. CSS properties and WebIDL bindings converge onto `pkg/css` (canonical property DB & `DeclBlock`) and `pkg/webidl` (build-time codegen).

---

## 2. Package Dependency & Capability Graph

```text
Layer 0 (caps: [])  web_cap · webidl · browser_ipc (← web_cap)
Layer 1             html (caps: []) · web_storage (← web_cap, html, bsqlite; caps: [.Clock, .Fs, .Stdio])
Layer 2 (caps: [])  css (← html, web_cap)
Layer 3 (caps: [])  layout (← html, css, web_cap)
Layer 4 (caps: [])  paint (← html, css, layout)
                    js (← regex, cache ONLY — zero DOM/CSS/Layout deps!)
                    wasm (← zero workspace deps)
Layer 5             js_blood_aot (← js; caps: [.Env, .Fs, .Process] + single audited dl_loader)
                    web_runtime (← js, html, css, layout, webidl, web_cap; caps: [])
Layer 6 (I/O)       browser (← all core packages; caps: [.Clock, .Fs, .Stdio])
Layer 7             automation (← browser, core; CDP / WebDriver BiDi / MCP)
Layer 8 (Tools)     tools/dev · tools/js-bench · tools/wpt-runner · tools/blood-headless
```

### Arena & Handle Contracts

| Package | Primary Arena | Handle Type | Notes |
|---|---|---|---|
| `pkg/html` | `Arena { nodes: Vec<Node> }` | `NodeId(u32)` | `std.simd.u8x32` HTML5 tokenizer, incremental `StreamingParser` / resumable `ParseSession` (`ParseStep::{NeedElement, RunScript, Done}`) |
| `pkg/css` | `Tree { styles: Vec<ComputedStyle> }` | `NodeId(u32)` | `std.simd.u8x32` tokenizer, 256-bit counting `AncestorBloom`, Stylo `InvalidationSet`, canonical `DeclBlock`, `@property` registry, O(1) cascade origin/layer stacks |
| `pkg/layout` | `FragmentTree` + `IncrementalLayoutState` | `BlockId(u32)` | BFC, IFC, Flexbox, 2D Grid + Subgrid + Grid 3 intrinsic `auto-repeat`, TablesNG 2-pass/rowspan/baseline, Floats, Anchor Positioning, O(dirty_path) incremental relayout |
| `pkg/paint` | `DisplayList` + 64×64 `TileCache` | flat index | Pure-safe `std.simd` RGBA span rasterizer (21.3 GB/s), zero-alloc `HeadlessNoPaint` path |
| `pkg/js` | `Heap` (flat 8-slot inline word pool) + `RegChunk` | `NanVal(u64)` / `u32` IDs | Pure ES2025 VM (`deps: [regex, cache]`): 8-byte NaN-boxed `NanVal`, 3-address Register VM, `HostBridge` service, `std.bigint`/`std.sort`/`std.utf16`/`std.enc`/`std.json`/`cache.Lru` |
| `pkg/js-blood-aot` | RegIR / CFG-SSA `T2IR` → Safe Blood → LLVM `-O3` | `cdylib` + BLAKE3 cache | Zero-`unsafe`, zero-W^X Tier-2 compiler with exact-PC live deopt & `std.simd` vectorization |
| `pkg/web-runtime` | `WebState` + `HostBridge` impl | `HostId(u32)` | DOM, CSSOM, Events, Observers, Fetch, WebCrypto, Custom Elements, Shadow DOM, `dom_parser_driver` |
| `pkg/wasm` | Linear `Memory` + Wasm VM + Wasm→Blood AOT | `u32` handles | WebAssembly 1.0 + SIMD128 interpreter + pure-safe LLVM `-O3` AOT |

---

## 3. Multi-Tier Pure-Safe JS Engine Architecture (`pkg/js` + `pkg/js-blood-aot`)

Synthesized from 20 practical + academic engine design dossiers (`P01`–`P10`, `C08`):

1. **Tier 0 — NaN-Boxed 3-Address Register VM (`pkg/js/regvm.blood`):**
   - 8-byte `NanVal` (`i32` SMI, `f64`, immediate `<=6B` inline ASCII strings, handle tags), exhaustive 256-arm `u8` opcode dispatch, flat contiguous 8-slot object inline word pool, `std.SecureMap` HashDoS-hardened tables.
   - **Self-Validating `ChainIc` & Dictionary Mode (`P03`):** Unified per-way 4-way property IC + 2-way associative `(receiver_shape, proto_shape_1..4, slot, depth)` + `CHAIN_MISSING` table (eliminating global `proto_epoch` deopt storms), `StrId → AtomId` memo for `GetElemR`/`SetElemR`, automatic dictionary-mode fallback (~24 keys / 4 deletes) preventing O(k²) shape explosion on dynamic map objects, and `Shape.plain_shape` + `EnumCache` for bulk `{...obj}` / `Object.keys`.
   - **Zero-Overhead Strings, RegExp & JSON (`P07`):** Zero-copy `SlicedString (base, off, len)` + immediate `<=6B` inline ASCII strings; direct shape-predictive `JsonParser` + SWAR/SIMD `JSON.stringify`; pooled `cache.Lru` RegExp matchers with required-literal `std.simd.u8x32` prefilters and lazy match-result metadata.
   - **Low-Allocation Mutator & Watermark Nursery GC (`P06`):** O(1) ring-buffer microtask queue (eliminating `try_remove(0)`), immutable closure templates on `Chunk` (zero per-closure `source_text`/`params` cloning), inline first-reaction `Promise` slots, watermark bump nursery with uniform write barriers (removing the global `nursery_dirty` kill switch), and linear-time Hayes/sfink ephemeron marking for `WeakMap`/`WeakSet`/`FinalizationRegistry`.
2. **Tier 0.5 — Pure-Safe Sub-Interpreters (0 ms compile, zero machine code):**
   - **`num_loop` & `RecLeaf` (`P01`):** Lower hot numeric/TypedArray inner loops to compact `NumOp` tapes on stack `[i64; 64]`/`[f64; 64]` register files using `std.mem.take`-borrowed TypedArray slices + `std.bytes.load_u64_le`/`store_u64_le`, adaptive `i64 → f64` widening on overflow/`-0`, and exact-PC bailout; plus `RecLeaf` zero-frame small-int self-recursion.
   - **`cb_fast` & Powersort (`P02`):** Evaluate straight-line `<=32`-op closures (including forward-branch `&&`/`if` DAGs) on a stack `[u64; 16]` window with a local 2-shape own-property PIC across `Array.{forEach, map, filter, reduce, flatMap, sort}` and RegVM `CallVar1SubRI` object-arg sites, paired with decorate-sort-undecorate Powersort.
3. **Tier 2 — Generic CFG-SSA Safe-Blood AOT (`pkg/js-blood-aot`, `P04`):**
   - Immutable Tier-0 IC feedback snapshot → Bytecode-to-SSA `T2IR` with explicit phis & `deopt_id` frame states → fixed-point `AV { lo, hi, int, nan, nz, und, t, f }` range analysis (widening + 2 narrowing rounds) → Partial Escape Analysis (PEA) scalar replacement → loop/SLP vectorization to `std.simd.{f64x4, i32x4, u8x32}` → off-thread compilation to `caps: []` Blood → LLVM `-O3` `cdylib` with BLAKE3 caching and canonical-header OSR.
4. **Startup/Resumable Snapshots & Confined `wasm32` (`P05`, `P10`):**
   - Unified checksummed `BJSS` v1 container (64-byte header + per-section CRC32C) powering both build-time `bind.Pack` startup heap snapshots (≥10× faster cold VM creation) and quiescent resumable execution snapshots (suspended `async`/`await` host promises); conservative PreParser lazy compilation; pure-Blood `fdlibm` cross-arch bit-identical `Math.*`; `SandboxHost` (`maxSteps`, `maxMemoryBytes`, `deadline_ms`, virtual clock/PRNG, structured `SandboxTrap`) and zero-import `wasm32-unknown-unknown` `cdylib` target.

---

## 4. Decoupled Web Platform, Parser-Driven DOM & Kernel Sandboxing

1. **Resumable HTML5 `ParseSession` ↔ `dom_parser_driver` (`C01`, `C02`):**
   - `pkg/html` stays strictly `caps: []` with zero JS dependency by exposing a pull-based `ParseSession` over a caller-owned `Arena` yielding `ParseStep::{NeedElement, RunScript, Done}` plus a pure-data `ParseEffect` tape.
   - `pkg/web-runtime/dom_parser_driver.blood` drives steps synchronously: parser-time Custom Element construction (attributes set *after* constructor, fallback `HTMLUnknownElement`, microtask checkpoints when `vm.call_depth == 0`), start-tag Declarative Shadow DOM attachment, re-entrant `document.write`, and scoped/per-document `CustomElementRegistry`.
2. **Zero-Park `HostBridge`, Per-Element Style Cache & Single-Source CSSOM/WebIDL (`P08`, `C04`, `C09`):**
   - Eliminate per-call `WebState`/`Arena` parking and primitive coercion allocations (`dom_to_string_vm`/`dom_to_number_vm` fast paths); dense range-bucketed native dispatch + `PropId` fast entries.
   - Per-element `(node, pseudo, style_epoch)` computed-style cache + `pkg/css/RuleIndex` bucket lookups + O(1) bitmask `revert`/`revert-layer` cascade rollback + epoch-gated transition reconciliation (removing O(P²) snapshotting from property getters).
   - Unify `pkg/web-runtime` onto a `pkg/css` JSON property database (`properties.json`, `DeclBlock`) and `tools/webgen` extending `pkg/webidl/codegen.blood` (targeting `-30k to -40k` LoC reduction).
3. **Kernel-Sealed Per-Document Process Sandboxing (`P09`, Sprint 21D):**
   - Pair compile-time `caps: []` with fail-closed Linux OS confinement: `PR_SET_NO_NEW_PRIVS` → Landlock empty FS/TCP + ABI-6 IPC scope → cgroup v2 caps → `seccomp-bpf` (~40-syscall allowlist, no `exec`/`fork`/`socket`/`open`/`PROT_EXEC`/`io_uring`) → `close_range` FD hygiene.
   - Communicate exclusively over broker-allocated sealed `memfd` SPSC rings (`std.SharedRwPin` atomics + `eventfd` wakeups + `F_SEAL_WRITE` display-list/RGBA blob handoff) with monotonic sequence/nonce/epoch BLAKE3 `OriginCapToken`s while the broker owns SOP, CORS, CSP3, cookies, and storage.

---


---

- **Thorn (`project.js` + `thorn/blood.js` + `thorn.lock`):** Pins Blood `0.0.25` with SHA-256 verification and untouched compiler ELF so K2 std-store manifests remain valid across Linux and macOS.
- **Zero-suppression lint gate (`thorn run -- ./scripts/dev.sh lint`):** Must remain at **0 findings** across all workspace packages (`pkg/` and `tools/`) without `blood-lint.json` suppressions. Use `./scripts/dev.sh lint-changed [base_ref]` for targeted inner-loop linting of only modified packages.
- **Two-lane test suite (`thorn run -- ./scripts/dev.sh test`):**
  - `test-fast` (`BLOOD_TEST_VM=1`): deterministic unit tests across all 8 pure packages.
  - `test-io`: native tests across `web-storage` and `browser`.

## 5. Verification, WPT Harness & Code Quality Governance

- **Pure-Blood `tools/dev` (`blood-web-dev`):** `check`, `lint`, `lint-changed`, `quality` (`bandage --baseline`), `quality-audit` (`bandage audit --base main`), `audit-safety` (zero `unsafe`/FFI & `caps: []` check), `test-changed` (VM-first), `pbt` (34 workspace-wide `@tag("pbt")` oracle suites), `wpt` (`--smoke` canary, `--failing-from`, `--diff --fail-on-regression`), and `bench-all`.
- **`anveld-dev/bandage` Gate (`bandage.toml` + `bandage-baseline.json`):** Enforces top-down architectural `layers`, `pkg/js`/`pkg/wasm`/`pkg/web-cap`/`pkg/web-storage` `[[boundary]]` rules, `new-access = "error"` on capability changes, `untested-change = "warn"`, dead-code/cycle errors, and duplication/complexity ratcheting (`<=5.0%` dup, `max = 35`) across `blood-web` and all related Blood repos.
- **Swarm Worktree Lifecycle:** `blood-web-dev worktree <name> [base_ref]` creates btrfs-reflink-warm isolated worktrees under `../.blood-web-wt/<name>`.
