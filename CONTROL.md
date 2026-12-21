# Optional fan control

Boreal can start cooling earlier to help reduce peak SoC temperatures during sustained workloads. Faster fans are louder. Choose **Monitoring** if you prefer to leave speed and noise decisions to macOS.

Fan control targets one verified hardware profile, the MacBook Pro M5 Pro identified as `Mac17,9` in native arm64 mode. The controller uses undocumented SMC behavior. The selected threshold controls the fan response and cannot guarantee a temperature ceiling. Compatibility with future firmware is uncertain.

**Developer preview.** The experimental DMG includes unsigned packages that request administrator privileges. For control testing on a dedicated Mac, review the code and [build your own disk image](README.md#build-from-source). For [compatibility reports](COMPATIBILITY.md), use ordinary monitoring and skip this procedure. The system installation path has been exercised using package inspection, temporary files and simulated service registration. A full privileged installation, update and recovery on a dedicated Mac remain to be tested.

## Set up from the disk image

1. Back up the existing installation and service. Turn off auto cooling, confirm that macOS controls the fans and quit Boreal and other fan managers. Keep the lid open. Stop if handoff is unconfirmed.
2. Open **Boreal Installer** on the mounted disk image. Select **Monitoring and fan control** or update your existing system installation. Confirm the setup.
3. The installer checks the read-only hardware profile. A separate macOS Installer window opens for the protected part of the installation. Complete it and close the system window. Leave the disk image mounted until Boreal Installer finishes.
4. The package obtains the console user on the receiving Mac. It checks the same account and package in both phases. The client record is written locally. The wizard verifies the installed payload before moving a previous user copy to `~/Applications/.Boreal.before-control`. It attempts to keep your login setting.
5. If requested, allow Boreal in Login Items and return to **Check again**. Reopening the same installer can resume an intact deployment. Setup checks the automatic mode and release response without requesting a manual speed. Review your preferences before running a workload. Previous cooling preferences may resume on launch.

A regular install has no helper or registration files. For optional control the app lives at `/Applications/Boreal.app` and the protected worker and client record live under `/Library/PrivilegedHelperTools/local.boreal.cooling`. The service checks the active user, client identity and model independently of the app.

## Failure and recovery

- Closing macOS Installer does not prove success. Setup verifies the installed payload. If the GUI and service disagree, keep Boreal closed. Inspect the log before retrying.
- The application and the two service files are separate transactions. A cleanup handler attempts to restore the prior pair on ordinary errors. Power loss or a forced stop can interrupt either transaction. User rollback in the Actions menu cannot restore a protected installation.
- Keep the original trusted disk image for repair. The same payload can recover a missing service directory or an intact previous pair for the same user. Unexpected files or a partial pair require manual review.
- Pending background approval is distinct from failure. A failed handshake attempts to undo only newly created registration. Files remain installed. If migration stopped with two copies, keep both closed and inspect the protected copy and user backup before retrying.
- If return to macOS cannot be confirmed, check the app warning, close other fan utilities and restart the Mac if the warning persists.

## Remove

Disable cooling and Open at login, confirm automatic fan mode and quit Boreal. In the matching installer select **Actions → Remove Boreal**. The installer unregisters the login item and service before requesting removal of the protected pair via macOS Installer. If you cancel, registration may already be disabled. Keep Boreal until removal is confirmed. Then move the selected application to Trash. Settings and user backups remain. Do not manually delete system sockets or other jobs.

The removal package verifies the installed build. To remove an older system installation directly, use the original matching removal procedure.

## Inspect packages without installing

The maintainer build runs tests on the precompiled payloads. After a clean `./build.sh` in Source you can also run `./install.sh --control-package` followed by `./Tests/Packages.sh`. This creates and inspects local packages without opening Installer. The generated packages in this preview are unsigned. Only the DMG is intended as a user entry point.
