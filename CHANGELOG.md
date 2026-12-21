# Boreal release notes

[Overview](README.md) / [Build and run](README.md#try-boreal) / [Русский](Source/README.md)

## 2.28 (build 36) — source preview

This first source preview includes the universal macOS app, the installer sources, translations and tests under [GPL-3.0-only](LICENSE).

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

There is no signed public installer. See [security and recovery](SECURITY.md) before building a local test image. Performance numbers in the [M5 Pro benchmark](README.md#m5-pro-benchmark) come from Boreal 2.20.
