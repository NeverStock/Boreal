# Security and release status

The [Boreal 2.30 release](https://github.com/NeverStock/Boreal/releases/tag/v2.30) includes an experimental DMG and matching source code. Updates require separate approval for download and for opening the installer. The installer and app use ad hoc signatures, which cannot establish the publisher's identity. There is no Developer ID signature or Apple notarization. The optional control and removal packages are unsigned and require administrator approval. Choose **Monitoring** for a user-only installation without a privileged service.

The SHA-256 file helps detect download errors. A checksum hosted alongside the DMG cannot authenticate the publisher. If you downloaded both files into Downloads, you can check your copy in Terminal.

```sh
cd ~/Downloads && shasum -a 256 -c Boreal-2.30.dmg.sha256
```

Expect `Boreal-2.30.dmg: OK`. Stop if the check fails, the origin is unclear or macOS reports malware or damage. A local Gatekeeper assessment rejected both the installer and the app. Keep system protections enabled. Read [Apple’s guidance on opening apps](https://support.apple.com/en-us/102445) before deciding whether to trust this build.

## Reporting

Use **Security → Report a vulnerability** if the repository offers private reporting. Include the affected version or commit, macOS version, installation mode, observed impact and a safe description of the circumstances. Omit account names, serial numbers, tokens, hardware UUIDs and full system reports.

If private reporting is unavailable, request a private channel from the maintainer without describing the issue publicly. Keep sensitive details out of public issues, pull requests and build logs. Avoid tests that could affect cooling or damage hardware.

For a missing sensor or a display issue, see [compatibility reports](COMPATIBILITY.md). For unexpected cooling behavior, stop the workload and see [failure and recovery](CONTROL.md#failure-and-recovery).

## Release checks

Boreal checks the [latest public release](https://api.github.com/repos/NeverStock/Boreal/releases/latest) once a day by default. Disable **Check for updates daily** in Settings to use manual checks only. The first automatic check is scheduled shortly after launch. Subsequent launches respect the saved deadline. Automatic failures are silent.

The request runs as the current user in a separate, short-lived instance of BorealPanel. The owner supplies the language, appearance and check mode locally. This instance has no sensor client or privileged connection. It receives no readings. The owner accepts no update commands from it. The ephemeral network session uses no stored cookies or credentials. GitHub and its delivery service can see connection details such as the IP address. Boreal sends no sensor data or persistent user identifier.

The checker accepts a newer numeric release with one matching DMG, a bounded size and a GitHub SHA-256 digest. It ignores drafts and prereleases. Download requires a click. The client allows only the expected GitHub URL and a redirect to GitHub’s release asset host for this repository. It checks size and digest, marks the private temporary copy as quarantined and verifies it again before mounting it read-only. Only **Open Installer** requests a launch through macOS after checking the bundle identifier, version and signature integrity. The user must still confirm the upgrade in the installer.

The metadata and binary share the same trust source. These checks cannot protect against a compromised release account or establish a developer identity. Gatekeeper may block the launch. Keep system protections enabled. No background installation or replacement of protected files takes place.

## Trust boundaries

- **Window process.** The menu process owns settings, the sensor queue, CPU diagnostics and the only service client. Its bundled, separately signed BorealPanel executable is a user process. It contains the views and no sensor transport or service client. The privileged daemon still pins the owner executable. The panel receives one end of a private socket pair via standard input. There is no named endpoint. Each session requires a new handshake and ordered, bounded commands. The panel may reuse the last validated settings only in the same session with the same command acknowledgement. Actions and new acknowledgements carry full settings. The owner checks the control profile, parameters and operating state. A dropped or blocked peer cannot block a sensor poll, cancel automatic cooling or quit the owner. The owner can display its built-in UI if panel startup fails. The panel runs as the same user and is not a sandbox for untrusted code.

- **Throttling indicator.** Only the unprivileged client reads CPU power limits, the optional GPU thermal channel and experimental CPU event and performance counters on Mac17,9. The counter readers use a weak link to the macOS system library for IOReport on Apple silicon. Unsupported channels are unavailable. Sampling stops when the panel is hidden or the session is suspended. The indicator has no control privileges and cannot issue fan commands.
- **One universal app.** Both slices use a read-only SMC transport. Writes are compiled only into the optional helper. An ordinary installation contains no helpers or launchd plists. The app refuses root execution. Monitoring uses the current user's privileges.
- **Control access.** A compatible model alone cannot unlock the client. The production app also checks the protected installation, file ownership, permissions and registered service status. A saved preference alone cannot activate IPC. Eligibility is evaluated at launch. Reopen Boreal after setup or approval.
- **Setup.** A model and architecture check, explicit confirmation and read-only probe precede optional system provisioning. The disk image contains an installer with signed resources, a user archive and precompiled optional packages. The wizard verifies the bundle and SHA-256 manifest before extraction. It checks the native CDHash, the entire universal executable, the worker digest, protected paths and the active console user. The preinstall phase records the receiving console UID and native digest in a root-owned temporary record. A mismatch aborts the service transaction. The postinstall phase consumes the record. An interrupted preinstall can leave that record for a later verified retry. The unsigned package itself must be trusted before running it.
- **Service.** The client's local socket transport checks endpoint ownership and peer UID. The worker independently verifies the model, automatic mode at acquisition, schema and limits. The supervisor checks the active console user, peer credentials, kernel audit token, code identifier and pinned digest. The worker rechecks the active user for control requests. The protocol accepts a small command set. It has no arbitrary register access.
- **Failure.** The worker attempts to return owned fans to macOS on disconnect. A supervisor monitors the worker during a session. Hardware, kernel or power failures can prevent recovery. Warnings remain visible in the panel even if the menu item is hidden. See [recovery instructions](CONTROL.md).

## Reproduce local checks

Use a clean checkout, Apple command line tools and a logged-in desktop session. These checks do not register a service or command physical fan speeds.

```sh
./Source/test.sh
./Source/Tests/Audit.sh
./Source/Tests/Activation.sh
./make-installer.sh
```

The build validates all 16 embedded language catalogs, automatic selection, manual overrides and reset in an isolated preferences domain. The DMG build runs Tests/Distribution.sh and Tests/Setup.sh against a fully assembled installer. A fixture redirects the GUI engine to a private folder, isolates process detection and prevents opening the system package. The activation checks use a fake app. Installer tests use temporary user files. Package tests inspect the actual payload and simulate privileged ownership and service state. They do not run macOS Installer.

## Continuous integration

The [checks workflow](.github/workflows/checks.yml) uses GitHub-hosted macOS runners, a read-only repository token and a pinned checkout action with credential persistence disabled. It uses no signing secrets or release credentials and uploads no packages. Treat pull request code as untrusted. Review workflow changes before approving runs from new contributors.

## Remaining validation

The experimental DMG has not completed the full release checklist. Before a stable release, test fresh install, upgrade, interruption, consent refusal, reboot, wake, switching accounts, migration, removal and recovery on a dedicated machine. Test real Intel and more Apple silicon models. Have the privileged code reviewed independently and sign and notarize packages intended for distribution. See [Apple’s distribution guide](https://developer.apple.com/macos/distribution/) and [service registration rules](https://developer.apple.com/documentation/servicemanagement/smappservice/register%28%29). The hardware interface is undocumented.
