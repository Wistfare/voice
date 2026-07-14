# Distribution and installers

The Voice brand icon is generated from `assets/images/voice_icon.png` for macOS
and Windows. Linux ships the same icon through its hicolor theme entry and uses
the `com.wistfare.voice` desktop ID.

Regenerate platform icons after changing the source artwork:

```sh
dart run flutter_launcher_icons
```

## macOS

The direct release path is a signed, notarized application inside a
drag-to-Applications DMG. Build the unsigned local installer with:

```sh
./tool/package_macos.sh
```

This produces `build/installer/macos/Voice.dmg`. Production release automation
must sign the Flutter app bundle and nested frameworks, notarize the DMG, and
staple the ticket before publishing it.

## Windows

Run on Windows with Flutter desktop support, Visual Studio Build Tools, and
Inno Setup 6 installed:

```powershell
.\tool\package_windows.ps1
```

The script builds the release bundle and compiles
`build/installer/windows/Voice-Setup-1.0.0.exe`. Production releases should use
an Authenticode certificate and sign both `voice.exe` and the installer. The
installer registers `voice://` for the one-time browser login return and removes
that registration on uninstall.

## Linux

Run on Linux with Flutter's GTK build dependencies installed:

```sh
./tool/package_linux.sh
```

This produces a portable x64 tarball. Secure token storage requires libsecret
and a desktop keyring service; `.deb`/RPM packages must declare that runtime
dependency. The desktop entry registers `x-scheme-handler/voice`. A later
release pipeline can use the same
bundle and desktop/icon entries to create `.deb`, RPM, Flatpak, or AppImage
packages without changing the Flutter UI.

Every installer must preserve the `voice://` handler. The handler carries only
a single-use, PKCE-bound Voice code; it never contains Google credentials or a
long-lived Voice token.

## GitHub Actions

The root release workflow builds Flutter desktop artifacts for macOS, Linux, and
Windows when a `v*` tag is pushed. These are CI/release artifacts, not store
submissions.

Desktop release hardening still needs platform-specific signing:

- macOS releases need app signing, notarization, and stapling.
- Windows releases should use Authenticode signing.
- Linux packages should declare runtime dependencies such as libsecret.

Keep signing credentials in GitHub Actions encrypted secrets or platform signing
systems, never in the repository.
