# Switch-Selectable PWM Generator

![Language](https://img.shields.io/badge/language-Verilog-blue)
![FPGA](https://img.shields.io/badge/FPGA-Artix--7-orange)
![Tool](https://img.shields.io/badge/Vivado-2025.2-green)

A compact, parameterized Pulse Width Modulation (PWM) generator written in Verilog for the Xilinx Artix-7 FPGA. Four switches select one of 16 combinations of output frequency and duty cycle.

## Contents

- [Background](#background)
- [Features](#features)
- [Architecture](#architecture)
- [Ports](#ports)
- [Switch settings](#switch-settings)
- [Design walkthrough](#design-walkthrough)
- [Parameters](#parameters)
- [Pin assignments](#pin-assignments)
- [Repository contents](#repository-contents)
- [Getting started](#getting-started)
- [Verification](#verification)
- [Simulation results](#simulation-results)
- [Hardware results](#hardware-results)
- [Limitations](#limitations-and-future-work)

## Background

PWM represents a variable level using a digital signal that switches between low and high. Two properties describe it:

- **Frequency** is how many times the pattern repeats each second.
- **Duty cycle** is the share of each period for which the signal is high.

The average voltage of the output is proportional to the duty cycle, which is why PWM is widely used for LED dimming, motor speed control and power conversion.

```text
        |<------------- one period ------------->|
 25%    ##########______________________________
 50%    ####################____________________
 75%    ##############################__________
100%    ########################################
        # = high    _ = low
```

## Features

- Output frequencies of 500 Hz, 1 kHz, 2 kHz and 5 kHz
- Duty cycles of 25%, 50%, 75% and 100%
- Parameterized clock and output frequencies
- Synchronous, active-high reset
- Testbench with scaled-down parameters for short simulations

## Architecture

```mermaid
flowchart LR
    SWF["sw[1:0]"] --> FS["Frequency select"]
    SWD["sw[3:2]"] --> DS["Duty select"]
    FS -- period_count --> DS
    FS -- period_count --> CNT["32-bit counter"]
    CLK["clk"] --> CNT
    RST["rst"] --> CNT
    CNT -- counter --> CMP["Comparator: counter < high_count"]
    DS -- high_count --> CMP
    CMP --> OUT["pwm_out"]
```

## Ports

| Port      | Direction | Width | Description |
|-----------|-----------|-------|-------------|
| `clk`     | input     | 1     | System clock (50 MHz by default) |
| `rst`     | input     | 1     | Synchronous reset, active high |
| `sw`      | input     | 4     | `sw[1:0]` selects frequency, `sw[3:2]` selects duty cycle |
| `pwm_out` | output    | 1     | PWM signal |

## Switch settings

| `sw[1:0]` | Frequency | Period | Clock cycles at 50 MHz |
|-----------|-----------|--------|------------------------|
| `00`      | 500 Hz    | 2 ms   | 100,000 |
| `01`      | 1 kHz     | 1 ms   | 50,000 |
| `10`      | 2 kHz     | 0.5 ms | 25,000 |
| `11`      | 5 kHz     | 0.2 ms | 10,000 |

| `sw[3:2]` | Duty cycle |
|-----------|------------|
| `00`      | 25% |
| `01`      | 50% |
| `10`      | 75% |
| `11`      | 100% |

For example, `sw = 4'b0110` gives a 2 kHz signal at 50% duty.

## Design walkthrough

The module has four blocks.

### 1. Frequency selection (combinational)

`sw[1:0]` picks the number of clock cycles in one PWM period:

```verilog
period_count = CLK_FREQ / FREQ_x;
```

At 50 MHz each clock cycle lasts 20 ns, so a 1 kHz output needs 50,000 cycles. The divisions use constants, so each result is fixed at build time and the switches only choose between them.

### 2. Duty cycle selection (combinational)

`sw[3:2]` sets how many of those cycles are high:

| `sw[3:2]` | `high_count` |
|-----------|--------------|
| `00` | `period_count / 4` |
| `01` | `period_count / 2` |
| `10` | `(period_count * 3) / 4` |
| `11` | `period_count` |

### 3. Period counter (sequential)

On each rising clock edge the counter:

1. Clears to 0 if `rst` is high.
2. Otherwise wraps to 0 if it has reached `period_count - 1`.
3. Otherwise increments by 1.

The wrap test uses `>=` rather than `==`. If you switch to a shorter period while the counter is already past the new limit, it wraps on the next edge instead of running on.

### 4. Output comparator (combinational)

```verilog
assign pwm_out = (counter < high_count);
```

The output is high from count 0 up to `high_count - 1`, then low for the rest of the period. At 100% duty, `high_count` equals `period_count`, so the output stays high in steady operation.

### Worked example

For `sw = 4'b1001`:

- `sw[1:0] = 01` selects 1 kHz, so `period_count = 50,000`.
- `sw[3:2] = 10` selects 75%, so `high_count = 37,500`.
- The output is high for 0.75 ms and low for 0.25 ms in every 1 ms period.

## Parameters

| Parameter  | Default    | Description |
|------------|------------|-------------|
| `CLK_FREQ` | 50,000,000 | Input clock frequency in Hz |
| `FREQ_0`   | 500        | Output frequency for `sw[1:0] = 00` |
| `FREQ_1`   | 1000       | Output frequency for `sw[1:0] = 01` |
| `FREQ_2`   | 2000       | Output frequency for `sw[1:0] = 10` |
| `FREQ_3`   | 5000       | Output frequency for `sw[1:0] = 11` |

The achieved frequency is `CLK_FREQ / floor(CLK_FREQ / FREQ_x)`, so it differs slightly from the target when the division isn't exact. Keep `period_count` at 4 or more so that all duty settings work, and make it a multiple of 4 for exact duty cycles.

To override the defaults:

```verilog
pwm_generator #(
    .CLK_FREQ(100_000_000),   // 100 MHz board clock
    .FREQ_0(1_000)
) u_pwm (
    .clk(clk),
    .rst(rst),
    .sw(sw),
    .pwm_out(pwm_out)
);
```

If you change the clock frequency, also update `create_clock` in the constraints file.

## Pin assignments

Target part: `xc7a35tftg256-1`. All I/O uses LVCMOS33.

| Signal    | Pin | Connection |
|-----------|-----|------------|
| `clk`     | N11 | 50 MHz clock |
| `rst`     | K13 | Push button PB0 (internal pull-down) |
| `sw[0]`   | L5  | SW0 |
| `sw[1]`   | L4  | SW1 |
| `sw[2]`   | M4  | SW2 |
| `sw[3]`   | M2  | SW3 |
| `pwm_out` | M16 | Expansion connector pin 5 |

The constraints also define a 20 ns (50 MHz) clock for timing analysis. Check the pins against your board's schematic before programming.

## Repository contents

| File | Description |
|------|-------------|
| `pwm_generator.v`    | Design source |
| `pwm_generator_tb.v` | Testbench |
| `pwm_generator.xdc`  | Pin and clock constraints |
| `pwm_generator.dcp`  | Vivado 2025.2 design checkpoint |

## Getting started

### Simulate

1. Create a Vivado project for `xc7a35tftg256-1`.
2. Add `pwm_generator.v` as a design source and `pwm_generator_tb.v` as a simulation source.
3. Run behavioral simulation, then enter `run all` in the Tcl console so the testbench finishes.

With [Icarus Verilog](https://github.com/steveicarus/iverilog):

```bash
iverilog -o pwm_sim pwm_generator.v pwm_generator_tb.v
vvp pwm_sim
```

The testbench uses `CLK_FREQ = 1000` with output frequencies of 10, 20, 25 and 40 Hz, giving periods of 100, 50, 40 and 25 clock cycles. It runs these four cases:

| `sw`   | Period (cycles) | Duty cycle |
|--------|-----------------|------------|
| `0000` | 100 | 25% |
| `0101` | 50  | 50% |
| `1010` | 40  | 75% |
| `1111` | 25  | 100% |

Each case starts with a reset, then runs for a little over two PWM periods. The testbench finishes at 5,315 ns. It is not self-checking, so inspect the waveform or the `$monitor` output. The listed frequencies are nominal: the simulated clock period is 10 ns, so compare timing in clock cycles.

### Program the FPGA

1. Add `pwm_generator.xdc` as a constraints file.
2. Run synthesis, implementation and bitstream generation.
3. Program the board using Hardware Manager.
4. Observe `pwm_out` with an oscilloscope or logic analyzer.

## Verification

The design was simulated in Icarus Verilog with the default parameters. All 16 switch settings produced the expected period length and number of high cycles, and the supplied testbench ran to completion. These are behavioral results and do not cover timing. Hardware measurements are shown below.

## Simulation results

The testbench (`pwm_generator_tb.v`) applies four switch settings one after another, with a reset before each.

![Vivado behavioral simulation of the PWM generator](images/simulation_waveform.png)

The waveform shows `clk`, `rst`, `sw[3:0]` and `pwm_out` for the four testbench cases. `sw` is shown in hexadecimal.

| `sw` | Binary | Period | High time | Duty cycle |
|------|--------|--------|-----------|------------|
| `0`  | `0000` | 1,000 ns | 250 ns | 25% |
| `5`  | `0101` | 500 ns | 250 ns | 50% |
| `a`  | `1010` | 400 ns | 300 ns | 75% |
| `f`  | `1111` | 250 ns | 250 ns | 100% |

- **Frequency:** the pulses repeat faster as `sw[1:0]` increases.
- **Duty cycle:** the high share of each period grows with `sw[3:2]`, until the output stays high at `f`.
- **Reset:** each `rst` pulse restarts the counter, so some pulses next to a reset look longer than the values above.
- **Start-up:** `pwm_out` is unknown (red) until the first reset initializes the counter.

## Hardware results

The output on `pwm_out` was measured with a Keysight EDUX1052G oscilloscope. All captures use 1 V/div and 1 ms/div.

### 500 Hz, 25% duty (`sw = 0000`)

![500 Hz PWM on the oscilloscope](images/scope_500hz.png)

The measured frequency is **500.00 Hz** with 3.34 V peak-to-peak. Each period spans two divisions (2 ms), and the output is high for about half a division (0.5 ms).

### 1 kHz, 25% duty (`sw = 0001`)

![1 kHz PWM on the oscilloscope](images/scope_1khz.png)

The measured frequency is **1.0000 kHz** with 3.34 V peak-to-peak. The period is one division (1 ms), and the output is high for about a quarter of it (0.25 ms).

The measured voltage is consistent with the LVCMOS33 (3.3 V) I/O standard.

## Limitations and future work

| Current behaviour | Possible improvement |
|-------------------|----------------------|
| `pwm_out` stays high while reset is held, because the counter is 0 | Gate the output with `rst` |
| `rst` and switch inputs are not synchronized or debounced | Add two-flip-flop synchronizers and debouncing |
| Changing switches mid-period can produce an irregular cycle | Load new settings only when the counter wraps |
| Combinational output can glitch | Register `pwm_out` |
| Four fixed duty cycle steps | Accept a wider duty cycle input |
| Testbench needs manual inspection | Add automatic pass/fail checks |
