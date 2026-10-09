# FocusDesk — remote desktop for our office

Self-configured remote desktop for 40 office PCs. Same EXE everywhere, AnyDesk-style **ID + permanent password**, public servers (no self-host, no keys). Branded RustDesk v1.5.0 — name, blue theme, icons, About strings.

## 1. How it works

```
┌──────────┐   ┌──────────────┐   ┌────────────────┐   ┌──────────────┐
│ INSTALL  │──▶│ ID APPEARS   │──▶│ SET PERMANENT  │──▶│ SHARE ID +   │
│ same EXE │   │ on main win  │   │ PASSWORD       │   │ PASSWORD     │
└──────────┘   └──────────────┘   └────────────────┘   └──────┬───────┘
                                                             │
              ┌────────────────────────┐                     ▼
              │ BOTH WAYS — PC-A ◀──▶ PC-B ◀── public rendezvous  │
              │ rs-ny.rustdesk.com     │     │ 21116/21117 (21118/19 WS) │
              └────────────────────────┘     └──────────────────────────┘
```

1. Install `dist/rustdesk-1.5.0-install.exe` (installer-only, never portable).
2. Launch → numeric **ID appears** on main window.
3. Settings → set **permanent password**.
4. Peer types your ID → **Connect** → enters password → remote session.
5. Every PC is host + client — works **both directions**.

Network: `rs-ny.rustdesk.com`, pubkey in `upstream/libs/hbb_common/src/config.rs:117-118`. Ports **21116 rendezvous, 21117 relay, 21118/21119 WS**. No server to run.

GATE: **2-PC connect test** (install → ID → pwd → both ways) before fleet and after every rebuild.

## 2. GUI tour (desktop)

```
MAIN WINDOW (desktop_home_page Row)
+--------+------------------------------------------------+
| LEFT   | RIGHT (ConnectionPage)                         |
| 200px  |  [CONNECT CARD max600|card420 r16]             |
| logo   |   [ Enter Remote ID — 22px ]                  |
| 300x60 |   [Connect 32h][Transfer 32h][··· 32x32]       |
| ID 22  |   badges 11px: Control File Audio Clip TLS1.3 |
| Pwd 15 |------------------------------------------------|
| blue   |  [PILL TABS h32 r8: Recent|Fav|Found]         |
| card   |  [ peer list cards ]                           |
|        |------------------------------------------------|
|        |  [● Ready 14px] (status bar h42)               |
+--------+------------------------------------------------+
| TABBAR h28: [FD icon 16][FocusDesk 13][tab + top-accent 2.5px][x 18] |

SESSION → tab per peer, toolbar overlay (quality / keyboard-mouse / file / chat / close).
Incoming side → ConnectionManager card (Connected / close / remove).
SETTINGS → ABOUT: `About FocusDesk` + Version / Build Date / Fingerprint / ID + Privacy/Website links. `Powered by RustDesk` kept.
```

- Main: `upstream/flutter/lib/desktop/pages/desktop_home_page.dart` + `connection_page.dart`.
- Tabs: `desktop/widgets/tabbar_widget.dart:644` (title `FocusDesk`), `common/widgets/peer_tab_page.dart:102-217` (pills).
- Session toolbar: `desktop/widgets/remote_toolbar.dart`. About: `desktop/pages/desktop_setting_page.dart:2535`, `mobile/pages/settings_page.dart:569,1174`.

## 3. Look & feel — blue + slate, light/dark

Single source: `MyTheme` in `upstream/flutter/lib/common.dart`.

| Token | Hex | Where |
|---|---|---|
| Primary `accent` / `button` / borders | `0xFF2563EB` | `common.dart:251,260`, `desktop_home_page.dart:35` |
| Hover / darker blue | `0xFF1D4ED8` | home gradient, `icon.svg` `#2563EB→#1D4ED8` |
| Translucent | `accent50 0x772563EB`, `accent80 0xAA2563EB` | `common.dart:252-253` |
| Light surface | `grayBg 0xFFEFEFF2`, card `grayBg`, input fill `grayBg` | `common.dart:250` |
| Light border | `0xFFE2E8F0` (dialogs, cards, popup) | `common.dart:381-390` |
| Dark scaffold/dialog | `0xFF18191E`, card/input `0xFF24252B` | `common.dart:470-499` |
| Dark border | `0xFF334155`, popup `0xFF1E293B` | `common.dart:479-488,566-571` |
| Muted text | light `0xFF64748B` / dark `0xFF94A3B8`, selected light `0xFF0F172A` | `tabbar_widget.dart:1436-1482` |
| ID colors | `idColor 0xFF00B6F0`, `cmIdColor 0xFF21790B` | `common.dart:256,258` |
| Status | success `0xFF32BEA6`, error `0xFFE04F5F`, pwd prompt `0xFFAD448E`, default `0xFF2563EB` | `common.dart:1314-` |
| ID icon | size 50 + right 16; dialog title 21 | `common.dart:1353-1399` |

Shape: dialog radius **16**, elevation **12** · buttons radius **8**, h32 · popup radius **12** · tabs h28, pill r8, selected top-accent **2.5px** · scrollbar w6 · fonts title 19 / body 14/12 / label 16 / ID field 22 / title `FocusDesk` 13. Desktop = no splash (`NoSplash`); mobile keeps Material splash. Tooltip waits 1.5s.

Logos: `FD` mark — flutter `flutter/assets/icon.svg` (blue gradient, rx14), installer `flutter/windows/runner/resources/app_icon.ico` (48 KB), tray + `res/*.png/.ico`, `res/logo.svg` / `logo-header.svg`, `res/32x32→128x128@2x.png`. Bundle `name FocusDesk` (`Cargo.toml`), `APP_NAME FocusDesk` (`libs/hbb_common/src/config.rs:72`), `Runner.rc` FileDescription `FocusDesk Remote Desktop`. Untouched on purpose: `rustdesk.exe`, `com.carriez.rustdesk`, rendezvous/ports, `is_custom_client()`.

## 4. Getting it on all 40 PCs

```
[USB/share EXE] → [install ×40, ~2 min each] → [ID+IP+pwd → FLEET.md]
 → [arp -a check] → [pending → installed → verified]
 GATE first: 2-PC test both directions
```

Per PC: install → note on-screen ID → set password → record in `FLEET.md` (Nickname / ID / IP via `arp -a` / Password / Status). `verified` = test-connected.

## 5. Limits

- Installer-only (`python build.py --flutter`, never `--portable`).
- Public servers only — office needs internet; no keys/accounts.
- Upstream AGPL-3.0 — internal fleet OK; publishing/selling EXE later = must offer source.

## 6. For builders

Toolchain + build order + branding allow/forbid lists live in `AGENTS.md` (read it first). Pins: Rust 1.75 · Flutter **3.24.5** exact · LLVM 15.0.x · codegen **1.80.1** · vcpkg `libvpx libyuv opus aom`. Dev gate: `cd upstream/flutter && flutter analyze` = 0 errors. `dist/*.exe` timestamp is truth — rebuild before rollout.
