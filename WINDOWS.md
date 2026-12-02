# FocusDesk for Windows

## Download

Public release: https://github.com/oguenfoude/FocusDesk/releases
Download `focusdesk-<version>-windows-x64.zip`, extract it, and run `rustdesk.exe`.
The ZIP is the portable bundle: no installer and no admin rights are required to
run the controller UI.

## Running as the controlled (remote) side

For unattended access (ID + permanent password, screen capture and input), run as
Administrator once and choose **Install** in FocusDesk. This registers the system
service and the virtual display driver; Windows UAC otherwise blocks background
screen capture and input. After installation, FocusDesk starts at boot.

- Set a permanent password in Settings → Security.
- Note the numeric ID shown on the main window.
- Give that ID and the password to the person connecting.

## Self-hosted server

Use the public FocusDesk Server release at
https://github.com/oguenfoude/focusdesk-server/releases and set in
Settings → Network → Self-hosted server:

- ID server: `<server-ip>:21116`
- Relay server: `<server-ip>:21117`
- Key: the public key from the server

Open TCP/UDP 21115–21119 in the server firewall. If both PCs are on the same LAN,
direct IP access (port 21118) works without the server.

## Verification on two PCs

1. Install on both PCs as Administrator.
2. Record both IDs, set permanent passwords.
3. Connect A→B by ID and password; verify screen, mouse and keyboard.
4. Reverse B→A.
5. Transfer a small file both ways.
6. Repeat using direct IP if available.
