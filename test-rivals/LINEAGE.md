# Permanent F-SPEED Test APK lineage

User-approved independent Test lineage for F-SPEED Rivals. Do not use this identity for Play Store builds and never change the previous 8.x APK channels.

- Package: `com.fatihkoc.fspeed.rivals.test`
- Visible launcher: **F-SPEED Test**
- Initial source: F-SPEED Rivals 9.1.0 (91), Godot 4.8 project, source ZIP SHA-256 `ec9b59a16ae84bb9458c1951a0a04592190dab2c12c4250218d567ef7b5a5905`
- Signing certificate SHA-256: `ae57399358c202f264663d4df997a1a5f1ff924e322f0516fac34c35491906ec`
- Signing alias: `fspeed-test`
- Stable feed: `https://github.com/FatihKoc81/F-SPEED/releases/download/rivals-test-latest/update.json`
- Stable asset: `F-SPEED-Test.apk`

The owner's encrypted private keystore and randomly generated recovery password are backed up in owner-only storage, not this repository. Never generate a replacement signer or expose material in logs, git, releases, or build artifacts. Restore the same owner-only key for each build and reject any certificate mismatch.

For every subsequent Test update, import the latest actual supplied project source, keep its gameplay, enforce this package, launcher, updater URL and signing fingerprint, strictly increase the versionCode, generate a new signed APK, verify the certificate, package, version, exact byte count and SHA256, and stage a separate immutable prerelease link. Only after verification update the stable Test feed. Run `verify-release.sh` on the signed APK and metadata. Distinct package means initial install can coexist with earlier F-SPEED and Play; Android app data is not automatically transferred. Future upgrades retain the new package's data.

The full modern source package is maintained in the owner's private backup rather than republishing resources or private signing material. This branch records the permanent release contract and verification tooling.
