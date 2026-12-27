# Multi-Clock Domain Design (Clock Divider & Glitch-Free Clock Mux)

A minimal Verilog RTL design and Verilator simulation demonstrating a clock divider (`clk_divider`) and a break-before-make clock multiplexer (`clk_mux`) switching between a fast (100 MHz) and slow (50 MHz) clock source.

## Simulation Waveform

![Simulation waveform in GTKWave](waveform.png)

## Repository Structure

```text
multi_clock/
├── clk_divider.v     # Ripple/counter-based clock divider RTL
├── clk_mux.v         # Negative-edge enabled 2:1 clock multiplexer RTL
├── multi_clk_tb.v    # Testbench generating clk_fast (10 ns) and clk_slow (20 ns)
├── run.sh            # Verilator compile, simulate, and GTKWave launch script
├── waveform.png      # Captured GTKWave simulation waveform
├── .gitignore        # Excludes obj_dir/ and generated waveform/build artifacts
└── README.md
```

## Architecture

```mermaid
flowchart LR
    clk_fast["clk_fast (10 ns / 100 MHz)"] --> clk_div["clk_divider (clk_div)"]
    clk_fast --> u_mux["clk_mux (u_mux)"]
    clk_slow["clk_slow (20 ns / 50 MHz)"] --> u_mux
    rst["rst (active-high)"] --> clk_div
    rst --> inv["~rst (rst_n)"] --> u_mux
    sel["sel"] --> u_mux
    clk_div --> clk_div4["clk_div4 (80 ns / 12.5 MHz)"]
    u_mux --> muxed_clk["muxed_clk"]
```

## Modules

### `clk_divider.v`
Generates a divided-down clock from `clk_in` using a 2-bit counter with asynchronous active-high reset (`rst`).

| Port | Direction | Description |
| :--- | :--- | :--- |
| `clk_in` | Input | Input clock (`clk_fast`, 10 ns period in testbench) |
| `rst` | Input | Asynchronous active-high reset |
| `clk_out` | Output (`reg`) | Divided clock output (toggles when `counter == 2'b11`) |

> **Note:** Because `clk_out` toggles every 4 rising edges of `clk_in` (when the 2-bit counter wraps from `2'b11` to `2'b00`), the full output period is **8 × `clk_in` period** (80 ns / 12.5 MHz from 100 MHz) — i.e., **divide-by-8** behavior, even though the comment and testbench wire name (`clk_div4`) say divide-by-4. For divide-by-4, toggle when `counter == 2'b01` (or use a 1-bit toggle counter).

### `clk_mux.v`
Selects between `clk0` and `clk1` using two mutually exclusive, negative-edge-triggered enable flip-flops (`en0`, `en1`) to avoid glitches during clock switching.

| Port | Direction | Description |
| :--- | :--- | :--- |
| `clk0` | Input | Clock source 0 (`clk_fast`, 10 ns period in testbench) |
| `clk1` | Input | Clock source 1 (`clk_slow`, 20 ns period in testbench) |
| `sel` | Input | Clock select (`0` → `clk0`, `1` → `clk1`) |
| `rst_n` | Input | Asynchronous active-low reset (`en0 <= 1'b1`, `en1 <= 1'b0`) |
| `clk_out` | Output | Selected clock: `(clk0 & en0) | (clk1 & en1)` |

Switchover logic:
- `en0` updates on `negedge clk0`: `en0 <= ~sel & ~en1`
- `en1` updates on `negedge clk1`: `en1 <= sel & ~en0`

### `multi_clk_tb.v`
Generates two clocks (`clk_fast`: 10 ns period, `clk_slow`: 20 ns period), instantiates both modules, dumps all signals to `multi_clk.vcd`, and drives reset and select transitions over a 235 ns simulation.

## Prerequisites

- [Verilator](https://verilator.org/) (tested with `Verilator 5.038`)
- `make` and a C++ compiler (`g++`)
- [GTKWave](https://gtkwave.sourceforge.net/) (for viewing `obj_dir/multi_clk.vcd`)

## Running the Simulation

Make sure `run.sh` is executable and run it from the repository root:

```bash
chmod +x run.sh
./run.sh
```

`run.sh` compiles the design with Verilator (`--binary --timing --trace`), runs `./obj_dir/Vmulti_clk_tb`, writes `obj_dir/multi_clk.vcd`, and opens it in GTKWave.

To run the simulation **without** launching GTKWave:

```bash
verilator --binary -j 0 -Wall clk_mux.v clk_divider.v multi_clk_tb.v \
  --top multi_clk_tb --timing --trace --CFLAGS "-std=c++20" -Wno-UNUSEDSIGNAL
(cd obj_dir && ./Vmulti_clk_tb)
```

> **Note:** `run.sh` currently passes `--CFLAGS "c++20"` (missing the `-std=` prefix).

## Verified Simulation Timeline

Observed directly from `obj_dir/multi_clk.vcd` (`$timescale 1ps`):

| Time (ns) | Event |
| :---: | :--- |
| `0` | `rst = 1` (`rst_n = 0`), `sel = 0`, `clk_fast = 0`, `clk_slow = 0`, `counter = 2'b00`, `clk_div4 = 0`, `muxed_clk = 0` |
| `10` | `negedge clk_fast` asserts `en0 = 1` while `rst_n = 0` |
| `15` | `rst` deasserts (`0`); `muxed_clk` begins tracking `clk_fast` (10 ns period) |
| `45` | `clk_div4` toggles `0 → 1` (first full half-cycle of 40 ns starts) |
| `75` | `sel` changes `0 → 1` |
| `80` | `negedge clk_fast` clears `en0` (`1 → 0`), gating off `clk_fast` cleanly |
| `85` | `clk_div4` toggles `1 → 0` |
| `100` | `negedge clk_slow` sets `en1` (`0 → 1`) after `en0` is low |
| `110`–`130` | `muxed_clk` tracks `clk_slow` (20 ns period) with no glitch |
| `125` | `clk_div4` toggles `0 → 1` |
| `135` | `sel` changes `1 → 0` |
| `140` | `negedge clk_slow` clears `en1` (`1 → 0`), gating off `clk_slow` cleanly |
| `150` | `negedge clk_fast` sets `en0` (`0 → 1`) after `en1` is low |
| `155`–`235` | `muxed_clk` resumes tracking `clk_fast` (10 ns period) |
| `165` / `205` | `clk_div4` toggles `1 → 0` / `0 → 1` (80 ns period confirmed) |
| `235` | Simulation finishes (`$finish`) |

## Design Notes

- **Divider ratio:** As noted above, `clk_divider.v` divides by 8 in practice (80 ns period vs. 10 ns input).
- **CDC / metastability:** `clk_mux.v` uses single negative-edge enable flops without multi-stage synchronizers. That is clean in RTL simulation, but for asynchronous clocks in real silicon/ASIC flows, add 2-FF synchronizers in each clock domain for `sel` and the cross-domain enable feedback.
- **Testbench initialization:** `clk_fast` and `clk_slow` are not explicitly initialized in `multi_clk_tb.v`. Verilator initializes 2-state signals to `0`, whereas 4-state simulators (e.g., Icarus Verilog) will hold them at `x` unless initialized (`reg clk_fast = 0;`).
- **Reset polarity at `t = 0`:** Because `rst` starts at `1` (`rst_n = 0`), there is no `negedge rst_n` event at `t = 0`, so `en0` remains `0` until the first `negedge clk_fast` at `10 ns`.
