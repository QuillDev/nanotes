# Releasing NaNotes

NaNotes ships the Blood apps in `blood/` for macOS 15+ (Apple Silicon and Intel), Windows (x64), Linux (x86_64, glibc 2.38+) and Android 10+ (arm64). `blood/release/build.sh` builds them all on one Linux machine; its header lists what it needs. It signs both Mac apps with our Developer ID and has Apple notarize them, and fails if Apple refuses. The `Release` workflow then signs the desktop updates and publishes.

## Cutting a release

1. Bump the version in `package.json` and `blood/core/update.blood`, then commit and merge to `main`.

2. From a clean checkout of that commit, build and upload to a draft:

   ```bash
   bash blood/release/build.sh /tmp/nanotes-release
   gh release create v0.5.0 /tmp/nanotes-release/* --draft --target "$(git rev-parse HEAD)" --title "NaNotes 0.5.0" --generate-notes
   ```

3. Run the workflow, which adds the update signatures, `latest.json` and `SHA256SUMS.txt`, then makes the draft public:

   ```bash
   gh workflow run release.yml -f tag=v0.5.0
   ```

Installed Mac, Windows and Android apps, and Linux ones from `install.sh`, find these files through `latest.json` and offer the update in Settings. 0.5.0 has no updater, so it is replaced by hand once. A `.deb` install updates by installing the next `.deb`.

## Automatic package manager updates

The `publish` job automatically updates downstream package managers when the corresponding repository secrets are configured in `QuillDev/nanotes` (and skips cleanly without failing the release when they are not):

### Homebrew tap (`QuillDev/homebrew-tap`)

Add a GitHub PAT with write access to `QuillDev/homebrew-tap` as the `HOMEBREW_TAP_TOKEN` Actions secret. On every release, the workflow updates `Casks/nanotes.rb` with the new version and macOS arm64/x64 SHA256 checksums (and removes the legacy source `Formula/nanotes.rb` if present). Without the secret, the workflow prints the generated `Casks/nanotes.rb` in the run summary for manual copying.

### WinGet (`microsoft/winget-pkgs`)

`winget-releaser` updates existing packages in `microsoft/winget-pkgs`, so the very first version needs a one-time submission after a GitHub Release has the Windows installer attached:

```bash
komac new QuillDev.nanotes \
  --version <version> \
  --urls https://github.com/QuillDev/nanotes/releases/download/v<version>/NaNotes_<version>_x64-setup.exe \
  --submit
```

To automate future WinGet updates on every `v*` release tag, fork `microsoft/winget-pkgs` under `QuillDev` and add a GitHub PAT with `public_repo` scope as the `WINGET_TOKEN` Actions secret in `QuillDev/nanotes`.

## Android signing

Every APK must be signed with the same key, or Android refuses to install it over the previous version. The key is a PKCS12 keystore with alias `nanotes`, stored as two Actions secrets: `NANOTES_ANDROID_KEYSTORE_BASE64` (the keystore, base64) and `NANOTES_ANDROID_KEYSTORE_PASSWORD`. Never replace the key; keep a backup outside GitHub. The Android version code comes from the app version (`major * 1000000 + minor * 1000 + patch`), so every release must bump the version.
