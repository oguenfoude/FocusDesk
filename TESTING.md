# Testing FocusDesk

## 1. CI gates (Linux, this checkout)

Prerequisites: `git submodule update --init --recursive`, pinned Rust 1.75,
Flutter 3.24.5 (app) and 3.22.3 (bridge), `VCPKG_ROOT` with `x64-linux` packages
from `vcpkg.json`, `flutter_rust_bridge_codegen` 1.80.1, `cargo-expand` 1.0.95.

```sh
bash /tmp/opencode/verify.sh bridge   # generated bridge files (gitignored, required)
bash /tmp/opencode/rust-gates.sh      # all four cargo test gates; logs in /tmp/opencode/gate-*.log
cd flutter && flutter pub get --enforce-lockfile && flutter test --timeout 60s
cd .. && PATH=/home/focus/development/flutter-3.24.5/bin:$PATH flutter build linux --release
```

`flutter analyze` reports pre-existing info-level findings only (no errors/warnings
in changed files); CI does not gate on it.

## 2. Two-peer E2E on one machine (isolated peers)

Two real FocusDesk peers run on `10.99.0.1` and `10.99.0.2` in a network namespace,
with separate X servers, config dirs and IPC sockets. Password is `FocusDesk123!`.

```sh
E=/tmp/opencode/e2e/e2e.sh
bash $E setup                       # netns, veth, Xvfb :99/:98, private IPC mount
bash $E start a
bash $E start b
sleep 12                            # let both generate their config/ID
bash $E configure                   # writes password + direct-server, restarts peers
bash $E id a                        # e.g. 200873980
bash $E id b                        # e.g. 298095041
bash $E connect b 10.99.0.1         # B controls A over direct IP
bash $E connect a 10.99.0.2         # A controls B over direct IP
bash $E connect a 10.99.0.2 ft      # file-transfer session A -> B
bash $E connect b <A-ID>            # rendezvous ID mode B -> A
bash $E sockets                     # established TCP to :21118
bash $E windows b                   # window titles end in "FocusDesk"
bash $E shot b evidence-b           # screenshot /tmp/opencode/e2e/evidence-b.png
bash $E teardown                    # removes netns, processes, Xvfb, iptables rules
```

Pass means: TCP established, a `Remote Desktop - FocusDesk` / file-transfer window
opens, and the controller's screenshot shows the controlled desktop. A previous
full run with screenshots is recorded in `/tmp/opencode/e2e/RESULTS.md`.

`configure` writes the permanent-password storage directly (prefix `01`, secretbox
of `00` + base64 SHA-256(password+salt), key = ASCII `/etc/machine-id`). The CLI
`--password`/`--option` path is rejected by root main-IPC UID checks on this host.

## 3. Real two-PC test (Windows fleet)

The Windows installer cannot be built on this Linux host. On a Windows build PC
(VS 2022 C++ workload, Rust 1.75, Flutter 3.24.5, vcpkg `x64-windows-static`):

```sh
cd flutter
flutter pub get --enforce-lockfile
python ../build.py --flutter        # installer under ../target/ (or the path build.py prints)
```

Then on two Windows PCs:

1. Install the installer-only build; do not use portable mode.
2. Open FocusDesk on each PC, write down its ID, and set the same style of permanent password.
3. PC-A: enter PC-B's ID + password; verify remote screen, mouse and keyboard.
4. PC-B: enter PC-A's ID + password; verify the reverse direction.
5. Open file transfer on each side and copy a small test file both ways.
6. Enable direct IP access and connect by `PC-IP` (port 21118) as a fallback test.
7. Record both IDs, screenshots and any failures.

To let us run step 3 ourselves on `win-l1kkatf985g` (100.81.129.112), add this key
to `C:\ProgramData\ssh\administrators_authorized_keys` as Administrator, or provide
WinRM credentials:

```
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGdJX5KViZTO2DJePAK9m22eQBx3d/tD/rNMPIE3QcWU coolify-focus
```

## Not covered

Artwork/logo replacement, store metadata, signing, release publishing, macOS/iOS/Android
builds on this host, and the pre-existing planning `master` branch in the GitHub repo.
