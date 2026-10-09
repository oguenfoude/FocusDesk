# FocusDesk Plan

## Phase 0 — Source (DONE)

Clean clone at `upstream/`: v1.5.0, `master @ 97811acbd`, tree clean, submodule healthy.

## Phase 1 — Toolchain (DONE 2026-09-20)

On the build PC, in order. All commands in **Git Bash as Administrator** unless noted:

1. Rust: `rustup-init.exe` (admin) → verify `rustc --version` → **1.75**.
2. vcpkg: `git clone https://github.com/microsoft/vcpkg` → `bootstrap-vcpkg.bat` → install `libvpx libyuv opus aom` (`x64-windows-static`) → set `VCPKG_ROOT` system env. (`aom` compiles slowly — normal.)
3. LLVM **15.0.x** → set `LIBCLANG_PATH=<install>\bin`.
4. Flutter **exactly 3.24.5** (FVM recommended; repo checkout at `D:\flutter` exists but is not in PATH and timed out on version check — diagnose or fresh install) → `flutter doctor`.
5. `cargo install flutter_rust_bridge_codegen --version 1.82.6`.
6. Verify VS 2022 C++ workload (`cl.exe` available in a VS Dev shell).
7. Need ~20 GB free, SSD, good internet (first build downloads Flutter engine).

## Phase 2 — Vanilla build + test (DONE 2026-09-20 — installer built + smoke-tested; 2-PC connect test still open)

```sh
cd D:\FocusDesk\upstream
flutter pub get            # inside ./flutter
python build.py --flutter  # installer output; NO --portable flag
```

Test the resulting EXE on 2 PCs (install → ID appears → set permanent password → connect both ways) before touching the fleet.

## Phase 3 — Fleet rollout (TODO)

USB stick / shared folder → install on each of the 40 PCs → set permanent password → record ID in `FLEET.md`. ~2 min per PC. Verify any PC with `arp -a` + test connect.

## Phase 4 — Rebrand to FocusDesk (DONE 2026-09-20 — skin, emerald palette, assets, and installer rebuilt)

Edits (all inside `upstream/`, committed as a branding layer on top of the tag):

| Change | File |
|---|---|
| EXE + display name, vendor, identifier | `Cargo.toml` (`[package]`, `[package.metadata.bundle]`) |
| Icons | `res/` |
| Logo, colors, UI text | `flutter/` assets + Dart |
| Runtime display name | `libs/hbb_common/src/config.rs` (`APP_NAME`) |
| Keep `Powered by RustDesk` | license attribution, do not remove |

Then rebuild (Phase 2 commands) → test on 2 PCs → roll out.

## Phase 5 — Upgrades (repeatable)

New upstream release → `git fetch` → move branding layer onto new tag → rebuild → 2-PC test → roll out. Never mix branding edits with upstream pulls in one step.
