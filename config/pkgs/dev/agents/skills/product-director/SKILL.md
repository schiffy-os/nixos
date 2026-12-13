---
name: product-director
description: Use before design-director and qa-director when auditing, upgrading, or shipping any native BTRC application (btrdaw, btrphoto, btrguitar, btremu, btrvm, btrdrive, btrvpn) to industry-baseline quality. Runs an adversarial domain-physics, live-vs-offline parity, First-15-Minutes pro-user workflow, and 7-platform btrc core primitives audit before fixing gaps with domain-truth proofs.
metadata:
  short-description: Industry-baseline product, domain-physics, parity, and 7-platform btrc primitive audit loop
---

# Product Director

Unit tests that check API plumbing do not prove a product works like a real professional tool. A DAW can pass 100 unit tests while shipping a `-inf dB` de-esser notch, 7.4 GB of dense track buffers, and silent live CLAP plugins. A photo editor can pass render tests while shearing every straightened 3:2 photo into a parallelogram and stripping EXIF on export.

Use `product-director` upstream of `design-director` and `qa-director` so every application meets real category baselines on math, parity, latency, memory, ergonomics, and cross-platform architecture before visual polish or sign-off.

## Core Rules

1. **Never self-grade against your own implementation.** Calibrate against the 2 to 4 best-in-class products in the category (for example Logic Pro / Ableton / Pro Tools / FabFilter / Melodyne for a DAW; Lightroom / Capture One / Affinity for a photo editor; Rocksmith / Guitar Pro / Neural DSP for guitar practice; Dolphin / PCSX2 / RetroArch / OpenEmu for emulation; UTM / Parallels / VMware / virt-manager for virtualization).
2. **Zero single-OS shortcuts.** Never patch around a missing toolkit, audio, GPU, input, or OS primitive with a hardcoded macOS, Linux, or Windows hack inside an app. Elevate missing core primitives into `btrc` with parity across all 7 targets (macOS, iOS, iPadOS, Android, Windows, Linux, and web).
3. **Zero Python or shell scripts in application repos.** Builds, tasks and tests are declared in `btrc.toml` and run with `btrc-build`, packaging lives in `flake.nix`, and linters, fixture generators, checks and helpers are pure BTRC.
4. **Honest grading (A to F).** Any broken domain math, live-vs-offline/export divergence, data-loss trap, severe memory scaling bug, or missing First-15-Minutes pro workflow caps that subsystem at `D` or `F` regardless of passing unit tests.

## Five-Stage Closed Loop

### 1. Define the Reference Bar & First-15-Minutes Session
Before inspecting code, write down:
- The 2 to 4 category reference products and their hard quantitative bars (audio THD+N / click delta / null dB / PDC / RTT latency / RAM at 64 to 128 tracks; color Delta-E / linear wide-gamut / preview-vs-export parity / catalog startup at 100k items; A/V sync jitter / frame-queue depth / save flush durability).
- The exact "First 15 Minutes" pro-user session from cold launch through real creation, editing, saving, exporting, and reopening.

### 2. Dual Read-Only Adversarial Audit
Run two strictly read-only audit tracks with exact `file:line` citations:

- **Track A: Domain Physics, Parity, Latency & Memory**
  - Verify real algorithms and math (DSP filters, oversampling, DC blocking, color matrices, UV geometry, pitch/chord math, scanout sync, snapshot CoW, signal timeouts).
  - Verify live-vs-offline, preview-vs-export, and GPU-vs-CPU parity.
  - Check worst-case memory and scaling (64 to 128 tracks, 100k photos, 4K buffers, pool eviction, orphan processes).
  - Flag every stubbed, faked, or silently bypassed backend path.

- **Track B: Pro-User Workflows, Single-OS Lock-In & 7-Platform `btrc` Primitives**
  - Walk the entire First-15-Minutes session for muscle-memory gaps, data-loss traps (unsaved changes, destructive actions without confirmation, disposable cache paths), and dead/unwired UI controls.
  - List every hardcoded OS string, modifier glyph (`Cmd`/`Option`/`Ctrl`), raw SF Symbol, OS path, native shim, and Python script.
  - Separate `[App Fix]` items from `[btrc 7-Platform Primitive]` items, designing each missing primitive cleanly for macOS, iOS, iPadOS, Android, Windows, Linux, and web.

### 3. Scorecard & Ranked Punch List
File the result as GitHub issues on the app (and on btrc for primitives), never as files in the repo:
1. **Industry-Baseline Scorecard Matrix** (Subsystem, Current State, Industry Baseline, Grade A to F, Exact Gap).
2. **Ranked P0 and P1 Punch List** with `file:line` references and `[App Fix]` vs `[btrc 7-Platform Primitive]` tags.
3. **Hardcoded Single-OS Assumptions & Python Script Inventory**.
4. **Unified 7-Platform `btrc` Primitives Spec**.

### 4. Fix at the Right Layer With Domain-Truth Proofs
1. Land shared 7-platform primitives in `btrc` first (with cross-compile and 7-platform compile parity tests).
2. Fix P0/P1 engine, domain math, parity, scaling, and UX gaps in the app, deleting single-OS shims and replacing any remaining Python or shell scripts with pure BTRC, `btrc.toml` and Nix.
3. Prove every fix with **domain-truth tests** rather than mocked API checks:
   - Audio apps: live-vs-offline null tests (`< -100 dB`), THD+N, click/derivative bounds, DC `< -100 dBFS`, 4x ISP ceiling, sidechain PDC, sparse-RAM and sanitizer runs.
   - Imaging apps: zero UV shear on non-square rotation, wide-gamut negative-channel survival, preview-vs-full-res export parity, full EXIF/IPTC/GPS round-trip, O(N log N) large-catalog scaling.
   - Emulators / VMs: graceful save-flush timeouts, zero-copy scanout ring pacing, input/hotkey/clipboard round-trips, CoW snapshot safety, zero orphan child processes.

### 5. Hand Off to `design-director` and `qa-director`
Once domain math, live-vs-offline parity, memory scaling, and First-15-Minutes workflows are green, run:
- `design-director`: live filmstrip captures, Blind User friction log, and Ruthless Design Director review (`>= A-`, zero P0/P1).
- `qa-director`: `QASuite` (100% state/edge coverage), `UIMonkey` resize sweep, 7-platform `UITelemetry` (zero hitches longer than one refresh period, zero GPU errors), and `bin/btrc-drive` pixel-diff + backend-state CUJ verification.
