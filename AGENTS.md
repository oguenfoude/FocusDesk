# FocusDesk Guide (a fork of RustDesk)

Rust remote-desktop client. Native targets run the session in Rust and render with Flutter
via `flutter_rust_bridge`; the Web target runs a separate hand-written JS client that is
gitignored and absent from a fresh checkout. The Sciter UI in `src/ui/` is deprecated.

## First Setup

- `git submodule update --init --recursive` before anything else. `libs/hbb_common` is a
  submodule and the workspace does not resolve without it. It is shared with rustdesk-server:
  put client-only code in `libs/base` (a normal workspace member), not there.
- vcpkg with `libvpx libyuv opus aom` and `VCPKG_ROOT` exported; Linux system packages are
  listed in `README.md`. `build.rs` calls `hbb_common::gen_version()`.
- Pins: Rust 1.75 (`rust-version`; macOS 1.81), Flutter 3.24.5 (3.44.9 only for Windows/macOS
  arm64), `flutter_rust_bridge` 1.80.1, codegen Flutter 3.22.3. In `flutter/` run
  `flutter pub get --enforce-lockfile` (`pubspec.lock` is committed).
- These are generated, gitignored, and required: `flutter/lib/generated_bridge.dart`,
  `src/bridge_generated.rs`, `src/bridge_generated.io.rs`, `src/version.rs`. Any
  `--features flutter` build or `flutter test` fails until the bridge files exist.

## Commands

```sh
# Rust only: builds the deprecated Sciter binary, needs libsciter-gtk.so.
cargo build

# Flutter desktop build: cargo --lib --release, flutter build, then package (.deb on Linux).
python3 build.py --flutter
python3 build.py --flutter --hwcodec --print-features  # exact cargo feature list, no build
python3 build.py --flutter --skip-cargo                # package only

# Rust tests (CI gates; default features).
cargo test --workspace --no-fail-fast
cargo test --lib --features drm,drm-wake
cargo test -p scrap --features drm
cargo test -p clipboard --features unix-file-copy-paste
cargo test <name> --lib --features flutter   # single test; bridge must exist

# Dart tests: CI runs only flutter/test/, on the VM.
cd flutter && flutter test --timeout 60s
```

- `drm`, `drm-wake` and `unix-file-copy-paste` are off by default, so a plain `cargo test`
  compiles none of their tests; that is why CI has the extra lines above.
- Never hand-copy the feature list. `build.py` derives it (Linux Flutter builds get
  `flutter,drm,drm-wake` on deb/pacman and `--no-drm` removes them); use `--print-features`.
- `build.py` can exit 0 after an inner failure. Check that the `.deb`/bundle exists.
- `libdrmtap` is fetched at packaging time from a pinned sha by `build.py`, not carried as a
  submodule. `drm-wake` is a separate gate on top of `drm`.
- CI has no clippy and no `cargo fmt --check` (commented out in `ci.yml`). Do not claim them.

## Layout

- `src/main.rs` → `src/core_main.rs` is the entry; `client.rs` and `server/` own the protocol
  ends; `platform/` is per-OS code; `rendezvous_mediator.rs`, `ipc.rs` wiring;
  `flutter_ffi.rs` is the large hand-written FFI surface.
- `libs/`: `hbb_common` (submodule, shared with the server: rendezvous proto, sockets, `Config`
  core), `base` (client-only: option keys, message proto, file transfer), `scrap` (capture),
  `enigo` (input), `clipboard`, `virtual_display`, `remote_printer`, `portable`.
- `libs/base/src/config/keys.rs` is the single import path for option keys; it re-exports the
  ones `hbb_common` still reads.
- `flutter/lib/{desktop,mobile,common,models}/`; `flutter/lib/web/bridge.dart` is the only Web
  file in the checkout.
- Build truth: `.github/workflows/flutter-build.yml` (full app), `ci.yml` (cargo tests),
  `bridge.yml` (codegen).

## Rust Rules

- Avoid `unwrap()` / `expect()` in production code; tests and poisoned-lock acquisition are the
  exceptions. Prefer `Result` + `?` or explicit handling, and do not swallow errors.
- No unnecessary `.clone()`; prefer borrowing. No new dependency unless needed.
- One `use` per crate: everything taken from the same crate goes in one braced block. The only
  split allowed is a `#[cfg]` that gates part of the block, or a `pub use` re-export. When a
  split import moves between crates, fold each side into that crate's existing block.

```rust
// no
use base::fs;
use base::message_proto::*;
// yes
use base::{fs, message_proto::*};
```

### Logging

- `debug` and above reach the user's log file. A call that can fire per packet, frame, input
  event or loop iteration must not use `debug` or higher unthrottled.
- Use `log::trace!` for expected chatter, and `hbb_common::throttled_log!(interval, level, ...)`
  for a fault worth logging. Use `hbb_common::log_throttle::LogThrottle` directly only when the
  decision drives more than one log call.

### Tokio

- A runtime already exists: no nested runtimes, no `Runtime::block_on()`, no hidden runtime
  creation in helpers/libraries.
- Do not hold locks across `.await`; do not use `std::thread::sleep()` in async code. Use
  `spawn_blocking` or dedicated threads for blocking work.

## Flutter Rust Bridge

- Do not run `flutter_rust_bridge_codegen` casually: codegen is pinned (1.80.1, additional
  `cargo-expand` 1.0.95, Flutter 3.22.3) and its output must match the committed lockfile and
  CI artifacts. For a new FFI function in `src/flutter_ffi.rs`, hand-write the Dart wrapper.
- Native bridge files are gitignored and regenerated by CI; local edits to them do not commit.
- Web: edit `flutter/lib/web/bridge.dart` directly, following its `SyncReturn<T>` / `Future<T>`
  and `dart:js` patterns. Dart sets `js.context['onFooBar']` once at startup (`mainInit`) and JS
  calls `window.onFooBar(...)`; see `onLoadAbFinished`.
- `flutter/lib/web/bridge.dart` is the only place Dart touches JS. Keep `isWeb` branching out of
  shared Dart files. On Web an FFI wrapper is often a no-op or a JS call, not a Rust call; the
  Rust implementation does not compile to wasm.

## Android JNI

- Custom clients move Kotlin classes out of `com.carriez.flutter_hbb`; only the `ffi` package
  keeps its name. A `Java_com_carriez_flutter_1hbb_*` export then does not link
  (`UnsatisfiedLinkError`).
- Declare every `external fun` in `ffi.FFI`
  (`flutter/android/app/src/main/kotlin/ffi.kt`) and export it from Rust as `Java_ffi_FFI_*`.
- Reach app classes from Rust only through objects Kotlin passed in (`call_method` on a
  `GlobalRef`), never `find_class("com/carriez/...")`. Mark each called Kotlin method `@Keep`,
  or R8 renames it and release builds fail with `NoSuchMethodError`.

## Editing Discipline

- Change only what the task needs: smallest valid diff, no refactors, renames, formatting-only
  edits or drive-by fixes. Prefer additive, `#[cfg]`-gated blocks and new functions over
  reshaping existing code.
- Keep new logic in the feature's own module (platform code in `src/platform/`); call sites in
  shared files like `src/tray.rs`, `src/core_main.rs`, `src/server/connection.rs` should be
  thin one-line hooks. Feature state belongs beside that feature's existing state.
- Do not change a shared trait/struct/function signature when the bug is specific to one path.
  If an unrelated caller needs a placeholder just to satisfy the new signature, redesign.
- With the feature disabled or unsupported, the old path must still run; do not route existing
  behavior through a new abstraction to share code. Accept small duplication.
- Before finishing, minimize the diff: revert anything unnecessary, and report the regression
  surface — existing files/paths whose behavior changed and why each change is unavoidable.

### Corner Cases

- Fix a corner case when it is a few local lines with no new state (move a check, reject bad
  input earlier).
- If it needs new state, a new lifecycle rule or a restructure, and the code already fails
  cleanly, document it under "Known limits" instead. Anything beyond that needs the maintainer's
  approval first.
- Check every lookup that reads data before adding state that reorders, expires or reuses it.
  Prefer a clean error over machinery that makes a rare case succeed.
- A reviewer label (P1, Critical) is not triage: judge by consequence — crashes, data loss,
  security, or a user report. A rare cosmetic issue is a known limit.
- Fix a finding about this PR's own earlier commit by removing/simplifying it, not by layering.
  If review follow-ups grew the non-test diff by more than half the original fix or added a new
  kind of state, stop and ask before pushing.

## Tests

- A fix gets one to three regression tests for the reported behavior: fail on master, pass with
  the fix. Assert what the user sees or the API returns, not private state or step order.
- Do not add test infrastructure (runners, golden/screenshot harnesses, mocks, test-only hooks)
  unless asked. If the test diff exceeds twice the fix, cut it back; if tests keep growing,
  simplify the implementation.
- Dart tests live only in `flutter/test/*_test.dart`; CI runs `flutter test` there and nothing
  outside it, on the VM (a `@TestOn('browser')` suite runs nowhere).
- Rust unit tests go in a `#[cfg(test)]` module beside the code. A pure helper called only by a
  gated path gets `#[cfg(any(feature = "...", test))]`; a test behind a feature no CI build
  enables needs a `cargo test` line in a workflow.
- Web core tests are `flutter/web/js/src/*.test.ts`, run by that repository's own CI.

## Pull Requests

- The template (`.github/pull_request_template.md`) is enforced for outside contributors:
  features need prior maintainer approval, bug fixes need reproduction on master, end-to-end
  testing on real devices is mandatory, UI changes need before/after proof, and the diff needs
  cross-review by a different AI model. Empty sections get the `needs-evidence` label.
- Review only what the diff introduces; confirm ownership with `gh pr diff`. List pre-existing
  problems separately or omit them.

## Localization (`src/lang/*.rs`)

Each file is a `HashMap<key, translation>`.

- `template.rs` is the master key list. Never edit it during translation work.
- `en.rs` holds only keys whose display text differs from the key.
- Every other file carries the full key set; untranslated entries are `("key", "")`.
- `it.rs` is maintained by its translator: never fill or change entries. Append new keys with `""`.

Source text for a key: the non-empty `en.rs` value if present, otherwise the key itself. Then
translate into the file's language.

- Only fill empty values; never change keys or existing translations. Preserve `{}` placeholders
  and escapes exactly. Do not translate brands/technical tokens (`RustDesk`, `TLS`, `UAC`,
  `Wayland`, `X11`, `TCP`, `2FA`, `RDP`, `D3D`, …). Copy `doc_*` URLs verbatim from `en.rs`.
- New keys use sentence case (`Use ID whitelisting`, not `Use ID Whitelisting`); acronyms stay
  uppercase. A sentence-case key usually needs no `en.rs` entry — add one only when display text
  must differ (e.g. `*_tip`).
- Append new keys to `template.rs` and to every `src/lang/*.rs` (translated, `""` if unsure,
  always `""` for `it.rs`).

## Agent Tooling

The catalog is per-session: the tools and `available_skills` actually present are the source of
truth. Never call a namespace, skill, or tool this session does not expose.

**Direct tools** (`read`, `grep`, `glob`, `shell`, `edit`, `write`, `subagent`, `skill`,
`webfetch`, `websearch`, `question`, `experimental_image_generate`) are normal calls. `execute`
runs JavaScript for Code Mode only: `fetch` is available; imports, filesystem access and timers
are not.

**MCP/catalog tools run only inside `execute`**, as `tools.<ns>.<tool>(...)` or
`tools["ns"].tool(...)`. Do not guess paths: call `search({ query, namespace, limit })` in the
same `execute` and use the exact `path` it returns.

| Namespace | Use / entry points |
|---|---|
| `context7` | library/framework/API docs (`query-docs`) |
| `filesystem` | MCP file ops (`append_file`, …) |
| `gh_grep` | real-world GitHub examples (`searchGitHub`) |
| `mcp-token-optimizer` | token/cost checks for large prompts |
| `memory` | knowledge-graph notes across sessions |
| `opencode` | sessions/worktrees/MCP resources (`session_move`, `worktree_*`) |
| `rea` | binary/managed/Android/JS RE; many tools, keep its paths/IDs, close sessions |
| `reverseport` | RE/port binaries, archives, formats, protocols (`re_scan`, `engine_call`, …) |
| `sequential-thinking` | structured multi-step reasoning |
| `smart-context` | long-session search/compression (`smart_turn`, `smart_resume`, `smart_read`) |
| `ttsc-graph` | TypeScript graph queries only; not Rust/Dart |
| `ghidralens` | unavailable — never call |

`ttsc-graph` does not help this checkout's Rust/Dart core, and the Web client
(`flutter/web/js/`) is gitignored; prefer `grep`/`read` for Rust and Dart.

**Skills**: call `skill` only with an id from this session's `available_skills`. Repo-relevant:
`verify-fix` (bugs, build failures), `full-stack-build` (features), `infra-deploy`
(servers/Docker), `session-handoff`, `report`, `opencode`. If RE skills are exposed
(`binary-analysis`, `protocol-re`, `re-bench`, `reverse-engineering`, `malware-analysis`,
`windows-forensics`), use them for capture/protocol/binary work; otherwise read code.

**Subagents**: `explore` (quick/medium/very thorough) for codebase search, `general` for
multi-step research; repo roles `architect`, `backend`, `designer`, `frontend`, `qa`,
`reviewer`, `ops`. Pass `sessionID` to continue a child.

### Rules

- Prefer direct tools over `shell`; batch independent calls in parallel.
- Read targeted line ranges; never scan `.git`, `target/`, `build/`, `third_party/`,
  `flutter/build`.
- State the exact command and result for any build/test claim.

## Branding

FocusDesk is the display brand; `RustDesk` stays the internal identity. `APP_NAME`/`ORG`
remain `RustDesk`/`com.carriez` because `is_custom_client()` and hbb_common derive config
dirs, IPC, URI scheme, update staging, and service names from them. Render user-facing text
through `get_display_name()` (Rust) or the `appName` getter (Dart). Bundle/application IDs
are `com.focusdesk.app` (Android `applicationId`, iOS/macOS `PRODUCT_BUNDLE_IDENTIFIER`);
Android `namespace`/Kotlin packages/JNI names and macOS `PRODUCT_NAME` stay unchanged.
Do not change packaging/package names, Flatpak id, URI scheme, or update metadata without
a data-migration plan.
