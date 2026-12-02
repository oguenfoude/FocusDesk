# Build the Windows release yourself

GitHub Actions is currently blocked on this account ("account locked due to a
billing issue"), so the Windows ZIP must be built on a Windows PC. The workflow
`.github/workflows/windows-release.yml` is kept for when Actions is restored.

## One command on Windows

Prerequisites, installed as Administrator: VS 2022 with the **Desktop development
with C++** workload, Rust 1.75 with target `x86_64-pc-windows-msvc`, Flutter
3.24.5, Python 3, Git. All three tools must be in PATH.

```bat
git clone https://github.com/oguenfoude/FocusDesk.git
cd FocusDesk
git checkout main
scripts\windows-build.bat
```

Output: `focusdesk-1.5.3-windows-x64.zip` at the repo root. Upload it with:

```sh
gh release upload v1.5.3-focusdesk.1 focusdesk-1.5.3-windows-x64.zip --repo oguenfoude/FocusDesk
```

## Admin rights at runtime

The ZIP runs the controller UI without admin rights. To act as an unattended
controlled PC (ID + permanent password, capture and input at boot), run
`rustdesk.exe` **as Administrator** once and choose **Install**. This registers
the system service and virtual display driver; without it Windows UAC blocks
background desktop access.

## Server

The self-hosted server is public at
https://github.com/oguenfoude/focusdesk-server/releases. Download
`focusdesk-server-linux-amd64.zip`, run `rustdesk-utils genkeypair`, start
`hbbs`/`hbbr`, open TCP/UDP 21115–21119, and set ID server `<host>:21116`,
relay `<host>:21117`, and the generated public key in each FocusDesk client.
Local verification passed: both peers registered with `hbbs`, the session was
relayed through `hbbr`, and the ID connection authenticated.
