# blood-web Architecture

`blood-web` is the **Tier 2** pure-Blood web-platform engine workspace consumed by [Vixen](https://github.com/adonm/vixen) and any downstream headless/embedded Blood browser. All 10 packages live in one atomic single-tag workspace with **zero `unsafe`** and **zero FFI**.

---

## 1. Engineering Principles

1. **Zero `unsafe` & zero FFI:** Every parser, cascade resolver, layout solver, JS VM, crypto primitive, and paint recorder is 100% pure Blood.
2. **Minimal capability surface:** 8 of 10 packages declare `caps: []` (compile-time proof of zero OS authority). Only `pkg/web-storage` and `pkg/browser` declare `[.Clock, .Fs, .Stdio]`. Network access is abstracted behind `web_cap.Net` / `web_cap.AssetNet` services and never hard-coded to sockets.
3. **Flat arenas & `Copy` `u32` handles:** Trees and graphs use contiguous `Vec` storage addressed by compact `@derive(Copy)` handle types (`html.NodeId`, `layout.BlockId`, `js.ObjId`, `js.StrId`, `js.FnId`, `js.ExprId`, `js.StmtId`) — no pointer graphs, no reference cycles, and deterministic mark-sweep handle GC in `pkg/js`.
4. **Effect-typed boundaries:** Side-effecting functions declare exact `needs { ... } fails { ... }` signatures. Tests inject `web_cap.Net.Offline`, `std.sys.MemFs`, and `std.sys.Clock.Fixed` via `provide {}`.
5. **Single source of truth per spec domain:** Upstream conformance is gated directly against official `html5lib-tests`, WPT (`url`, `css/`, `dom/`, Expanded, Round 2), and TC39 Test262 — never by modifying upstream suites.

---

## 2. Data-Oriented Pipeline

<p align="center">
  <img src="docs/diagrams/engine-pipeline.svg" alt="blood-web Flat-Arena Rendering and Script Pipeline" />
</p>

### Arena & Handle Contracts

| Package | Primary Arena | Handle Type | Notes |
|---|---|---|---|
| `pkg/html` | `Arena { nodes: Vec<Node> }` | `NodeId(u32)` | Parent/child/sibling edges, shadow root pointers, quirks mode, doctype metadata |
| `pkg/css` | `Tree { styles: Vec<ComputedStyle> }` | `NodeId(u32)` | Parallel to `html.Arena.nodes`; Bloom-filtered `RuleIndex`, `@layer`/`@scope`/`@container`/`@function` |
| `pkg/layout` | `DisplayDoc { blocks: Vec<BlockNode> }` | `BlockId(u32)` | BFC, IFC, Flexbox, 2D Grid, Tables, Floats, Positioned (`sticky`/`fixed`/abspos), `ElementBoxMetrics` |
| `pkg/paint` | `DisplayList { ops: Vec<PaintOp> }` | flat index | Gradients, analytical SDF box-shadows, styled borders, clips, opacity, transforms, SVG RGBA8, Canvas2D |
| `pkg/js` | `Heap` + `AstArena` + bytecode | `ObjId`/`StrId`/`FnId(u32)` | `@derive(Copy)` `Value`, hidden `ShapeId` + ICs, zero-`unsafe` mark-sweep GC |

---

## 3. Package Dependency & Capability Graph

<p align="center">
  <img src="docs/diagrams/ecosystem-tiers.svg" alt="3-Tier Zero-Unsafe Blood Browser Stack" />
</p>

```text
Layer 0 (caps: [])  web-cap · webidl · browser-ipc
Layer 1 (caps: [])  html (← web-cap) · web-storage (← web-cap, bsqlite; caps: [.Clock, .Fs, .Stdio])
Layer 2 (caps: [])  css (← html, web-cap)
Layer 3 (caps: [])  layout (← html, css, web-cap)
Layer 4 (caps: [])  paint (← html, css, layout) · js (← html, css, layout, web-cap)
Layer 5 (I/O)       browser (← all packages; caps: [.Clock, .Fs, .Stdio])
```

- **Why `browser-ipc` is `caps: []`:** Both the privileged coordinator (`vixen`) and the sandboxed renderer (`vixen-tab`, `caps: [.Stdio]`) link `browser-ipc` without pulling in networking, filesystem, or FFI capabilities.
- **Why `pkg/js` is `caps: []`:** Script `fetch()` calls go through the `js.Fetch` effect service; host layers wire it to live HTTP (`vixen`) or IPC (`vixen-tab -> vixen -> vixen-net`) or offline stubs in tests.

---

## 4. Verification, Fast WPT Harness & Swarm Workflow

- **Thorn (`project.js` + `thorn/blood.js` + `thorn.lock`):** Pins Blood `0.0.22` with SHA-256 verification and untouched compiler ELF so K2 std-store manifests remain valid across Linux and macOS.
- **Zero-suppression lint gate (`thorn run -- ./scripts/dev.sh lint`):** Must remain at **0 findings** across all workspace packages (`pkg/` and `tools/`) without `blood-lint.json` suppressions. Use `./scripts/dev.sh lint-changed [base_ref]` for targeted inner-loop linting of only modified packages.
- **Two-lane test suite (`thorn run -- ./scripts/dev.sh test`):**
  - `test-fast` (`BLOOD_TEST_VM=1`): deterministic unit tests across all 8 pure packages.
  - `test-io`: native tests across `web-storage` and `browser`.
- **Workspace headless WPT runner (`tools/wpt-runner/`):** Pure-Blood binary (`caps: [.Env, .Fs, .Stdio]`) linking `pkg/*` directly inside `workspace.blood` (no temp-dir copies or rsync). `./scripts/dev.sh wpt-build --fast` compiles with `--opt 1 --lto off` into `.tmp/wpt-runner-fast` for fast, low-RAM inner loops; `--release` produces `.tmp/wpt-runner-release` for final benchmarking.
- **Unified WPT CLI (`scripts/dev.sh wpt` / `scripts/wpt_cli.py`):** Wraps upstream WPT runners read-only with auto-stale rebuilds, `--smoke` (curated 42-file cross-track canary in `scripts/wpt_canary.json`, 100% baseline pass on `v0.12.0`), `--failing-from <prev.json>` (re-runs only previously non-passing files with fixed/still-failing/regressed delta), and `--diff <baseline.json> [--fail-on-regression]`.
- **Swarm worktree lifecycle:** `./scripts/dev.sh worktree <name> [base_ref]` creates an isolated worktree under `../.blood-web-wt/<name>` with `.tmp/` ready; `./scripts/dev.sh worktree-clean <name>` removes the worktree and deletes the merged branch.
