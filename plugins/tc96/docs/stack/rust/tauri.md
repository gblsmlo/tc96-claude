---
title: Tauri
kind: guide
version: 0.2.0
description: "What Tauri is, what it owns in a monorepo (apps/desktop: Windows, macOS and Linux, never a phone), why the first desktop app opens the deployed admin instead of its own screens, which version this guide targets, how it is set up and built per system, what sign-in needs with Better Auth, and the TAURI-* rules on remote pages, capabilities and updates. Read before adding a desktop app, opening a remote page in one, or giving a page access to the system."
origin: tc96-claude
local-changes: []
defines: [TAURI]
rules: [ARCH, CI]
aliases:
  - desktop
  - apps/desktop
  - src-tauri
  - webview
docs: https://v2.tauri.app
mcp: none
---

# Tauri

## Contents

1. Definition
2. Responsibility
3. Version line
4. Setup
5. Sign-in
6. Commands
7. Where to look up the API
8. Rules (`TAURI-*`)
9. Sources

## 1. Definition

Tauri builds a desktop app from a web page and a Rust program. The page runs in
the webview of the system: WebView2 on Windows, WebKit on macOS and Linux. The
Rust side opens the windows and gives the page the system functions it is
allowed to call.

## 2. Responsibility

Tauri owns `apps/desktop`: Windows, macOS and Linux. Tauri 2 also builds for iOS
and Android, inside a webview; here the phone is [Expo](../typescript/expo.md)'s
and the mobile targets stay off. A project takes `apps/desktop` only when it
needs it: the app is optional.

Tauri does not run a server. It serves static files and does not support
server-side rendering, so an admin that depends on server functions cannot be
packed inside it. Two shapes are left:

| Shape | For | Against |
|---|---|---|
| **Shell**: the window opens the deployed admin | the same screens, session and release as the web | nothing works offline but a notice page |
| **Own screens**: a static app in the bundle | can work offline | repeats the admin's screens, and its origin is not the site's, so sign-in changes (§ 5) |

The first desktop app of a project is a shell. Own screens come with a decision
record that names what has to work offline.

## 3. Version line

Written for Tauri 2.13 (2.13.1 on 2026-12-12). Tauri 3 is in alpha.

## 4. Setup

```text
apps/desktop/
├── package.json          # scripts; @tauri-apps/cli
├── moon.yml              # rust-check and rust-test as tasks
├── offline/index.html    # the page shown when the admin does not answer
└── src-tauri/
    ├── Cargo.toml
    ├── Cargo.lock        # committed
    ├── tauri.conf.json
    ├── build.rs          # fixes the addresses, TAURI-06
    ├── icons/            # tauri icon <logo>; a build fails without them
    └── src/              # no capabilities/ folder in a shell, TAURI-03
```

`.gitignore`, the formatter and the linter leave out `src-tauri/target` and
`src-tauri/gen`.

The Rust tasks are not named `test` and `typecheck`: a repository runs those in
every workspace, and these need Rust and the system's webview packages, which
most machines and the CI job do not have. The first compilation takes about
three minutes on four cores.

The notice page asks the admin for a fixed file (`/favicon.ico`) before it
leaves for it. The admin's first page does not serve: it redirects whoever has
no session, and a request from the app's own page never carries the cookie.

Fedora needs these packages:

```sh
sudo dnf install webkit2gtk4.1-devel openssl-devel curl wget file libappindicator-gtk3-devel librsvg2-devel libxdo-devel
sudo dnf group install "c-development"   # not needed when gcc is there
```

Each system builds on a runner of its own: Tauri's workflow example uses one
macOS, one Windows and two Linux runners. Those builds run by tag or by hand,
outside the pull request.

## 5. Sign-in

In the shell, the page is the deployed admin, on its own domain. The
window keeps the cookie as a browser does: a sign-in on the site sends the
person back to the admin, and the session is there after the app is closed and
opened again.

Better Auth has no official Tauri plugin; its maintainers closed the request as
not planned and point to a community one, `@daveyplate/better-auth-tauri`. A
shell needs neither. An app with its own screens, or sign-in through the
system's browser, needs a deep link and one of the community plugins, reviewed
before it is adopted.

## 6. Commands

| Runs | Command |
|---|---|
| the app in development | `bun run --filter '@<scope>/desktop' dev` (`tauri dev --no-dev-server`: a folder of files needs no server, and its address would be one more origin) |
| lint and types of the Rust side | `cargo clippy --locked --all-targets --manifest-path apps/desktop/src-tauri/Cargo.toml -- --deny warnings` |
| the Rust tests | `cargo test --locked --manifest-path apps/desktop/src-tauri/Cargo.toml` |
| the installers of this system | `bun run --filter '@<scope>/desktop' bundle` (`tauri build`) |

## 7. Where to look up the API

- [v2.tauri.app](https://v2.tauri.app): configuration, capabilities, plugins,
  distribution.
- [plugins-workspace](https://github.com/tauri-apps/plugins-workspace): the
  official plugins and the systems each one supports.
- Tauri has no MCP server configured in this plugin (`mcp: none`).

## 8. Rules (`TAURI-*`)

No skill applies Tauri, so its rules stay here (`KNOW-14`).

- **`TAURI-01`** `apps/desktop` targets Windows, macOS and Linux. Its mobile
  targets stay off.
- **`TAURI-02`** A remote page gets no access to the system: no capability names
  a `remote.urls`. Opening one is a decision record that lists each permission
  and the exact origin, never a wildcard.
- **`TAURI-03`** Every file in `capabilities/` is enabled by itself, so a shell
  has no such folder, and the config of any other app names the capabilities
  it uses.
- **`TAURI-04`** Registered Rust commands are open to every window until
  `AppManifest::commands` restricts them. An app that loads a remote page
  registers none, or restricts each one. A plugin registers commands too: a
  shell opens the browser with the function `tauri_plugin_opener::open_url` and
  does not register the plugin.
- **`TAURI-05`** The window navigates only to the origins of the project. Any
  other http or https link opens in the system's browser, and any other scheme
  opens nowhere. A link with `target="_blank"` passes through a hook of its own
  (`on_new_window`), not through `on_navigation`.
- **`TAURI-06`** The address of the admin is fixed when the app is built and is
  `https` outside development.
- **`TAURI-07`** The private key that signs updates stays in the CI's secrets.
  The updater refuses an unsigned update, and that cannot be turned off.

## 9. Sources

- [Frontend](https://v2.tauri.app/start/frontend/): static host, no server-side
  rendering. [Prerequisites](https://v2.tauri.app/start/prerequisites/): the
  webviews and the Fedora packages.
- [Capabilities](https://v2.tauri.app/security/capabilities/): the API closed to
  remote pages by default, `remote.urls`, files enabled by themselves, commands
  open to every window.
- [Updater](https://v2.tauri.app/plugin/updater/): the signature.
  [GitHub pipeline](https://v2.tauri.app/distribute/pipelines/github/): one
  runner per system.
- [Releases](https://github.com/tauri-apps/tauri/releases), read on 2026-12-23.
- Better Auth: [#8409](https://github.com/better-auth/better-auth/issues/8409)
  (not planned), [#10354](https://github.com/better-auth/better-auth/issues/10354)
  (the community plugin).
- Run in tc96-mono on 2026-12-23, on Fedora 45 with WebKitGTK 2.54, in a
  headless compositor, driven by `WebKitWebDriver`, with test sites in place of
  the admin and the web: the notice page and its retry; the sign-in that returns
  to the admin; the cookie after the app was closed and opened; five calls from
  the page to the system, all refused; links to another site, to `file:` and in
  a new window.
- Not run yet: the real admin in the window, Windows, macOS, and the updater of
  `TAURI-07`. Version 1.0.0 of this guide waits for the first of them.
