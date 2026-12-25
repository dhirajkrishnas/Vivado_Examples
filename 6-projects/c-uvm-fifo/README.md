# Project C · Professional verification with UVM

In most chip companies more people test than design, and nearly all of them use **UVM**. It is a library with a fixed way to build testbenches, so that anyone can read
anyone else's. Vivado's free simulator supports it. Here you test the FIFO from [lesson 10](../../2-building-blocks/10-fifo-and-coverage) the way it is done at work.

**You need:** [lesson 10](../../2-building-blocks/10-fifo-and-coverage), and some patience. UVM looks like a lot of ceremony for a small FIFO. It pays off when ten people test a design with twenty interfaces.

## The parts

```mermaid
flowchart TB
    test[test: which scenarios] --> sequence[sequence: what happens] --> sequencer
    subgraph env[environment]
        subgraph agent
            sequencer --> driver[driver: wishes to signals]
            monitor[monitor: signals to facts]
        end
        monitor --> scoreboard[scoreboard: is it right?]
    end
    driver --> dut[(FIFO)] --> monitor
```

Every part has one job, and that is the whole idea. The driver knows about wires but not about scenarios. The sequence knows about scenarios but not about wires. The scoreboard
trusts only what the monitor has *seen*, not what the driver *wanted*.

| File | What is in it |
|---|---|
| [`fifo_uvm_pkg.sv`](tb/fifo_uvm_pkg.sv) | All the classes, from the smallest to the largest |
| [`fifo_if.sv`](tb/fifo_if.sv) | The wires, and the moments at which they are read and driven |
| [`fifo_uvm_tb.sv`](tb/fifo_uvm_tb.sv) | The clock, the design and the start signal |

## Words to know

| Word | Meaning |
|---|---|
| **Phase** | All parts are first built, then connected, then run, and at the end they report. UVM calls them in this order |
| **Factory** | `type_id::create` in place of `new`. A test can then swap any part for another one without touching the rest |
| **Objection** | "I am not finished yet." The test ends when nobody objects any more |
| **Analysis port** | One part tells many others what it has seen, without knowing who they are |

## Simulate

Open [`vivado/c-uvm-fifo.xpr`](vivado) and run it. The first run takes a while, because the UVM library is compiled too. The test plays five scenarios and then empties the FIFO. In every clock cycle the scoreboard compares
`count`, `in_ready` and `out_valid` with its own list of words, and it checks every word that comes out. At the end the monitor reports its **coverage**: did the FIFO become full? Was it read while empty? If something interesting never happened, the test fails, even if nothing went wrong.

**Find the bug:** make `sim_bug` active.

<details><summary>Answer</summary>

The FIFO counts a read whenever `out_ready` is 1, also when it is empty. The read pointer then overtakes the write pointer, and words come out that nobody has written.
</details>

## Try it yourself

1. Write a sequence that fills the FIFO completely, and then empties it completely. Start it from a new test, `class full_test extends fifo_test`. In its `run_phase`,
   raise an objection, call `super.run_phase(phase)`, and only then start your sequence. Without the call the test fails, because too few words are checked and some situations never happen. Write exactly 16 words before you read:
   word 17 would never go in, and after 1 ms the test would stop with a timeout.
2. Choose the test from outside: **Settings → Simulation**, tab **Simulation**, and write `-testplusarg UVM_TESTNAME=full_test` into `xsim.simulate.xsim.more_options`.
3. Write a driver that sometimes breaks the rules by withdrawing an offer. Put it into the environment through the factory: `set_type_override_by_type`.

This was the last project. **Back to:** [all lessons](../../README.md)
