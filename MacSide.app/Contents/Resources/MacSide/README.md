# MacSide

<div align="center">

<img src="core/Logo.png" alt="MacSide logo" width="170" />

<h3>Control your Mac from your phone — locally.</h3>

<p>
  <a href="https://github.com/Blazey485/MacSide/releases/latest/download/MacSide.dmg"><img src="https://img.shields.io/badge/Download-MacSide.dmg-2ea44f?style=for-the-badge&amp;logo=apple" alt="Download MacSide.dmg" /></a>
  <a href="https://github.com/Blazey485/MacSide/releases/latest"><img src="https://img.shields.io/badge/Release-latest-blue?style=for-the-badge&amp;logo=github" alt="Latest release" /></a>
  <a href="#quick-start"><img src="https://img.shields.io/badge/Start-here-7c3aed?style=for-the-badge&amp;logo=rocket" alt="Quick start" /></a>
</p>

<p>
  <img src="https://img.shields.io/badge/macOS-11%2B-blue?style=flat-square" alt="macOS 11+" />
  <img src="https://img.shields.io/badge/runtime-stdlib%20only-green?style=flat-square" alt="stdlib only" />
  <img src="https://img.shields.io/badge/network-Trusted%20LAN-orange?style=flat-square" alt="Trusted LAN" />
  <img src="https://img.shields.io/badge/cloud-none-lightgrey?style=flat-square" alt="No cloud" />
</p>

</div>

A local, whitelist-only control panel for **macOS**, driven from a phone browser.

MacSide runs a small HTTP server on the Mac. The phone opens a page of large
buttons served from `core/panel.html`, `panel.css`, and `panel.js`. Each button
runs one predefined action. The panel does **not** expose arbitrary shell
commands, argv, or arbitrary file access. **No phone app, no cloud, no
third-party Python packages.** Trusted LAN only; do not expose the port to the
internet. macOS only; Windows is unsupported.

> [!TIP]
> Enable your browser's **Desktop mode** for more room and a horizontal layout;
> the portrait phone layout can feel crowded.

<table>
  <tr>
    <td align="center">🧩<br /><b>Whitelist-only</b><br />Predefined buttons, not a remote shell</td>
    <td align="center">📱<br /><b>Phone browser</b><br />No app store or cloud account</td>
    <td align="center">🖥️<br /><b>Native control center</b><br />Menu-bar app manages the server</td>
    <td align="center">🔐<br /><b>Encrypted admin auth</b><br />RSA-OAEP-SHA256, fail-closed</td>
  </tr>
</table>

<table align="center">
  <tr>
    <td align="center">📱<br /><b>Phone browser</b><br /><small>same trusted LAN</small></td>
  </tr>
  <tr>
    <td align="center">⬇️<br /><small>QR + #t=token</small></td>
  </tr>
  <tr>
    <td align="center">🖥️<br /><b>MacSide.app</b><br /><small>menu-bar control center</small></td>
  </tr>
  <tr>
    <td align="center">⬇️</td>
  </tr>
  <tr>
    <td align="center">⚙️<br /><b>Bundled Python server</b><br /><small>localhost / LAN</small></td>
  </tr>
  <tr>
    <td align="center">⬇️</td>
  </tr>
  <tr>
    <td align="center">✅<br /><b>Whitelisted macOS actions</b><br /><small>admin gate for dangerous ones</small></td>
  </tr>
</table>

> [!NOTE]
> **See how to install:** open the [install guide](INSTALL.md) for step-by-step setup.

> [!NOTE]
> Detailed guides live in [`docs/`](docs/README.md). The sections below are short summaries and keep the original anchors.

## Contents

- [Documentation index](docs/README.md)
- [Quick start](#quick-start)
  - [Requirements](#requirements)
  - [Download (macOS)](#download-macos)
  - [Start](#start)
    - [Mac app control center](#mac-app-control-center)
    - [Other terminals](#other-terminals)
  - [Connect phone](#connect-phone)
    - [Home-screen shortcut](#home-screen-shortcut)
- [Using the panel](#using-the-panel)
  - [Built-in actions](#built-in-actions)
  - [Extra pages](#extra-pages)
- [Add your own buttons](#add-your-own-buttons)
  - [Installed apps](#installed-apps)
  - [Custom scripts](#custom-scripts)
  - [Run in Terminal](#run-in-terminal)
  - [Edit `ACTIONS`](#edit-actions)
- [Security](#security)
  - [Auth](#auth)
  - [Runtime state](#runtime-state)
- [HTTP API](#http-api)
- [Permissions](#permissions)
- [Updates and releases](#updates-and-releases)
- [Commands](#commands)
- [Project files](#project-files)
- [Limitations](#limitations)
- [License](#license)

---

## Quick start

Install the app, start the server, and pair your phone. Full steps: [Quick start guide](docs/quick-start.md).

### Requirements

See [Requirements](docs/quick-start.md#requirements).

### Download (macOS)

See [Download (macOS)](docs/quick-start.md#download-macos).

### Start

See [Start](docs/quick-start.md#start).

#### Mac app control center

See [Mac app control center](docs/quick-start.md#mac-app-control-center).

#### Other terminals

See [Other terminals](docs/quick-start.md#other-terminals).

### Connect phone

See [Connect phone](docs/quick-start.md#connect-phone).

#### Home-screen shortcut

See [Home-screen shortcut](docs/quick-start.md#home-screen-shortcut).

---

## Using the panel

Which buttons, groups, and extra pages are available: [Panel guide](docs/panel.md).

### Built-in actions

See [Built-in actions](docs/panel.md#built-in-actions).

### Extra pages

See [Extra pages](docs/panel.md#extra-pages).

---

## Add your own buttons

Add installed apps, custom scripts, terminal access, or edit `ACTIONS`: [Customization guide](docs/customization.md).

### Installed apps

See [Installed apps](docs/customization.md#installed-apps).

### Custom scripts

See [Custom scripts](docs/customization.md#custom-scripts).

### Run in Terminal

See [Run in Terminal](docs/customization.md#run-in-terminal).

### Edit `ACTIONS`

See [Edit `ACTIONS`](docs/customization.md#edit-actions).

---

## Security

Auth, encryption, and runtime state: [Security guide](docs/security.md).

### Auth

See [Auth](docs/security.md#auth).

### Runtime state

See [Runtime state](docs/security.md#runtime-state).

---

## HTTP API

Endpoints and auth rules: [HTTP API guide](docs/http-api.md).

---

## Permissions

macOS permissions and troubleshooting: [Permissions guide](docs/permissions.md).

---

## Updates and releases

Release channels and update behavior: [Updates guide](docs/updates-and-releases.md).

---

## Commands

Script commands and what they do: [Commands guide](docs/commands.md).

---

## Project files

Where files live in the repo and bundle: [Project files guide](docs/project-files.md).

## Limitations

macOS only; no Windows; no remote desktop/second-display; no HTTPS; trusted
LAN; no sandbox; no arbitrary shell/file access through panel; trusted scripts
run as user; phone needs network; macOS apps/permissions/helpers required;
Sleep/Restart/Shut down reachability; Wi-Fi drop; user-added commands are trust
boundary.

---

## License

MIT. See [LICENSE](core/LICENSE).

---

© 2026 Blazey485 · Created by @Blazey485 · AI-assisted development · Discord: blaz3y__
MIT License · No cloud, no tracking, no phone app · Runs only on your trusted LAN.
