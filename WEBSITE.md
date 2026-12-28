# LidBrew website

The static site lives in `website/`. The artwork, scripts and styles are local. The hero interaction is an illustrative demo, not a connection to the visitor’s Mac.

Build on Apple silicon with the same Swift toolchain used for LidBrew.

```sh
./build.sh
./package-website.sh
python3 -m http.server 8421 --bind 127.0.0.1 --directory website
```

Open [English](http://127.0.0.1:8421/?lang=en) or [简体中文](http://127.0.0.1:8421/?lang=zh). Without a language parameter the browser preference selects the language.

The ZIP and SHA256.txt are local build outputs. A fresh checkout needs the packaging step before downloads work. For a release, confirm version, architecture, signing and notarization status, update the package links and download copy together, and verify the downloaded archive. Only the contents of `website/` belong in a static deployment.
