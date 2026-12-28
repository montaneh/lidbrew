# LidBrew website and updates

The static site lives in `website/`. All artwork, scripts and styles are local. The demo shows sample tasks and never connects to a visitor’s Mac.

## Package a preview

On macOS with Xcode Command Line Tools and Python 3, run the following from the repository root. The build fetches the pinned Sparkle release and verifies its SHA-256. The packaging script installs dmgbuild into an isolated virtual environment under build/.

```sh
./build.sh
./package-website.sh
python3 -m http.server 8421 --bind 127.0.0.1 --directory website
```

Open [English](http://127.0.0.1:8421/?lang=en) or [简体中文](http://127.0.0.1:8421/?lang=zh). Without a language parameter the browser preference selects the language. DMGs, SHA256.txt and appcast.xml are generated artifacts. Package them before serving a fresh checkout. Deploy only the website directory, excluding obsolete downloads.

## Signed update releases

1. Increment both version strings in build.sh. Update the version and filename in website/index.html and website/site.js. Rebuild and package.
2. On the release Mac, run `./Packaging/sign-feed.sh`. The project-specific Sparkle key is in the macOS Keychain account `lidbrew-montaneh`. Only its public key belongs in source. Retain a secure backup. The script checks it against the installed public key, signs the disk image enclosure and feed, then verifies the signed feed. Re-run after any change to the DMG.
3. Validate the mounted DMG and the published download checksum. Run `codesign --verify --deep --strict` on the bundled app. The default build is ad hoc signed and not notarized. Sparkle update signing does not establish Apple Developer ID trust.
4. The configured feed is `https://github.com/montaneh/lidbrew/releases/latest/download/appcast.xml`. The enclosure URL uses the matching version tag, such as `v2.4.0`. A release requires the DMG and signed appcast.xml as assets available without authentication. A private repository does not provide this. For a separate public release host, update the feed in build.sh and the download prefix in Packaging/sign-feed.sh before distributing the first public build. Keep private source and keys private. Do not embed tokens.
5. Check for updates from the menu bar on a previous build. Verify the upgrade on a test Mac before promoting a release. Scheduled checks and automatic downloads are user choices. Relaunch is deferred while protection is active.
