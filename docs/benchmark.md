# M5 Pro benchmark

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

## How to interpret the results

The benchmark counted identical blocks of vector calculations over the same elapsed time. To measure slowdown, we compared the median blocks completed per CPU-second in the final 15 seconds with each run’s own baseline at seconds 6–15 after launch. This measures work per unit of CPU time. The 8.8% figure measures total work across all threads.

The CPU started cooler with Boreal (40.6 °C) than with macOS (53.1 °C), which could affect peak and average temperatures. In the final minute, the benchmark completed 12.7% more work with Boreal. SoC power covers the chip alone. The test did not measure noise in decibels or isolate the effect on battery life. Results may vary with the Mac, workload and starting conditions.

[Back to Boreal](../README.md) | [Fan control requirements](../CONTROL.md)
