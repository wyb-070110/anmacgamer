# Releasing an update (Sparkle)

anmacgamer.app updates itself with [Sparkle 2](https://sparkle-project.org). Each copy checks the appcast once a day
(or when the user picks **anmacgamer → Check for Updates…** or **Settings → About → Check now…**). When it finds a
newer build, it downloads a **delta** (a binary patch against the installed version, usually a few MB) or, failing
that, the full DMG. It then checks the EdDSA signature, replaces the app and starts the new version. The user never
drags anything to Applications again.

| Piece | Where |
|---|---|
| Sparkle 2.10.1 (framework + tools) | `tools/fetch_sparkle.sh` → `deps/macos/Sparkle/` (not in git) |
| Updater code | `src/app/AppUpdater.{h,mm}`, `MacMenuBar.qml`, `AboutPage.qml` |
| Build number (`CFBundleVersion`) | CMake `GS_BUILD_NUMBER` (whole number, development builds 0) |
| Public key (`SUPublicEDKey`) | `gs_update_release_key` in `src/app/CMakeLists.txt` (`GS_UPDATE_PUBLIC_KEY` overrides it) |
| Appcast (`SUFeedURL`) | `https://wyb-070110.github.io/anmacgamer/appcast.xml` (GitHub Pages, `gh-pages` branch) |
| DMGs and deltas | assets of each GitHub release, `https://github.com/wyb-070110/anmacgamer/releases/download/<tag>/` |

A build without Sparkle (no `deps/macos/Sparkle`) still builds and runs. It just has no update menu item or About
card and never checks.

## Once: the signing key

Sparkle trusts an update only if its EdDSA signature matches the public key built into the installed app. The app has
no Apple Developer ID, so this signature is its only protection.

```bash
deps/macos/Sparkle/bin/generate_keys
```

This prints the public key and keeps the private key in your **login keychain**. Then:

1. Put the public key in `src/app/CMakeLists.txt` as `gs_update_release_key` (done on 2026-12-04). It is public,
   so it is fine in git.
2. Back up the private key: `deps/macos/Sparkle/bin/generate_keys -x ~/anmacgamer-sparkle-key.txt`. Move that file
   into your password manager, then delete it. **Never commit it, and never put it in the repo or a release.**
3. If the private key is lost, installed copies can no longer be updated. Users then have to install one DMG by hand,
   which carries the new key.

Also once: turn on GitHub Pages for `wyb-070110/anmacgamer` (Settings → Pages → Deploy from a branch → `gh-pages`
/ root) and push a `gh-pages` branch that holds only `appcast.xml`.

## Every release

1. **Number it.** Raise `GS_BUILD_NUMBER` above the last published one (the first Sparkle release is 4, after beta3)
   and, if needed, the version in the top-level `CMakeLists.txt`. Sparkle compares only the build number.

   ```bash
   cmake --preset mac-release -DGS_BUILD_NUMBER=4
   ```

2. **Build and package** as before:

   ```bash
   tools/fetch_sparkle.sh
   cmake --build --preset mac-release
   packaging/macos/package.sh beta4
   ```

   `package.sh` ends with an `== updates` line. It must show `build 4, feed https://…/appcast.xml`, not a WARNING.

3. **Make the appcast and deltas.** Keep a folder **outside the repo**, for example `~/anmacgamer-updates/`, holding
   the new DMG and the last two or three published DMGs. Download any that are missing from their GitHub releases;
   deltas are made from these old DMGs.

   ```bash
   cp build/package/anmacgamer-*-beta4-*.dmg ~/anmacgamer-updates/
   deps/macos/Sparkle/bin/generate_appcast --maximum-versions 1 --maximum-deltas 3 \
       --download-url-prefix https://github.com/wyb-070110/anmacgamer/releases/download/v2.2.1-beta4/ \
       ~/anmacgamer-updates/
   ```

   This writes `appcast.xml` and one `anmacgamer<new>-<old>.delta` per older DMG, and signs everything with the key
   from your keychain. With `--maximum-versions 1` the appcast lists only the new version, so every URL in it points
   at the new tag. To put release notes in the update window, add `--embed-release-notes` and a
   `anmacgamer-…-beta4-….md` file next to the DMG with the same base name.

4. **Publish.**
   - Create the GitHub release `v2.2.1-beta4` with the DMG **and every new `.delta` file** as assets.
   - Copy `appcast.xml` to the `gh-pages` branch and push it. Do this last: copies start updating as soon as they see
     the new appcast.

5. **Check.** In an installed older copy, click **Check for Updates…**. It should offer the new version and download
   the delta, not the DMG. (Measured in the local test: a code change was a 1.6 MB delta against a 67 MB DMG.)

## Notes

- **The first Sparkle release is installed by hand.** beta3 and earlier have no updater. From beta4 on, every
  version updates itself.
- **Deltas need an untouched app.** If the installed copy was changed (files added inside the bundle, a
  `portable.flag` with its data folder in `Contents/MacOS`), Sparkle downloads the full DMG instead. That is slower
  but still works.
- **Signing:** releases stay ad-hoc signed. Sparkle clears the quarantine flag on what it installs, so an updated app
  opens without right-click → Open. `generate_appcast` warns that "code signing identity" differs between versions.
  That is expected with ad-hoc signing and did not stop the update in testing. Only the EdDSA key matters.
- **Pre-releases and channels:** everything is on the default channel for now. When stable and beta releases both
  exist, give betas `--channel beta` and add a "Get beta updates" switch (`allowedChannelsForUpdater:` in
  `AppUpdater.mm`).
- **Testing against a local appcast:** set `GS_UPDATE_FEED_URL=http://127.0.0.1:8765/appcast.xml` when starting a
  build, or put that URL in a test copy's `SUFeedURL`. Use a separate bundle id and a throwaway key from a scratch
  folder, never your release key.
