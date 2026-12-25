<p align="center">
  <img src="images/logo.png" width="108" alt="">
</p>

<h1 align="center">Boreal</h1>

<p align="center">
  A native menu bar monitor for Mac.<br>
  Track CPU and GPU temperatures, fan speeds and signs of throttling.
</p>

<p align="center">
  <a href="https://github.com/NeverStock/Boreal/releases/latest">Download&nbsp;for&nbsp;Mac</a> &nbsp; | &nbsp;
  <a href="docs/build.md">Build&nbsp;guide</a> &nbsp; | &nbsp;
  <a href="docs/guide.md">User&nbsp;guide</a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="images/dashboard-dark.png">
    <img src="images/dashboard.png" width="480" alt="Boreal in monitoring mode with simulated CPU and GPU temperatures, chip power, fan speeds and thermal status on a MacBook Pro">
  </picture>
</p>

## Highlights

- **Temperature history.** Compare CPU and GPU temperatures over the last minute. See current chip power on supported Apple silicon Macs.
- **Menu bar.** Show live readings, keep just the fan icon or hide the item. The icon follows the fastest fan and pauses when hidden or when Reduce Motion is on.
- **Throttling.** <a name="is-my-mac-throttling"></a>Click the [status below the chart](docs/guide.md#is-my-mac-throttling) to see which limits macOS reports and when Boreal suspects a CPU slowdown.
- **Background monitoring.** Closing the last window frees the memory used by the window process. Monitoring continues in the menu bar.
- **Updates.** Boreal checks GitHub daily. Read the release notes, then choose whether to download the update and open the installer. You can [disable automatic checks](docs/guide.md#check-for-updates) in Settings.
- **Optional cooling.** On the M5 Pro MacBook Pro (`Mac17,9`), an experimental fan curve can start cooling earlier to reduce peak chip temperatures. Expect more fan noise under sustained load.

<a name="m5-pro-benchmark"></a>In a [three-minute M5 Pro test](docs/benchmark.md), the Mac completed **8.8% more work** with Boreal 2.20 controlling the fans than with macOS in control. CPU temperatures were similar, and both fans ran near maximum speed with Boreal.

## Get started

<a name="try-boreal"></a>Boreal requires **macOS 13 or later on Apple silicon or Intel**. Monitoring needs no administrator privileges or developer tools.

1. Download the **.dmg** and its **.sha256** file from the [latest release](https://github.com/NeverStock/Boreal/releases/latest). [Verify the checksum](SECURITY.md) before opening the image.
2. Quit any running copy of Boreal. Open the disk image and double-click **Boreal Installer**.
3. For a first install, choose **Monitoring** and click **Install Boreal**. Click **Open Boreal**, quit the installer and eject the image. macOS manages cooling by default.

**First launch.** The experimental installer and app have no Apple Developer ID signature or Apple notarization. macOS may block both. Keep Gatekeeper enabled and review [Apple’s guidance](https://support.apple.com/en-us/102445). Stop if the source is untrusted, the checksum differs or macOS reports malware or damage.

The app, installer and [user guide](docs/guide.md) are available in 16 languages. The guide covers menu bar settings, throttling indicators, updates and removal.

## Build from source

Use recent Apple Command Line Tools. From a clean checkout, run these commands as a regular user to build, check and open the universal app.

```sh
./Source/build.sh
./Source/Tests/Universal.sh
open ./Source/build/Boreal.app
```

## Compatibility

Readings depend on the [sensors available on your Mac](COMPATIBILITY.md). Fanless Macs hide the fan section. Intel Macs omit chip power.

<a name="experimental-fan-control"></a>[Experimental fan control](CONTROL.md) requires a verified `Mac17,9` running native arm64 code. Its unsigned system packages require administrator approval. The temperature setting controls fan response and cannot guarantee a temperature ceiling. Review the [testing limits](SECURITY.md#remaining-validation) before enabling it.

## Development

The [menu bar app](Source/MenuBar.swift) and [AppKit window](Source/Panel.swift) run in separate processes. The [sensor reader](Source/Survey.c) collects hardware readings. The [cooling policy](Source/Policy.swift) determines how the fans respond.

<a name="help-test-boreal"></a>See [build and test instructions](docs/build.md), [release notes](CHANGELOG.md), [contributing](CONTRIBUTING.md) and [security reporting](SECURITY.md#reporting).

## License

Boreal is free software licensed under the [GNU General Public License, version 3 only](LICENSE).
