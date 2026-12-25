# Using Boreal

**English** | [Deutsch](guide-de.md) | [Español](guide-es.md) | [Français](guide-fr.md) | [Italiano](guide-it.md) | [Polski](guide-pl.md) | [Português](guide-pt.md) | [Türkçe](guide-tr.md)<br>
[Русский](guide-ru.md) | [Українська](guide-uk.md) | [Հայերեն](guide-hy.md) | [हिन्दी](guide-hi.md) | [简体中文](guide-zh-Hans.md) | [繁體中文](guide-zh-Hant.md) | [日本語](guide-ja.md) | [한국어](guide-ko.md)

## Start monitoring

1. Download the DMG and its SHA-256 file from the [latest release](https://github.com/NeverStock/Boreal/releases/latest). [Check the image](../SECURITY.md) before opening it. This experimental build has no Developer ID or Apple notarization. Keep Gatekeeper enabled. Stop if you distrust the source, the checksum differs or macOS reports malware or damage.

   For Boreal 2.30, save both files in Downloads. Run this command in Terminal and look for `Boreal-2.30.dmg: OK`.

   ```sh
   cd ~/Downloads && shasum -a 256 -c Boreal-2.30.dmg.sha256
   ```

2. On macOS 13 or later, open the DMG and double-click **Boreal Installer**. The installer follows macOS. Use the globe to switch languages. Choose **Monitoring** → **Install Boreal** → **Open Boreal**. This installs Boreal in `~/Applications` without administrator access. macOS controls cooling. Quit the installer and eject the image.

Click the menu bar icon. The chart shows CPU and GPU temperatures over the last minute. On supported Apple silicon Macs, **SoC power** estimates current chip power in watts. It excludes the rest of the Mac and does not measure battery drain.

Fan speeds are measured in RPM. **0 RPM** means the fan is stopped. A dash means no reading is available. Fanless Macs hide this section. See [sensor coverage](../COMPATIBILITY.md#reading-the-display).

## Customize the menu bar

Click the gear or press **⌘,** to open **Settings**. Set **Language** to **System** or choose a language. Under **Menu bar**, select a display mode.

- **Icon and readings** — Show the icon and live values. You can hide chip power separately when available.
- **Icon only** — Keep the icon and hide the numbers.
- **Hide completely** — Remove the item. Reopen Boreal from Applications to see the window.

The icon follows the fastest fan even when macOS manages cooling. It stops if no sensor reports a positive speed. Animation pauses when hidden, when the display sleeps or when Reduce Motion is on. A warning takes priority if Boreal cannot confirm that macOS has resumed control.

Closing the last window releases the window process. Monitoring continues. Press **⌘Q** to quit Boreal.

## Is my Mac throttling?

Click **Throttling** below the chart to see the macOS thermal state, CPU speed and scheduling limits, and the GPU thermal limit when available.

| Status | What it means |
| --- | --- |
| **Not detected** | No current indication. Brief slowdowns or limits on one core may go unreported. |
| **Sampling…** | Boreal is establishing a baseline for comparison. |
| **Active** | macOS reports serious or critical thermal pressure affecting performance. |
| **Active (GPU)** | The GPU thermal controller reports a performance cap. |
| **CPU slowdown** | The same busy cluster repeatedly runs at lower performance states under heavy load. |
| **Likely (CPU)** | The drop coincides with elevated thermal pressure or persists at high CPU temperature. This is an estimate. |
| **CPU limit confirmed** | macOS reports a CPU speed or scheduling ceiling below 100%. Power management can also cause this. |
| **No data** | The reading is unavailable. |

On `Mac17,9`, **CPU under load** is experimental. It checks about every 4 seconds under load and every 2 seconds when hot. It pauses at low load. Green means no detection, yellow a slowdown, orange likely throttling and red a confirmed limit. System pressure and GPU caps take priority in the summary. In details, **CPU limit signal** alone does not prove a slowdown.

On a verified fan-control profile, a cool Mac can show two samples in one chart refresh about every 2 seconds. Both points are kept. Control and diagnostics continue each cycle. Rising load, warnings and control changes refresh immediately. Monitoring-only installations keep their regular cadence.

The extra CPU check runs only while the window is visible. Temperature alone never triggers the indicator. See [signal coverage](../COMPATIBILITY.md#throttling-signals).

## Experimental fan control

Only the M5 Pro MacBook Pro identified as `Mac17,9` supports **Monitoring and fan control** in native arm64 mode. This preview requires separate installation and administrator approval. Read [setup and recovery](../CONTROL.md) first. Choose **Monitoring** for regular use and compatibility reports.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="../images/panel-dark.png">
    <img src="../images/panel.png" width="480" alt="Simulated fan controls with an 85 °C threshold, early start and return to macOS at 77 °C">
  </picture>
</p>

Enable **Auto cooling** and set **Main threshold** to 75, 80 or 85 °C. With automatic return enabled, Boreal hands control back after 10 seconds at or below the return temperature. A renewed rise in load can add up to 3 seconds. With return disabled, cooling down alone does not end control. To hand back manually, turn off **Auto cooling** and check that macOS has taken over.

The switch beside **Return to macOS** enables or disables automatic handoff. Click the temperature and enter a whole number. Press **Return** or move focus to save. **Esc** cancels. Invalid input restores the previous value. At 85 °C the range is 55–84 °C in 1 °C steps. Changing the main threshold preserves the gap.

The [fan curve](../images/curve.png) uses the hotter of the CPU and GPU. With a threshold of 85 °C and a return setting of 77 °C, **Early** can start cooling at 78 °C once chip power has stayed at or above 35 W for 3 seconds.

The curve controls fan response. Factory thermal limits stay unchanged. Peak temperatures depend on workload and cooling capacity. Compare temperatures, performance and RPM in the [three-minute M5 Pro test](benchmark.md).

## Check for updates

Starting with 2.30, Boreal checks GitHub daily for stable releases while running. Disable **Check for updates daily** in Settings to opt out. Use **Check for Updates…** in Settings or right-click the menu bar icon for a manual check. On 2.29 or earlier, [download the installer](https://github.com/NeverStock/Boreal/releases/latest) manually once.

1. Review the versions, file size and notes in the language of the GitHub release. Choose **Later** to defer or **View on GitHub** for details.
2. Choose **Download**. Boreal checks DMG size and SHA-256 against GitHub metadata. A match confirms file integrity but cannot identify the publisher. Read the [security notes](../SECURITY.md#release-checks).
3. If you trust the build, click **Open Installer**. Boreal checks the image again and asks macOS to open the installer. Leave Gatekeeper enabled. Stop on malware or damage warnings.
4. For fan control, follow the [protected upgrade steps](../CONTROL.md#set-up-from-the-disk-image) first and confirm macOS controls the fans. Quit Boreal with **⌘Q** before selecting **Update Boreal**. Protected files require administrator approval. Reopen the app, quit the installer and eject the image.

## Update or remove Boreal

Keep a trusted DMG. These steps apply to **Monitoring** in `~/Applications`. For a protected installation, use the [system recovery guide](../CONTROL.md).

- Quit Boreal, [verify the new DMG](../SECURITY.md), open **Boreal Installer** and choose **Update Boreal**. The previous copy is saved at `~/Applications/.Boreal.previous`. Move it elsewhere before the next update.
- Quit Boreal and choose **Actions** → **Roll back update** in the installer. Your current app becomes the backup.
- Disable **Open at login**, quit Boreal and choose **Actions** → **Remove Boreal…**. Preferences and backups are retained.

## Share a compatibility report

Choose [Issues → New issue → Mac compatibility report](https://github.com/NeverStock/Boreal/issues/new?template=01-mac-compatibility.yml). Reports from fanless Macs and Intel Macs are especially helpful. Follow the [reporting guide](../COMPATIBILITY.md#share-a-result) and leave out serial numbers, usernames and other private data.

[Back to Boreal](../README.md) | [Release notes](../CHANGELOG.md) | [Security reporting](../SECURITY.md#reporting)
