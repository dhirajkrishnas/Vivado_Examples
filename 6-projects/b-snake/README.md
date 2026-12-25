# Project B · Snake on your own computer

The processor from [project A](../a-riscv-processor), the serial port from [lesson 09](../../2-building-blocks/09-uart) and the screen from [lesson 11](../../2-building-blocks/11-vga) become
a small game computer. The game is written in C. Nothing in the whole system is ready-made: not the processor, not the graphics, not the game.

**You need:** [project A](../a-riscv-processor), [lesson 09](../../2-building-blocks/09-uart) and [lesson 11](../../2-building-blocks/11-vga).

<p align="center"><img src="images/snake.png" width="480" alt="Snake"><br>
<em>Captured from the VGA pins in simulation, after the snake had fed itself 12 times</em></p>

## How it fits together

```mermaid
flowchart LR
    cpu[RISC-V processor] <--> ram[16 KB memory<br>program and variables]
    cpu --> screen[screen memory<br>80 x 60 blocks] --> vga[VGA signals]
    buttons --> cpu
    cpu --> serial[serial port, LEDs]
```

The screen memory has two sides. The processor writes a colour to a block whenever it likes, and the VGA side reads all the time, 60 pictures a second. Neither waits for the other. That is what a **dual-port** memory is for.

| File | What it does |
|---|---|
| [`game_computer.sv`](rtl/game_computer.sv) | The whole system, with the list of addresses at the top |
| [`screen_memory.sv`](rtl/screen_memory.sv) | The blocks, and the eight colours |
| [`software/main.c`](software/main.c) | The game |

The game keeps the snake in a ring: moving means adding a new head and removing the tail, whatever its length. There is no divide instruction, so the program avoids dividing.

## Simulate

Open [`vivado/b-snake.xpr`](vivado). Switch 0 lets the snake steer itself, which makes the game easy to test:

- **`game_computer_tb`** waits until it has eaten 12 times. Then it counts the blocks of the snake in the screen memory.
- **`game_buttons_tb`** plays with the buttons: turns, a very short press, an attempt to turn back, a pause and a wall.
- **`game_picture_tb`** does the same as the first one, but with a pretend monitor on the VGA pins, and saves the picture as `snake.ppm`. It takes a few minutes.

No test covers a snake that bites itself, or one that fills the whole field.

**Find the bug:** make `sim_bug` active. The score is right, but there is too little snake on the screen.

<details><summary>Answer</summary>

The write address has lost its highest bit. The lower part of the picture is drawn at the top, over the rest. The program cannot notice, because it never reads the screen.
</details>

## Build and play

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `game_computer` | 1014 | 548 | 5 | 0 | +0.80 ns | 109 MHz | passed |
<!-- results:end -->

With a Basys 3: connect a monitor, program the board and steer with the four buttons around the centre one, which resets. Switch 14 pauses. For the first 100 bites the snake gets a little faster each time.

## Try it yourself

After a change to [`main.c`](software/main.c), run `python software/build.py`, as in project A. It writes `program.mem`. Then simulate or build again.

1. Let the snake leave on one side and come back on the other.
2. Make the self-steering snake cleverer. It walks into traps. How many points can you reach? A full field gives 984.
3. Add a sound: a square wave on a Pmod pin, from a new device register.
4. Write another game. Pong needs less code than Snake.

**Next:** [Project C · UVM](../c-uvm-fifo)
