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

Edit copy in `WebsiteSource/home.mjs`, `WebsiteSource/guides.mjs` and `WebsiteSource/caffeinate.mjs`. The templates and generator produce the checked-in HTML and sitemap. The website version comes from the first English release heading in `RELEASES.md`. Run `node WebsiteSource/build.mjs --version` to check it. A newer development build in `build.sh` can ship separately. Dated test evidence and release notes describe specific versions and need a separate editorial review. Edit styles and interactive behavior directly in `website/site.css` and `website/site.js`. Keep the two 1200 × 630 share cards and the WebP backgrounds in the generator's asset list. Artwork is covered by [the asset terms](ASSETS.md).

The command builder is local to the browser. Keep the static timer, PID and build examples readable without JavaScript. Check both languages and verify that invalid values disable copying. The public Google verification file must stay in the deployment manifest and outside the sitemap.

## Download counts

The primary site and GitHub README links use [the download Worker](Downloads/worker.mjs). The alternative download, historical direct links and signed Sparkle feed point directly to GitHub Pages. Keep these paths available independently of the counter. Set up the Worker with a D1 binding named `DB` and apply [the schema](Downloads/schema.sql). Run `node --test Downloads/worker.test.mjs` to test the routes and stream handling.

In the authenticated D1 dashboard, open `download_summary` for total, today, trailing 7 and 30 calendar days and channel counts. Open `download_days` for the breakdown by day (UTC+8), version, source and language. Neither view is served by the public Worker. No visitor identifiers, IP addresses or raw user agents are written to D1.

The metric counts successfully streamed full DMG responses at the edge. Repeated downloads count separately. A response cannot establish a successful save, an install or a unique user. The Worker skips HEAD, range requests, prefetch, recognized bots, DNT and GPC requests. The direct paths bypass counting. Database failures leave the download intact. Verify a release through `/check/en/LidBrew-VERSION-universal.dmg` and compare it with the signed file. Check traffic is excluded from both views.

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

1. Increment both version strings in build.sh. Prepare the matching release heading in RELEASES.md, regenerate the site, update both README links, then rebuild and package. Record the exact build commit and published SHA-256 for release verification.
2. On the release Mac, run `./Packaging/sign-feed.sh`. Only Sparkle’s `generate_appcast` needs the signing key from Keychain account `lidbrew-montaneh`. Keep the private key in Keychain and retain a secure backup. The script verifies both signatures with the public key in the built app. Re-run after any change to the DMG. For repeat checks, run `swift Packaging/verify-release.swift website` or supply a folder containing the downloaded feed and DMG. These checks do not access the signing key.
3. Validate the mounted DMG and the published download checksum. Run `codesign --verify --deep --strict` on the bundled app. The default build is ad hoc signed and not notarized. Sparkle update signing does not establish Apple Developer ID trust.
4. Run `bash Packaging/publish.sh --release` to publish the website and signed feed at https://montaneh.github.io/lidbrew-site/appcast.xml via the isolated public montaneh/lidbrew-site repository. Keep previous DMGs available for cached feeds. Never publish private source or key material.
5. Check for updates from the menu bar on a previous build. Verify the upgrade on a test Mac before promoting a release. Scheduled checks and automatic downloads are user choices. Relaunch is deferred while protection is active.
