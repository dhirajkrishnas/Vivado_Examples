# 25 · Dynamic Function eXchange

An FPGA can replace a part of its own hardware **while the rest keeps running**. A radio can load a new decoder without losing the connection. A small chip can do the work
of a large one, one piece after the other. AMD calls this *Dynamic Function eXchange* (DFX). Older books call it *partial reconfiguration*.

**Before this:** [16 · Strategies and floorplanning](../../3-vivado-in-depth/16-strategies-and-floorplanning), [19 · Tcl and version control](../../3-vivado-in-depth/19-tcl-and-version-control)

> [!NOTE]
> DFX is included in the free Standard edition of Vivado 2025.2. In the free edition of 2026.1 it is not. See [setup](../../docs/setup.md).

## The idea

The design is split in two:

| | Name | In this lesson |
|---|---|---|
| What always runs | **static** | A clock that counts seconds on the four left LEDs |
| What can be replaced | **reconfigurable module** | `effect`: twelve LEDs, as a running light or as a counter |

The reconfigurable modules must have the same name and the same ports, because they plug into the same hole. That hole is a fixed rectangle on the chip, a *Pblock*.

There is one danger. While the hole is being rewritten, its outputs can do **anything**. So the static part closes the border first: it ignores
all signals from the other side, and it holds the new module in reset until everything is in place. This is called **decoupling**.

## The design

| File | What it does |
|---|---|
| [`dfx_board.v`](rtl/dfx_board.v) | The static part, with the border. `sw[0]` closes it |
| [`effect_wave.v`](rtl/effect_wave.v), [`effect_count.v`](rtl/effect_count.v) | The two modules that can take the same place |
| [`effect_empty.v`](rtl/effect_empty.v) | The empty place: only the ports |
| [`floorplan.xdc`](constraints/floorplan.xdc) | The rectangle |
| [`tcl/build.tcl`](tcl/build.tcl) | The complete DFX flow |

## Simulate

Open [`vivado/25-dynamic-function-exchange.xpr`](vivado). The testbench closes the border, then drives X out of the effect. Not one X may reach an LED, and the seconds must keep counting.

**Find the bug:** make `sim_bug` active. What did the buggy version forget?

<details><summary>Answer</summary>

It resets the effect during the exchange but still passes its outputs on. A reset does not help here: the flip-flops that should obey it are the ones being replaced.
</details>

## Build

The project in `vivado/` builds the board with the running light, as a normal design:

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `dfx_board` | 22 | 58 | 0 | 0 | +6.17 ns | 261 MHz | passed |
<!-- results:end -->

The exchange needs its own flow, and here a script is easier to follow than the mouse. The script needs no project, so first choose **File** → **Close Project**. Then, in the Tcl Console:

```tcl
cd <the tcl folder of this lesson>
source build.tcl
```

It works in this order:

1. Synthesise each effect by itself, *out of context* (without pins).
2. Synthesise the static part with a **black box** where the effect will go.
3. Fill the box with the first effect. Place and route everything.
4. Empty the box again and **lock** the static part: every cell and every wire stays where it is.
5. Fill it with the second effect. Place and route only that.
6. `pr_verify` compares the two results. Their static parts must be identical, or the chip would crash during the exchange.
7. Write the bitstreams.

<!-- dfx:start -->
| File | Contains | Size |
|---|---|---:|
| `count.bit` | The whole chip | 2,192,133 bytes |
| `wave.bit` | The whole chip | 2,192,133 bytes |
| `count_effect_area_partial.bit` | Part of the chip | 229,186 bytes |
| `wave_effect_area_partial.bit` | Part of the chip | 229,186 bytes |
<!-- dfx:end -->

A partial bitstream has the size of its rectangle, not of the logic inside. A narrower Pblock loads faster. This chip is rewritten in columns that are as high as a whole clock region
(50 slices), so a flatter one gains nothing.

## Look inside

Open `tcl/output/config_wave.dcp` with **File** → **Checkpoint** → **Open**, then `config_count.dcp`. In the *Device* window, the static cells are in the same place in both.
In `config_count.dcp` they are orange: the script locked them before it placed the second effect.

## On a board

1. Program `wave.bit` as usual.
2. Raise `sw[0]` to close the border.
3. In the Hardware Manager, program `count_effect_area_partial.bit`. The four left LEDs keep counting.
4. Lower `sw[0]`. The new effect starts.

In a product, no person moves a switch: a controller in the static part (AMD's *DFX Controller* IP) reads the partial bitstream from memory and writes it through the **ICAP**, a
port through which the chip programs itself.

## Try it yourself

1. Write a third effect. Which steps of the script must run again, and which not?
2. Make the Pblock half as wide. What happens to the size of the partial bitstream? Then make it half as high in place of that. What does Vivado do with your rectangle?
3. Give one effect an extra output. At which step does Vivado complain?

**Next:** [26 · DDR3 memory](../../5-memory-and-links/26-ddr3-memory)
