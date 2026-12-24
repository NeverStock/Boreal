# Boreal release notes

[Overview](README.md) / [Get started](README.md#get-started)

## 2.30 (build 38) — in-app update checks

- Check GitHub once a day or choose **Check for Updates…** from Settings or the menu bar shortcut menu. Automatic checks can be turned off.
- Review release notes and download size in Boreal. Download only on request. Choose **Later** to keep the current version.
- Boreal verifies the download and offers to open **Boreal Installer**. Updating a protected installation still requires administrator approval.

See the [update guide](docs/guide.md#check-for-updates) and [security notes](SECURITY.md#release-checks). The [experimental DMG](https://github.com/NeverStock/Boreal/releases/tag/v2.30) has no Developer ID signature or Apple notarization.

## 2.29 (build 37) — animated menu bar fan

The [v2.29 release](https://github.com/NeverStock/Boreal/releases/tag/v2.29) includes a universal DMG for macOS 13 and later, the matching source code and SHA-256 files.

- The menu bar icon spins in both icon-only and readings modes, even with the main window closed. It follows the fastest measured fan whether macOS or Boreal controls cooling. The numbers remain stationary.
- The animation stops when all fans stop or no valid speed is available. It pauses when the icon is hidden, the display sleeps or Reduce Motion is enabled. An unconfirmed return to automatic cooling still takes priority over the fan icon.
- The icon uses Core Animation and existing sensor readings. It adds no polling timer. Fan control, safety thresholds and sensor polling intervals are unchanged from 2.28.

The experimental installer has no Developer ID signature or Apple notarization. See [security and testing limits](SECURITY.md).

## 2.28 (build 36) — experimental DMG

The [v2.28 release](https://github.com/NeverStock/Boreal/releases/tag/v2.28) includes a prebuilt universal DMG, the corresponding source code and SHA-256 files. The installer supports 16 languages and requires no developer tools. Boreal is licensed under [GPL-3.0-only](LICENSE).

### What you can try

- Follow one minute of CPU and GPU temperatures. Check fan speeds, thermal pressure and estimated SoC power where the hardware provides it.
- Choose readings, an icon or a hidden menu item. Close all windows to release the separate AppKit panel process. Open Boreal again to see the window.
- Use the system language or select one of 16 languages in the app and installer.
- Explore the [optional fan curve](CONTROL.md) on the verified MacBook Pro M5 Pro profile only. Earlier cooling may reduce peak temperatures at the cost of more fan noise.

### New in 2.28

- Type a whole number directly into the **Return to macOS** field. Press Return to save or Esc to cancel. Incomplete or out-of-range input leaves the previous setting in place. The switch still controls automatic return. The difference from the main threshold stays the same when you change that threshold.
- Monitoring, the fan curve and sensor polling are unchanged from 2.27.

### Changes in the local 2.26 build

- Moving between points on the chart updates the marker and tooltip while reusing the graph image.
- The panel processes every incoming reading and can draw several updates together. Warnings and control actions still get immediate attention.
- The main process skips identical messages and sends fewer repeated settings to the panel.
- A short temperature check reads each selected sensor once. Boreal reuses the reference to the lid sensor and reads its current state on each check.
- The cooling schedule, control policy and privileged service are unchanged.

### Testing and limitations

The [compatibility matrix](COMPATIBILITY.md) describes the physical Mac, simulated layouts and Intel checks. A standard local build monitors without administrator access. Experimental control requires native arm64 on Mac17,9, a protected installation, approval and live hardware checks.

The experimental installer has no Developer ID signature or Apple notarization. See [security and recovery](SECURITY.md) before installing. Performance numbers in the [M5 Pro benchmark](docs/benchmark.md) come from Boreal 2.20.
