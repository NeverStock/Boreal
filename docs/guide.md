# Using Boreal

## Start monitoring

Follow the [installation steps](../README.md#get-started) and choose **Monitoring**. The installer uses your system language. Click the globe to choose another language. The app installs in `~/Applications` and macOS continues to control the fans.

Click the menu bar icon to open Boreal. The chart shows the last minute of CPU and GPU temperatures. The fan indicators show measured speeds in RPM. On supported Apple silicon Macs, **SoC power** estimates current chip power in watts. This does not measure battery drain or the power of the entire Mac.

A reading of **0 RPM** means the sensor reports a stopped fan. A dash means the value is unavailable. Fanless Macs hide the fan section. See [sensor coverage](../COMPATIBILITY.md#reading-the-display) for model differences.

## Customize the menu bar

Click the gear or press **⌘,** to open Settings. Under **Menu bar**, choose one of three options.

- **Icon and readings** shows the icon and live values. You can turn off chip power separately when available.
- **Icon only** keeps the icon and hides the numbers.
- **Hide completely** removes the item. Reopen Boreal from Applications to see the window again.

The fan icon follows the fastest measured fan, even when macOS controls cooling. Open the window for exact RPM. The animation stops if no fan reports a positive speed. It pauses when the icon is hidden, the display sleeps or Reduce Motion is enabled. A warning takes priority if Boreal cannot confirm that macOS has resumed fan control.

Close the window to keep monitoring. Closing the last window releases the window process. To quit Boreal, press **⌘Q**.

## Is my Mac throttling?

Click **Throttling** below the chart. The details show the macOS thermal state, CPU speed and scheduling limits, and the GPU thermal limit when available.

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

The indicator uses the existing refresh cycle while the window is visible. Temperature alone never triggers it. See [signal coverage](../COMPATIBILITY.md#throttling-signals).

## Experimental fan control

Fan control is a developer preview for the M5 Pro MacBook Pro identified as `Mac17,9`. It requires a separate installation with administrator privileges. Read the [setup and recovery guide](../CONTROL.md) before testing it. Choose **Monitoring** for normal use or when reporting compatibility.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="../images/panel-dark.png">
    <img src="../images/panel.png" width="480" alt="Simulated fan control panel with an 85 °C threshold, early start and automatic return to macOS at 77 °C">
  </picture>
</p>

To adjust **Return to macOS**, click the temperature and type a whole number. Press **Return** or move focus to save. **Esc** cancels the edit. An invalid entry restores the previous value. With the main threshold at 85 °C, you can choose 55–84 °C in 1 °C steps. Changing the main threshold preserves the difference between the two temperatures. The switch enables or disables automatic return.

The [fan curve](../images/curve.png) uses the hotter of the CPU and GPU readings. For example, with an 85 °C threshold and a 77 °C return setting, **Early** can start cooling at 78 °C once SoC power has stayed at or above 35 W for three seconds.

These settings determine when and how fast the fans spin. Boreal leaves the chip’s factory thermal limits unchanged. Actual peak temperatures depend on the workload and available cooling capacity.

See the [three-minute M5 Pro test](benchmark.md) for temperatures, performance and fan speeds with each controller.

## Check for updates

Starting with version 2.30, Boreal checks GitHub for a newer stable release once a day while the app is running. To turn off automatic checks, open Settings and switch off **Check for updates daily**. You can still click **Check for Updates…** in Settings or right-click the menu bar icon and choose the same command. If you are on 2.29 or earlier, [download the latest installer](https://github.com/NeverStock/Boreal/releases/latest) manually once.

1. Review the versions, notes and file size. Notes use the language of the GitHub release. Choose **Later** to dismiss the offer or **View on GitHub** to inspect the release.
2. Choose **Download**. Boreal compares the DMG size and SHA-256 with GitHub’s release metadata. This checks file integrity but cannot authenticate the publisher. Read the [security notes](../SECURITY.md#release-checks) first.
3. If you trust the build, click **Open Installer**. Boreal checks the image again and asks macOS to open the installer. If macOS blocks it, keep Gatekeeper enabled. Stop if there is a warning about malware or damage.
4. For fan control, first follow the [protected update instructions](../CONTROL.md#set-up-from-the-disk-image) and confirm that macOS controls the fans. Quit Boreal with **⌘Q** before selecting **Update Boreal** in the installer. Administrator approval is required for protected files. Open the updated app, quit the installer and eject the disk.

## Update or remove Boreal

Keep a trusted copy of the disk image. These instructions apply to **Monitoring** installed in `~/Applications`. For a protected installation with fan control, follow the [system update and recovery steps](../CONTROL.md) instead.

- **Update.** Quit Boreal with **⌘Q**. [Check the new disk image](../SECURITY.md) and open **Boreal Installer**. Choose **Update Boreal**. The previous app is saved at `~/Applications/.Boreal.previous`. Move that backup out of the folder before another update.
- **Restore the previous version.** Quit Boreal. In the installer, choose **Actions → Roll back update**. The current app becomes the backup.
- **Remove.** Turn off launch at login, quit Boreal and choose **Actions → Remove Boreal…** in the installer. Preferences and backups are retained.

## Share a compatibility report

Choose **Issues → New issue → Mac compatibility report**. Reports from fanless Macs and Intel Macs are especially useful. Follow the [reporting guide](../COMPATIBILITY.md#share-a-result) to keep personal information out of the report.

[Back to Boreal](../README.md) | [Release notes](../CHANGELOG.md) | [Security reporting](../SECURITY.md#reporting)
