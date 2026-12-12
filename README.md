# Vending Machine: FPGA Implementation & MCU Conversion

## 1. System Overview
- **Products:** 10 items (indices `0` to `9`).
- **Currency Base Unit:** `1` = ₹1 (`current_bal` and `change_out` are 16-bit unsigned values; `coin_in` is an 8-bit denomination value such as `1`, `2`, `5`, `10`, or `20`).
- **Core States:** `IDLE` -> `ACCUMULATE` -> `CHECK_ITEM` -> `DISPENSE` -> `RETURN_CHANGE` -> `IDLE`.

---

## 2. FPGA Implementation (Verilog)

On an FPGA (such as a Lattice iCE40 or Gowin LittleBee), the vending controller is synthesized into look-up tables (LUTs), carry chains, and flip-flops driven by a system clock.

###  Testbench
It contains the testcases for the vending machine. To view simulation results
Run `iverilog vending.v tb_vending.v` in terminal 

It has a waveform viewer in form of GTKWave (install https://gtkwave.sourceforge.net/). To view waveform
Run `gtkwave vending_machine.vcd` in terminal

## 3. Converting to Embedded C (For Microcontrollers)

### Concept Mapping: Verilog to Embedded C
| Verilog Concept | Embedded C Equivalent | Role in Vending Machine |
| :--- | :--- | :--- |
| `reg [7:0]` / `reg [15:0]` | `uint8_t` / `uint16_t` | Fixed-width variables for INR coin values, balance, and change |
| `localparam` state codes | `enum State { ... }` | Named states (`STATE_IDLE`, `STATE_ACCUMULATE`, etc.) |
| `always @(*)` next-state logic | `switch (state)` inside a loop | Evaluates inputs and selects the next state |
| `always @(posedge clk)` datapath | Sequential updates in `switch` | Updates `current_bal`, `item_stock`, `change_out`, and flags |
| Clock-cycle counter | Millisecond timer / tick counter | Controls motor dispense duration and button debounce windows |

Porting this FSM to C on a 32-bit Microcontroller will cut BOM costs significantly and simplify driving LCDs, coin acceptors (MDB/ccTalk protocols), and motor relays.
### MCU's
STM32G030F6P6\ PIC16F18446\ ATtiny1616
