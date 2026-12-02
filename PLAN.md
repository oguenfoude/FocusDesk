# FocusDesk build and verification plan

## Scope

FocusDesk is the display brand of a RustDesk fork. The internal identity stays
`RustDesk` / `com.carriez`: `APP_NAME`, `ORG`, config and state dirs, IPC names,
`rustdesk://` scheme, protocol, rendezvous/API/update URLs, update metadata,
Windows internal name/exe/service/registry, Android namespace and JNI symbols,
macOS `PRODUCT_NAME`, Linux install paths, package names and Flatpak id are
unchanged. This keeps upgrades, installed data and upstream merges working.

User-facing text renders through `get_display_name()` (Rust) or the `appName`
getter (Dart). Bundle/application ids are `com.focusdesk.app` on Android (applicationId),
iOS and macOS (`PRODUCT_BUNDLE_IDENTIFIER`).

## Repository

- `origin`: `https://github.com/oguenfoude/FocusDesk.git` (private). Its `master`
  holds the earlier planning docs and is NOT overwritten.
- `upstream`: `https://github.com/rustdesk/rustdesk.git`.
- Work branch: `focusdesk-rebrand`.

## Local toolchain (pinned by CI)

- Rust 1.75, Flutter 3.24.5 (app) and 3.22.3 (bridge codegen),
  `flutter_rust_bridge_codegen` 1.80.1, `cargo-expand` 1.0.95, vcpkg `x64-linux`.
- `VCPKG_ROOT=/home/focus/vcpkg`; submodule `libs/hbb_common` checked out.

## Commands

```sh
# generated bridge files (gitignored; required before any --features flutter build)
bash /tmp/opencode/verify.sh bridge

# release app + Rust lib
bash /tmp/opencode/build.sh

# gates from ci.yml / flutter-build.yml
bash /tmp/opencode/verify.sh rust
bash /tmp/opencode/verify.sh dart

# two-peer E2E: isolated by netns, Xvfb and config dirs
bash /tmp/opencode/e2e/e2e.sh setup
bash /tmp/opencode/e2e/e2e.sh start a
bash /tmp/opencode/e2e/e2e.sh start b
bash /tmp/opencode/e2e/e2e.sh id a
bash /tmp/opencode/e2e/e2e.sh id b
bash /tmp/opencode/e2e/e2e.sh configure a
bash /tmp/opencode/e2e/e2e.sh configure b
bash /tmp/opencode/e2e/e2e.sh connect b 10.99.0.1          # B controls A
bash /tmp/opencode/e2e/e2e.sh connect a 10.99.0.2          # A controls B
bash /tmp/opencode/e2e/e2e.sh connect b <A-ID>             # rendezvous ID mode
bash /tmp/opencode/e2e/e2e.sh connect a 10.99.0.2 ft       # file transfer
bash /tmp/opencode/e2e/e2e.sh sockets
bash /tmp/opencode/e2e/e2e.sh shot a after-b-to-a
bash /tmp/opencode/e2e/e2e.sh shot b after-a-to-b
bash /tmp/opencode/e2e/e2e.sh teardown
```

Evidence is written to `/tmp/opencode/e2e/` (`e2e.log`, `peer-a.log`,
`peer-b.log`, screenshots).

## Verification status (2026-12-02)

- `bash /tmp/opencode/verify.sh bridge` → `bridge ok`; generated files are gitignored.
- `cargo +1.75 build --locked --features flutter,drm,drm-wake --lib --release` → `Finished release ... in 44m 24s`.
- `flutter pub get --enforce-lockfile` (3.24.5) → dependencies resolved; `flutter analyze` → 313 info-level findings, zero errors/warnings (none in changed files).
- `flutter test --timeout 60s` → `All tests passed!` (194 tests, 1 skipped).
- `flutter build linux --release` → `✓ Built build/linux/x64/release/bundle/rustdesk`.
- Two-peer E2E on a 10.99.0.0/24 network namespace pair: direct IP B→A and A→B, file transfer A→B, and rendezvous ID B→A all connected and authenticated; screenshots and socket traces in `/tmp/opencode/e2e/RESULTS.md`. Test netns, processes, Xvfb and iptables rules were removed afterwards.
- Rust CI gates (all exit 0):
  - `cargo +1.75 test --workspace --no-fail-fast` — one first-run flake in `-p hbb_common --lib`; isolated rerun passed 110 tests; full workspace rerun passed (141 + 232 + others).
  - `cargo +1.75 test --lib --features drm,drm-wake` — 269 passed, 1 ignored.
  - `cargo +1.75 test -p scrap --features drm` — 20 passed.
  - `cargo +1.75 test -p clipboard --features unix-file-copy-paste` — 21 passed.

## Known limits

- Windows/macOS/Android build and installer cannot be produced on this Linux
  host. Those platform changes are validated statically (XML/plist/pbxproj
  checks) only. The Windows PC on Tailscale (`win-l1kkatf985g`) is reachable but
  SSH accepts public keys only and no key is installed; WinRM 5985 requires
  credentials not available here.
- Artwork/logo replacement, store metadata, version bump, signing and release
  publishing are out of scope.
- Changing `APP_NAME`, `ORG`, package names, Flatpak id, URI scheme or update
  metadata later requires a data-migration plan.
