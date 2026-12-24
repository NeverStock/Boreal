# Mac compatibility

[Back to Boreal](README.md) / [How to contribute](CONTRIBUTING.md)

Boreal targets macOS 13 or later for monitoring. The app adapts to what each Mac reports. A working build, a readable temperature and permission to change fan speeds are three separate checks.

## Evidence for version 2.30

| Hardware | Monitoring evidence | Fan control |
| --- | --- | --- |
| MacBook Pro M5 Pro, `Mac17,9` | One physical Mac tested with native arm64 code | Experimental. Requires a protected installation, macOS approval and checks on both fans. |
| Other Apple silicon models | Sensor and layout simulations. More hardware reports needed. | Unavailable |
| Intel, including systems with discrete graphics | Intel data formats tested with fixtures. x86_64 code exercised through Rosetta. Physical Intel reports needed. | Unavailable |

The privileged installer still needs full testing on a dedicated Mac. Virtual machines and translated processes can test software behavior without validating the physical sensors. A report never unlocks fan control automatically.

## Reading the display

- The fan section is hidden on fanless models. A single fan has a centered indicator. Larger configurations use a grid with up to six indicators per page. Simulations cover zero through sixteen fans.
- In the menu bar, the icon follows the fastest valid fan reading. It stops when no fan reports a positive speed. Open the window to distinguish stopped fans from missing readings.
- **0 RPM** means the sensor reported a stopped fan. A dash indicates an unavailable value. Missing temperature samples leave gaps in the graph.
- CPU and GPU labels refer to the sensors macOS makes available. Nearby sensors can differ from the temperature inside the chip. The sensor interface is undocumented and can change with system updates.
- On supported Apple silicon systems, watts represent estimated chip power at that moment. This value differs from rated TDP, whole-system power and battery drain. Intel builds omit SoC power.

## Throttling signals

- System thermal pressure comes from macOS. [Serious](https://developer.apple.com/documentation/foundation/processinfo/thermalstate-swift.enum/serious) and [critical](https://developer.apple.com/documentation/foundation/processinfo/thermalstate-swift.enum/critical) indicate an impact on performance. Nominal and fair states do not establish a slowdown.
- [CPU power status](https://developer.apple.com/documentation/iokit/1557079-iopmcopycpupowerstatus) can include ceilings on speed and scheduled time. Each percentage is the allowed fraction of the maximum. A value of 80% is a ceiling, not a measurement of lost performance. The Mac17,9 test machine did not expose these values.
- On native Apple silicon, Boreal checks the current state of the optional IOReport channel `CLTM-induced GPU Performance States`. An explicit `NO_CLTM` indicates no reported thermal cap. A numbered P-state on a channel with that sentinel indicates a cap. Missing channels, unrecognized states and `OFF` remain unknown. This undocumented channel can change across OS versions.
- On the physical test Mac, the system reported nominal pressure and the GPU reported `NO_CLTM`. Active limits and recovery were tested with simulated data. These readings cannot establish actual per-core frequencies or exclude brief slowdowns between samples.

### Experimental CPU evidence on Mac17,9

The native arm64 client reads two undocumented IOReport subgroups in a single subscription. The tested layout has 27 trigger counters in `SoC Stats / Events` and 15 cores in `CPU Stats / CPU Core Performance States`. A missing or changed layout leaves this source unavailable. Other models keep the standard macOS indicators.

- While the panel is visible, enter at 30% overall CPU load and stop below 20%. Reuse the sensor cycle with a minimum of four seconds between samples, or two seconds from 75 °C or elevated system pressure. The first sample establishes a baseline. Hiding stops reads and clears the status. Closing, sleep and session changes also discard the reference.
- If another window obscures the panel for at most three seconds, only the reference ranks of clusters previously marked likely can be reused. The last qualifying measurement must be at most ten seconds old at the first new sample, CPU temperature at least 90 °C, load at least 75% and Low Power Mode off. All counter intervals and warning streaks restart. Sampling is neutral until fresh evidence is evaluated.
- Compare cumulative ACT and INACT times. Instantaneous trigger flags were unreliable on the test Mac. Discard resets, discontinuities and gaps over eight seconds. Overlapping trigger times are never added together.
- A trigger active for at least 1% of two consecutive intervals on the same cluster with at least 50% activity is shown in details when no slowdown is established. Its cause may be unrelated to heat.
- **CPU slowdown** requires at least 75% system load and 85% activity on the same cluster. The reference is the highest stable pair of nominal samples (lower rank of the pair, distance below 0.05, no significant trigger). Two consecutive intervals at least 0.12 below that reference turn the indicator yellow. It clears below a 0.08 drop. Ranks are normalized ordinal P-states. They cannot establish actual clock frequency or percentage speed loss.
- **Likely (CPU)** turns orange after two consecutive drops of at least 0.12 with elevated system pressure and CPU temperature at least 75 °C. It can also turn orange after five consecutive drops of at least 0.20 at 95 °C or higher, even when system pressure remains nominal. This second path holds while the drop stays at least 0.15 and the CPU stays at or above 90 °C. These experimental cutoffs apply only to this profile. They do not define hardware safety limits.
- Low Power Mode, insufficient load or activity, broken samples and session changes invalidate the comparison. **CPU limit confirmed** requires a direct speed or scheduling ceiling below 100% from macOS. The cause can include power management. GPU and system pressure readings remain separate.
- Short events and throttling already present at window opening can be missed. Changes in workload can affect state levels. A physical test can measure warning time against a reference workload without establishing the exact cause or onset of thermal throttling. The estimate never drives fan speed.

## Share a result

1. Use **Monitoring** during normal work. Leave fan control with macOS. No stress test, administrator access or service installation is needed.
2. In **System Information → Hardware**, copy only the model identifier, for example `Mac17,9`. Include the chip or CPU and GPU, macOS version, and Boreal version or commit.
3. Open **Issues → New issue → Mac compatibility report**. Tell us which readings appear, how many fans are shown and whether any values seem wrong. If you already observed sleep and wake, include the result.

Working configurations are useful too. The [form](.github/ISSUE_TEMPLATE/01-mac-compatibility.yml) also serves as a checklist when you are offline.

Issues are public. Omit serial numbers, hardware UUIDs, usernames, file paths and full system reports. Crop or redact screenshots. Follow the [private reporting instructions](SECURITY.md) for suspected vulnerabilities.
