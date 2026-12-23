---
title: Expo
kind: guide
version: 0.2.0
description: "What Expo and React Native are, what they own in a monorepo (apps/mobile, iOS and Android only) and what they share with the other apps (contracts and rules, never components), which versions this guide targets and why React follows them, how the app is set up with Bun workspaces, its own tsconfig, Better Auth and the typed API client, and the EXPO-* rules. Read before adding a mobile app, changing the React version of a monorepo that has one, or signing in from a native app."
origin: tc96-claude
local-changes: []
defines: [EXPO]
rules: [ARCH, SCH, BUN-PKG, TEST]
aliases:
  - react native
  - mobile
  - apps/mobile
  - EAS
  - Metro
docs: https://docs.expo.dev
mcp: none
---

# Expo

## Contents

1. Definition
2. Responsibility
3. Version line
4. Setup
5. Sign-in
6. Commands
7. Where to look up the API
8. Rules (`EXPO-*`)
9. Sources

## 1. Definition

React Native draws an interface written in React with the native components of
iOS and Android. Expo is the framework around it: the Metro bundler, the native
modules, file routes (Expo Router), the generation of the native projects and
the hosted builds (EAS).

## 2. Responsibility

Expo owns `apps/mobile`: iOS and Android. The desktop is
[Tauri](../rust/tauri.md)'s. Both tools can target a phone; the split keeps one
owner per platform.

| Shared with the web apps | Not shared |
|---|---|
| the contract of each capability (`packages/core/<c>`, entry `./contract`) | `packages/ui`: it renders DOM elements and CSS |
| the isomorphic schemas of the auth family, and its client entries that touch no DOM | anything that reads `window` or `document` |
| the API's type, by `import type`, through Eden | anything that runs in the API process |

A project takes `apps/mobile` only when it needs it: the app is optional.

## 3. Version line

Written for Expo SDK 58: React Native 0.88, React 19.3.0, Node 22.13 or later.

- React Native carries its own renderer, built for one exact React version:
  0.88.2 embeds 19.3.0. Its peer range, `^19.3.0`, also accepts 19.3.1, so an
  install does not complain about the difference.
- Bun installs and runs the scripts. Expo's guide still asks for Node, which
  `bun create expo` and `bun expo prebuild` use.
- Better Auth's Expo plugin is `@better-auth/expo`, in the version of the
  project's `better-auth`.

## 4. Setup

Metro finds the workspaces by itself since SDK 52 through `expo/metro-config`;
a `metro.config.js` with `watchFolders` or `nodeModulesPaths` is left out.

The app has its own `tsconfig.json`. It extends Expo's base, which TypeScript 7
accepts, and not the monorepo's. `types: ["bun"]` is there for the tests, which
run in Bun; the app itself does not:

```json
{
  "extends": "expo/tsconfig.base",
  "compilerOptions": { "strict": true, "noUncheckedIndexedAccess": true, "types": ["bun"] }
}
```

`package.json`:

```json
{
  "main": "expo-router/entry",
  "scripts": {
    "dev": "expo start",
    "bundle": "expo export --platform android --platform ios",
    "typecheck": "tsc --noEmit",
    "test": "bun test"
  }
}
```

`bunx expo install <package>` picks the version that fits the SDK, instead of
the latest one.

The native folders are generated (`expo prebuild`) and git ignores them. A
native change is a config plugin in the app's config, not an edit in `ios/` or
`android/`.

knip reads `app.json`: it asks for `expo-updates` unless `updates.enabled` is
`false`, and for `expo-system-ui` when `userInterfaceStyle` is set for Android.
Leave out the key, or add the package.

Lint forbids `packages/ui`, `react-dom` and every server package in
`apps/mobile/**`.

Tests: what has no component (requests, the reading of the environment, rules)
runs with `bun test`. Expo's guide tests components with `jest-expo` and React
Native Testing Library, and does not mention `bun test`.

## 5. Sign-in

Better Auth's Expo integration keeps the session in the device's secure store
and sends it as a `Cookie` header.

1. The API adds the server plugin `expo()` and the app's scheme to
   `trustedOrigins`.
2. The app creates its client with `expoClient({ scheme, storagePrefix, storage })`,
   `storage` being `expo-secure-store`.
3. A call to the project's own API sends the cookie of `authClient.getCookie()`
   in the `Cookie` header, with `credentials: 'omit'`. `getCookie()` returns a
   promise.

The server plugin is not optional. A native app sends no `Origin`, and Better
Auth answers 403 to a request that carries a cookie without one; the plugin is
what gives those requests an origin. A sign-in alone, which has no cookie yet,
passes without it.

The API reads the scheme from an optional variable (`MOBILE_APP_SCHEME`), so a
project without a mobile app trusts none and does not load the plugin. The
peers of `@better-auth/expo` are optional: the API installs no Expo package.

```ts
const api = treaty<App>(apiUrl, {
  fetch: { credentials: 'omit' },
  headers: async () => ({ cookie: await authClient.getCookie() }),
})
```

## 6. Commands

| Runs | Command |
|---|---|
| the development server | `bun run --filter '@<scope>/mobile' dev` |
| a dependency in the right version | `bunx expo install <package>`, in the app's folder |
| the JavaScript bundles, with no device | `bun run --filter '@<scope>/mobile' bundle` |
| the native projects | `bunx expo prebuild` |
| a hosted build | `eas build --platform ios` |

Hosted iOS builds run on Expo's macOS runners.

## 7. Where to look up the API

- [docs.expo.dev](https://docs.expo.dev): SDK reference per version, monorepos,
  Bun, EAS.
- [reactnative.dev](https://reactnative.dev/docs/getting-started): components
  and styles.
- [Better Auth, Expo](https://better-auth.com/docs/integrations/expo).
- Expo has no MCP server configured in this plugin (`mcp: none`).

## 8. Rules (`EXPO-*`)

No skill applies Expo, so its rules stay here (`KNOW-14`).

- **`EXPO-01`** `react` and `react-dom` in the root catalog equal the React
  version React Native embeds. React changes only together with the SDK. The
  peer range hides a mismatch.
- **`EXPO-02`** One copy of `react` and one of `react-native` in the monorepo
  (`BUN-PKG-10`). Two copies of React Native are not supported, and two of React
  fail at run time.
- **`EXPO-03`** `apps/mobile` imports contracts, isomorphic entries and client
  entries that touch no DOM, and the API only by `import type`. It never imports `packages/ui`, `react-dom` or a
  server package. A lint rule enforces it.
- **`EXPO-04`** The app's scheme goes only into Better Auth's `trustedOrigins`,
  never into the API's list of browser origins: a native app is not a browser
  origin, and CORS does not apply to it.
- **`EXPO-05`** The session lives in `expo-secure-store`, never in
  `AsyncStorage` or a file.
- **`EXPO-06`** An `EXPO_PUBLIC_` variable is public: Expo writes its value into
  the bundle. It is read in one file, as `process.env.EXPO_PUBLIC_<NAME>`: with
  brackets or destructuring it is silently not replaced.
- **`EXPO-07`** `ios/` and `android/` are generated and never edited or
  committed. The next `prebuild --clean` drops an edit made there.
- **`EXPO-08`** An over-the-air update carries JavaScript, styles and images
  only. A change of native code, permission or SDK is a new store build.

## 9. Sources

- [Monorepos](https://docs.expo.dev/guides/monorepos/),
  [Bun](https://docs.expo.dev/guides/using-bun/),
  [SDK versions](https://docs.expo.dev/versions/latest/),
  [TypeScript](https://docs.expo.dev/guides/typescript/),
  [environment variables](https://docs.expo.dev/guides/environment-variables/),
  [unit testing](https://docs.expo.dev/develop/unit-testing/),
  [Continuous Native Generation](https://docs.expo.dev/workflow/continuous-native-generation/),
  [EAS Build](https://docs.expo.dev/build/introduction/),
  [EAS Update](https://docs.expo.dev/eas-update/introduction/),
  [Expo Router](https://docs.expo.dev/router/installation/), read on 2026-12-23.
- [Better Auth, Expo integration](https://better-auth.com/docs/integrations/expo):
  the plugins, the secure store, `getCookie()`. The page was written for SDK 55.
- The `react-native` 0.88.2 package: the renderer names React 19.3.0; the npm
  registry gives the peer range `^19.3.0`.
- Better Auth 1.7.14, `api/middlewares/origin-check.mjs`: the refusal of a
  cookie without an `Origin`.
- Run in tc96-mono on 2026-12-23, without a device: the setup of § 4, with
  TypeScript 7.0.2 and `bun test`; the bundles for Android and iOS; one copy of
  React and of React Native in `bun.lock`; the scheme of `EXPO-04` accepted as
  the `callbackURL` of a sign-in, and refused for another scheme or without the
  variable; the sign-out of a native app, 200 with the plugin and 403 without
  it.
- Not run yet: the app on a device or an emulator, so the secure store of
  `EXPO-05` too, and `prebuild` and `eas build` of § 6. Version 1.0.0 of this
  guide waits for that run.
