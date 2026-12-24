# 06 · Combination lock

Press UP, UP, LEFT, RIGHT and the display says OPEN. Get it wrong three times and it locks you
out. This lesson introduces the **state machine**, the tool for anything that happens in steps.

**Before this:** [05 · Stopwatch](../05-stopwatch-display)

## The idea

What the lock should do with a button depends on what happened before. A state machine
keeps that history as one of a few named **states**, and a rule for leaving each:

```mermaid
stateDiagram-v2
    [*] --> ENTRY
    ENTRY --> ENTRY: fewer than 4 presses, or a wrong code
    ENTRY --> OPEN: 4 presses, all correct
    ENTRY --> ALARM: third wrong code in a row
    OPEN --> ENTRY: DOWN pressed
    ALARM --> ENTRY: 5 seconds later
```

Draw this *before* writing Verilog. If you cannot draw it, you cannot code it.

## The design

[`lock_fsm.v`](rtl/lock_fsm.v)

- **States have names.** `localparam` turns `2'd1` into `OPEN`. Your future self will be grateful.
- **Data that is only counted is not a state.** The number of presses lives in `entered`, and a
  wrong press in `wrong`. Making a state of every combination would need dozens.
- **There is a `default`.** Two bits can hold four values and only three are used. If the fourth
  ever appears, the lock goes back to ENTRY instead of hanging.
- **It does not leak.** A wrong press gives no reaction until the fourth one, so nobody can
  guess the code one step at a time.

## Simulate

![Unlocking](images/unlock.svg)

Open [`vivado/06-combination-lock.xpr`](vivado). [`lock_fsm_tb`](tb/lock_fsm_tb.v) tries all 81 codes
that three buttons can make and checks that exactly one opens the lock. Then it tests what
people forget: the right code *during* the alarm, and the right code *after* a wrong one.

**Find the bug:** make `sim_bug` active. The 81-code test passes. Which one does not?

<details><summary>Answer</summary>

`wrong` is not cleared after a failed attempt, so one mistake spoils every later attempt until reset.
Each code in the 81-code test starts with a reset, which hides it. Test what happens *between* the things you test.
</details>

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `lock_board` | 77 | 168 | 0 | 0 | +4.87 ns | 195 MHz | passed |
<!-- results:end -->

Search the synthesis log for **`encoded FSM`**. Vivado has recognised the state machine and has chosen its
own numbers for your states: *one-hot*, with one flip-flop per state. Because you wrote names and not numbers, nothing else has to change.

## Try it yourself

1. Change the code to five presses.
2. Let the owner set a new code while the lock is open.
3. Double the alarm time after every alarm.

**Next:** [07 · PWM](../../2-building-blocks/07-pwm-dimming), the start of Level 2
