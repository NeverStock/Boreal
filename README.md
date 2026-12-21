<p align="center">
  <img src="images/banner.jpg" width="100%" alt="Boreal — Cooling and monitoring for Mac">
</p>

<p align="center">
  <a href="#try-boreal">Download DMG</a> &nbsp; / &nbsp;
  <a href="#build-from-source">Build from source</a> &nbsp; / &nbsp;
  <a href="#m5-pro-benchmark">M5 Pro benchmark</a> &nbsp; / &nbsp;
  <a href="COMPATIBILITY.md">Mac compatibility</a> &nbsp; / &nbsp;
  <a href="CHANGELOG.md">Release notes</a> &nbsp; / &nbsp;
  <a href="Source/README.md">Русский</a>
</p>

**Boreal** is a free, open-source macOS menu bar app for tracking CPU and GPU temperatures, fan speeds, chip power and signs of throttling. Its native AppKit window shows the last minute of readings. Close it to release the window process and keep monitoring in the background.

**Monitoring works without administrator privileges.** macOS controls the fans by default. Sensor availability varies by Mac.

**Experimental fan control** is limited to the MacBook Pro M5 Pro with model identifier `Mac17,9`. An adjustable fan curve lets you start cooling earlier to help lower peak SoC temperatures during long builds, renders and games. Expect more fan noise under sustained load. The temperature setting cannot guarantee a ceiling.

**2.28 pre-release** &nbsp; / &nbsp; macOS 13+ &nbsp; / &nbsp; Apple silicon and Intel &nbsp; / &nbsp; [GPL-3.0-only](LICENSE)

<p align="center">
  <img src="images/monitoring.png" width="54%" alt="Monitoring on a simulated Mac mini with one fan, two temperature traces and an SoC power reading">
  &nbsp;
  <img src="images/panel.png" width="41%" alt="Optional cooling settings on a simulated two-fan MacBook Pro">
</p>

*Simulated readings. The left window shows standard monitoring. The right window shows experimental fan control, available after separate setup on the verified model.*

## Try Boreal

**[Download Boreal 2.28 for Mac (experimental DMG)](https://github.com/NeverStock/Boreal/releases/download/v2.28/Boreal-2.28.dmg)** &nbsp; / &nbsp; [SHA-256](https://github.com/NeverStock/Boreal/releases/download/v2.28/Boreal-2.28.dmg.sha256) &nbsp; / &nbsp; [Release notes](https://github.com/NeverStock/Boreal/releases/tag/v2.28)

The installer includes the app for Apple silicon and Intel. No Xcode, developer tools or compilation are required.

> **Before opening the DMG**<br>
> This experimental build has no Developer ID signature or Apple notarization. macOS may block the installer or Boreal. Only proceed if you trust the source and can verify the download. See [Apple’s guidance](https://support.apple.com/en-us/102445) for app-specific approval. Keep Gatekeeper enabled. Stop if the checksum differs or macOS reports damage or malware.

1. Quit any running copy of Boreal with **⌘Q**. Open the DMG and double-click **Boreal Installer**.
2. For a first installation, select **Monitoring** and click **Install Boreal**. This installs the app in `~/Applications` without a privileged service. macOS manages cooling.
3. Click **Open Boreal**, quit the installer and eject the disk. Keep the DMG for updates, rollback and removal.

The optional [fan control installation](CONTROL.md) is for testing on the verified model only. It uses unsigned system packages and requires administrator approval. Read the [security and testing limits](SECURITY.md) before considering it.

## Build from source

For a local build, use macOS 13 or later with recent Apple Command Line Tools. The [v2.28 source archive](https://github.com/NeverStock/Boreal/releases/download/v2.28/Boreal-2.28-GitHub.zip) corresponds to the experimental DMG.

Download the source from **Code → Download ZIP** or clone the repository. Extract the archive, review the code and quit any running copy of Boreal. In Terminal, go to the project folder containing this README and run these commands as your regular user.

```sh
./Source/build.sh
./Source/Tests/Universal.sh
open ./Source/build/Boreal.app
```

This builds and checks the universal app locally. It leaves fan control with macOS and requires no administrator access. Close the window to keep monitoring or press **⌘Q** to quit. If you hide the menu item, reopen the same app to bring the window back.

<details>
<summary>Build the installer for local testing</summary>

Run `./make-installer.sh` from a clean checkout in a logged-in desktop session. The disk image and its SHA-256 checksum appear in `build/`. Open the image, launch **Boreal Installer**, choose **Monitoring**, then **Install Boreal**. The globe menu changes the installer language. This optional build also runs the installer tests.

The user installation goes to `~/Applications`. Keep the image for updates, rollback and removal. A user update preserves the previous app at `~/Applications/.Boreal.previous`. Move that backup elsewhere before another update. Quit the app before using **Actions** in the installer. Settings and backups are retained.

The build uses local ad hoc signatures. It has no Developer ID signature or Apple notarization. Leave macOS protections enabled. See [security and testing limits](SECURITY.md).

</details>

## What works on my Mac?

| Feature | Availability |
| --- | --- |
| Monitoring | Runs as a regular user. The window adapts to available sensors and hides the fan section on fanless Macs. The menu bar can show numbers, just the icon or nothing. |
| Temperature history | Missing samples leave gaps. If both temperatures are unavailable, the menu bar can show CPU usage. |
| SoC power | Estimated chip power in watts on supported Apple silicon Macs. Intel Macs omit this value. |
| Fan control | Experimental on a MacBook Pro M5 Pro identified as `Mac17,9`, running natively on arm64. Requires separate system setup and live checks. |

The app and installer each support **16 languages**. Both follow the macOS language order by default. You can override each choice independently.

To find your model identifier, open **System Information → Hardware**. See the [compatibility matrix](COMPATIBILITY.md) for hardware tests, simulations and known gaps.

## Is my Mac throttling?

Click **Throttling** below the chart in either mode. The details show the macOS thermal state, CPU speed and scheduling limits, and the GPU thermal limit when available.

| Status | What it means |
| --- | --- |
| **Not detected** | No current indication from the available sources. A short slowdown or a limit on one core can go unreported. |
| **Active** | macOS reports serious or critical thermal pressure affecting system performance. |
| **Active (GPU)** | The graphics thermal controller reports a performance cap. |
| **CPU slowdown** | The same busy cluster repeatedly runs at lower performance states under heavy load. |
| **Likely (CPU)** | A drop coincides with elevated system pressure or persists at a high CPU temperature. This is an estimate. |
| **CPU limit confirmed** | macOS reports a CPU speed or scheduling ceiling below 100%. Power management can also cause this. |
| **No data** | The reading is unavailable. |

On `Mac17,9`, **CPU under load** is experimental. The additional check runs about every four seconds under load and every two seconds when hot. It pauses at low load. The CPU indicator uses green for no detection, yellow for a slowdown, orange for likely throttling and red for a confirmed CPU limit. System pressure and GPU caps take priority in the summary. Open the details to see the CPU reading and any repeated counter signal without a measured drop.

On a verified fan-control profile, Boreal can show two cool readings in a single refresh roughly every two seconds. Both points appear on the chart. Fan control and diagnostics continue on each sensor cycle. Rising load, warnings and control transitions bypass batching. Monitoring-only installations keep the regular cadence.

The indicator uses the existing refresh cycle while the window is visible. Temperature alone never triggers it. See [signal coverage](COMPATIBILITY.md#throttling-signals).

## Experimental fan control

Use the gear in the window toolbar or press **⌘,** to open Settings. Boreal follows the Mac’s appearance by default. The fan symbols follow the measured speed and stay still when Reduce Motion is enabled.

To adjust **Return to macOS**, click the temperature and type a whole number. Press **Return** or move focus to save. **Esc** cancels the edit. An invalid entry restores the previous value. With the main threshold at 85 °C, you can choose 55–84 °C in 1 °C steps. Changing the main threshold preserves the difference between the two temperatures. The switch enables or disables automatic return.

The [fan curve](images/curve.png) uses the hotter of the CPU and GPU readings. For example, with an 85 °C threshold and a 77 °C return setting, **Early** can start cooling at 78 °C once SoC power has stayed at or above 35 W for three seconds.

These settings determine when and how fast the fans spin. Boreal leaves the chip’s factory thermal limits unchanged. Actual peak temperatures depend on the workload and available cooling capacity.

The system installation and recovery flow still needs end-to-end testing on a dedicated Mac. Read [setup and recovery](CONTROL.md) before testing. For ordinary use and compatibility reports, choose **Monitoring**.

## M5 Pro benchmark

On one MacBook Pro with an M5 Pro (`Mac17,9`), a 15-thread CPU benchmark completed **8.8% more work in three minutes** with Boreal 2.20 controlling the fans than with macOS in control. Both runs used battery power on macOS 27.2.1. Boreal’s fan curve was set to 85 °C.

| Measurement | macOS | Boreal 2.20 |
| --- | ---: | ---: |
| CPU slowdown in the final 15 seconds | 11.4% | **1.2%** |
| Peak CPU temperature | 102.6 °C | 101.2 °C |
| Mean CPU temperature over three minutes | 99.7 °C | 98.4 °C |
| Mean CPU temperature in the final minute | 98.3 °C | 99.0 °C |
| Mean GPU temperature in the final minute | 76.4 °C | 68.0 °C |
| Mean SoC power in the final minute | 37.4 W | 49.4 W |
| Mean fan speed in the final minute, left / right | 4,951 / 5,347 RPM | 7,826 / 7,826 RPM |

**After warm-up, the CPU sustained higher performance at a similar temperature.** Both fans ran near maximum speed with Boreal. The 85 °C setting controls the fan curve. CPU temperature exceeded 90 °C in both runs.

<details>
<summary>How to interpret the results</summary>

The benchmark counted identical blocks of vector calculations over the same elapsed time. To measure slowdown, we compared the median blocks completed per CPU-second in the final 15 seconds with each run’s own baseline at seconds 6–15 after launch. This measures work per unit of CPU time. The 8.8% figure measures total work across all threads.

The CPU started cooler with Boreal (40.6 °C) than with macOS (53.1 °C), which could affect peak and average temperatures. In the final minute, the benchmark completed 12.7% more work with Boreal. SoC power covers the chip alone. The test did not measure noise in decibels or isolate the effect on battery life. Results may vary with the Mac, workload and starting conditions.

</details>

## Help test Boreal

Open **Issues → New issue → Mac compatibility report** to share which readings appear. Reports from fanless Macs and Intel Macs are especially useful. Use [the reporting guide](COMPATIBILITY.md) to keep personal information out of the report.

See [Contributing](CONTRIBUTING.md) for tests, translations and pull requests. Report suspected vulnerabilities [privately](SECURITY.md).

## License

Boreal is free software under the [GNU General Public License, version 3 only](LICENSE). The license covers the code, installer, interface resources and project images. When distributing binaries, provide the matching source under the license. The software comes without warranty to the extent permitted by applicable law.
