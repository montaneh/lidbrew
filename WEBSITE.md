# LidBrew website and updates

The static site lives in `website/`. All artwork, scripts and styles are local. The demo shows sample tasks and never connects to a visitor’s Mac.

## Edit and test the website

Node.js 18+ is needed for website generation only. Run these commands from the repository root.

```sh
node WebsiteSource/build.mjs
node WebsiteSource/build.mjs --check
node WebsiteSource/check.mjs
python3 -m http.server 8421 --bind 127.0.0.1 --directory website
```

Edit copy in `WebsiteSource/home.mjs` and `WebsiteSource/guides.mjs`. The templates and generator produce the checked-in HTML and sitemap. The app version comes from `build.sh`. Dated test evidence and release notes describe specific versions and need a separate editorial review. Edit styles and interactive behavior directly in `website/site.css` and `website/site.js`. Keep the two 1200 × 630 share cards and the WebP backgrounds in the generator's asset list. Artwork is covered by [the asset terms](ASSETS.md).

Open [English](http://127.0.0.1:8421/) and [简体中文](http://127.0.0.1:8421/zh/). Test both with scripts disabled. Legacy links such as [the Chinese comic](http://127.0.0.1:8421/?lang=zh#before-after) use a client-side redirect that retains the fragment and other parameters. Installer files are absent from a fresh source checkout.

## Publish website changes only

After reviewing the generated diff and committing source and output together, run `bash Packaging/publish.sh --site-only`. It checks the deployed version, feed URL and DMG checksum in a fresh checkout of the Pages repository. It copies only the paths printed by `node WebsiteSource/build.mjs --manifest`. The feed, checksum and DMGs must remain unchanged. No signing key is needed. When retiring a URL, review the old file separately and preserve an appropriate redirect.

After Pages finishes, compare the live sitemap and each HTML page with local output. Verify the download and feed separately. For a website-only rollback, revert that web commit in the Pages repository without changing the app release.

## Package a preview

On macOS with Xcode Command Line Tools and Python 3, run the following from the repository root. The build fetches the pinned Sparkle release and verifies its SHA-256. The packaging script installs dmgbuild into an isolated virtual environment under build/.

```sh
./build.sh
node WebsiteSource/build.mjs
./package-website.sh
```

## Signed update releases

1. Increment both version strings in build.sh. Regenerate the site, update the README links and RELEASES.md, then rebuild and package. Record the exact build commit and published SHA-256 for release verification.
2. On the release Mac, run `./Packaging/sign-feed.sh`. The project-specific Sparkle key is in the macOS Keychain account `lidbrew-montaneh`. Only its public key belongs in source. Retain a secure backup. The script checks it against the installed public key, signs the disk image enclosure and feed, then verifies the signed feed. Re-run after any change to the DMG.
3. Validate the mounted DMG and the published download checksum. Run `codesign --verify --deep --strict` on the bundled app. The default build is ad hoc signed and not notarized. Sparkle update signing does not establish Apple Developer ID trust.
4. Run `bash Packaging/publish.sh --release` to publish the website and signed feed at https://montaneh.github.io/lidbrew-site/appcast.xml via the isolated public montaneh/lidbrew-site repository. Keep previous DMGs available for cached feeds. Never publish private source or key material.
5. Check for updates from the menu bar on a previous build. Verify the upgrade on a test Mac before promoting a release. Scheduled checks and automatic downloads are user choices. Relaunch is deferred while protection is active.
