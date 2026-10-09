# FocusDesk — agent instructions

FocusDesk = branded RustDesk v1.5.0 (`upstream/` @ `master 97811acbd`, submodule `libs/hbb_common @ 7a5ad52`). Installer-only, public servers (no self-host, no keys), 40-PC fleet. Brand is ACTIVE (uncommitted layer — see below).

## Layout

- `upstream/` — entire app. Obey `upstream/AGENTS.md` for any edit inside it (no `unwrap` in prod, one `use` per crate, minimal additive diffs, client-only code in `libs/base` not `hbb_common`, `src/lang/` hygiene: `template.rs` master, `it.rs` hands-off).
- `README.md` — status + toolchain pins + gotchas history. `PLAN.md` — phase order (don't mix branding edits with upstream pulls). `FLEET.md` — 40 rows `pending → installed → verified`.
- `dist/rustdesk-1.5.0-install.exe` — fleet artifact. Timestamp is source of truth (rebuilt 2026-09-20 post-brand, ~23.9 MB); rebuild on request before rollout, don't trust prose about freshness.
- `D:\` is not a repo — never run git/installs at drive root.

## Build — graphical memo (order matters)

```
[Phase 1 once] Rust 1.75 → vcpkg libvpx/libyuv/opus/aom (x64-windows-static, slow aom normal)
  → LLVM 15.0.x → Flutter EXACT 3.24.5 (D:\flutter-3.24.5, NOT D:\flutter)
  → codegen 1.80.1 via cargo +stable → VS2022 C++ → VCPKG_ROOT + LIBCLANG_PATH
         │
         ▼
[Phase 2 every build] Git Bash AS ADMIN, cwd D:\FocusDesk\upstream
  1. (flutter && flutter pub get)          # dirties flutter/pubspec.lock — expected, not source
  2. bridge codegen FIRST (build.py does NOT do it):
     flutter_rust_bridge_codegen --rust-input ./src/flutter_ffi.rs \
       --dart-output ./flutter/lib/generated_bridge.dart \
       --c-output ./flutter/macos/Runner/bridge_generated.h
     cp macos/.../bridge_generated.h ios/.../bridge_generated.h
     # needs --llvm-path D:\LLVM (ffigen/libclang) + python3.exe shim (copy of python.exe)
  3. python build.py --flutter              # installer; NEVER --portable
  4. copy rustdesk-1.5.0-install.exe → D:\FocusDesk\dist\
         │
         ▼
[GATE] 2-PC connect test (install → ID → permanent pwd → both ways) BEFORE fleet/after rebuild
         │
         ▼
[Phase 3] USB/share → install ×40 → pwd → FLEET.md → `arp -a` verify
[Phase 5] upgrades: git fetch → re-apply branding layer onto new tag → rebuild → 2-PC test
```

## Pins (drift = #1 failure; verify in build shell)

Rust **1.75** (`rustc --version`) · Flutter **3.24.5** exact · LLVM **15.0.x** (`D:\LLVM`, `LIBCLANG_PATH=<llvm>\bin`) · codegen **1.80.1** (must match `flutter_rust_bridge = "=1.80"` in `Cargo.toml` + `1.80.1` in `Cargo.lock`/`flutter/pubspec.yaml`; `PLAN.md`'s `1.82.6` is wrong) · vcpkg baseline `9e593bb` + `VCPKG_ROOT` · `~20 GB free, SSD, net` (first build downloads engine).

## Dev loop (no EXE)

`cd upstream/flutter && flutter analyze` must be **0 errors** before any build request. Baseline: 0 errors, ~241 infos + 3 warnings pre-existing — do not "fix". No `cargo test` gate on Windows (only macOS `cursor_size_test` in CI).

## Branding — display-safe ONLY

Allowed (current layer, all uncommitted): `APP_NAME` 1 line (`libs/hbb_common/src/config.rs:72`), bundle `name` (`Cargo.toml [package.metadata.bundle]`), `Runner.rc` FileDescription/ProductName, window title (`tabbar_widget.dart:644`), About strings (`desktop_setting_page`, `mobile/settings_page`), theme `0xFF2563EB` family (`common.dart`, `desktop_home_page`, `connection_page`, `peer_tab_page`, `tabbar_widget`), icons/logos (`res/*.png/.ico/.svg`, `flutter/assets/icon.svg`, `runner/resources/app_icon.ico`), `build.py:955 os.rename→os.replace` (keep).
Forbidden (all verified untouched — keep so): exe/binary (`rustdesk.exe`, `InternalName`, `OriginalFilename`, lib `librustdesk`), bundle `identifier com.carriez.rustdesk`, protocol (`RENDEZVOUS_SERVERS`, `RS_PUB_KEY`, ports 21116-19), `is_custom_client()` logic (`src/common.rs:2460`), `Powered by RustDesk`, `rustdesk.com` URLs. Note: `APP_NAME="FocusDesk"` flips `is_custom_client()` true → behavior branches exist — that is why edits stay cosmetic.
Dirty-tree warning: branding lives in `git status` dirtiness (`M Cargo.toml/build.py/flutter…/res…`, `m libs/hbb_common`, `?? portable/app_metadata.toml`, `?? res/app_icon.ico` stray). Never `git checkout -- .`, never rebase past `behind 3`; commit as one layer before any upstream pull. Never commit build droppings: `flutter/pubspec.lock` churn, `android/build/`, `app_metadata.toml`, `*exe`.

## Standing rules

- Installer output, never portable. Self-configured public servers — no server setup/keys/scripts assuming one.
- `FLEET.md` updated during rollout; 2-PC test gates fleet + every rebuild.
- AGPL-3.0 in `upstream/`; internal fleet use fine, publishing/selling EXE later requires offering source.
