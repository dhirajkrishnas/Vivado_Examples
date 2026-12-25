# Glossary

Short meanings of the words in this course. The last column leads to the lesson that explains more. For the language itself, see
[The Verilog you need](verilog.md).

## The chip

| Word | Meaning | Lesson |
|---|---|---|
| **LUT** | Look-up table: a tiny memory that can act as any logic function of up to six inputs. Most of your logic ends up in LUTs. | [01](../1-foundations/01-adders) |
| **Flip-flop** | A part that stores one bit and changes only at a clock edge. In this course, **register** means the same, or a group of them. | [03](../1-foundations/03-registers-and-clock-enables) |
| **Slice** | A group of LUTs and flip-flops that sit together in the chip, with fast wires between them. | [01](../1-foundations/01-adders) |
| **Carry chain** | Special fast wiring in the slices for adding. It is why `+` beats an adder that you build from gates. | [01](../1-foundations/01-adders) |
| **Block RAM** | A ready-made memory in the chip. A whole one holds 36 kilobits. | [08](../2-building-blocks/08-memories) |
| **LUT RAM** | A small memory made from LUTs. Good for a few words, wasteful for many. | [08](../2-building-blocks/08-memories) |
| **DSP slice** | A ready-made multiplier with an adder behind it, much faster than one made from LUTs. | [20](../4-systems/20-fir-filter) |
| **MMCM** | The block that makes new clocks from an existing one, faster, slower or shifted. | [13](../3-vivado-in-depth/13-clocking) |
| **Clock buffer** | The driver of the chip's special clock wiring, which reaches all registers at nearly the same time. | [13](../3-vivado-in-depth/13-clocking) |
| **Transceiver** | A block that sends and receives gigabits per second over a pair of wires. | [28](../5-memory-and-links/28-high-speed-transceivers) |

## From Verilog to a working chip

| Word | Meaning | Lesson |
|---|---|---|
| **Testbench** | Verilog that tests other Verilog in simulation. It never goes into the chip. | [00](../1-foundations/00-switches-to-leds) |
| **DUT** | Design under test: the module that a testbench is checking. | [00](../1-foundations/00-switches-to-leds) |
| **Elaboration** | The first step after reading your code: Vivado works out all parameters and instances, but has not chosen any parts yet. | [Your own project](your-own-project.md) |
| **Synthesis** | Turns the Verilog into parts of the chip, such as LUTs and flip-flops. | [00](../1-foundations/00-switches-to-leds) |
| **Netlist** | A list of parts and the wires between them. It is the result of synthesis. | [17](../3-vivado-in-depth/17-power-and-gate-level-simulation) |
| **Implementation** | Gives every part a place (*placement*) and every wire a path (*routing*). | [00](../1-foundations/00-switches-to-leds) |
| **Bitstream** | The file that configures the chip. | [00](../1-foundations/00-switches-to-leds) |
| **Constraint** | A line in an `.xdc` file that tells Vivado what the Verilog cannot: pins, clocks, and the timing of the chips outside. | [12](../3-vivado-in-depth/12-constraints-and-io-timing) |
| **DRC** | Design rule check: Vivado looks for things that cannot work, such as a pin without a location. | [Build checks](build-checks.md) |
| **IP** | Intellectual property: a ready-made block that you configure in place of writing it yourself. | [13](../3-vivado-in-depth/13-clocking) |
| **Block design** | A drawing in Vivado that connects IP blocks. | [23](../4-systems/23-microblaze-v) |
| **Tcl** | The language of Vivado's commands. Every click is also a Tcl command. | [19](../3-vivado-in-depth/19-tcl-and-version-control) |
| **Pblock** | A rectangle on the chip that tells Vivado where a part of your design must go. | [16](../3-vivado-in-depth/16-strategies-and-floorplanning) |

## Time

| Word | Meaning | Lesson |
|---|---|---|
| **Setup slack (WNS)** | The time left over on the slowest path. Negative means that a signal arrives too late. | [03](../1-foundations/03-registers-and-clock-enables) |
| **Hold slack (WHS)** | The same for signals that arrive too early. It must not be negative either. | [03](../1-foundations/03-registers-and-clock-enables) |
| **Clock enable** | A signal that says in which clock cycles a register may change. Use it in place of a second, slower clock. | [03](../1-foundations/03-registers-and-clock-enables) |
| **Latency** | How long one result takes, from input to output, usually counted in clock cycles. | [14](../3-vivado-in-depth/14-timing-closure) |
| **Throughput** | How much is finished per second or per cycle. A design can have a long latency and still a high throughput. | [14](../3-vivado-in-depth/14-timing-closure) |
| **Pipelining** | Cutting a long calculation into steps with registers between them, so the clock can be faster. | [14](../3-vivado-in-depth/14-timing-closure) |
| **Fanout** | How many inputs one signal drives. A large fanout often means long wires. | [16](../3-vivado-in-depth/16-strategies-and-floorplanning) |
| **Jitter** | Small differences in the time between one clock edge and the next. | [13](../3-vivado-in-depth/13-clocking) |
| **False path** | A path that Vivado need not check, because its timing does not matter. A *multicycle path* is checked, but gets more than one clock cycle. | [12](../3-vivado-in-depth/12-constraints-and-io-timing) |
| **Clock domain** | Everything that runs on the same clock. Going from one to another needs special care (*clock-domain crossing*, CDC). | [15](../3-vivado-in-depth/15-clock-domain-crossing) |
| **Metastability** | What happens when a register's input changes just as the clock ticks: for a moment the output is neither 0 nor 1. | [04](../1-foundations/04-buttons-and-debouncing) |
| **Synchroniser** | Two or more registers in a row that give a metastable signal time to settle. | [04](../1-foundations/04-buttons-and-debouncing) |
| **Gray code** | A way of counting in which only one bit changes at each step, so it can cross between clocks safely. | [15](../3-vivado-in-depth/15-clock-domain-crossing) |

## Design ideas

| Word | Meaning | Lesson |
|---|---|---|
| **Latch** | Memory without a clock edge. In this course it is always an accident: an output had no value on some path. | [02](../1-foundations/02-calculator-alu) |
| **State machine** | A circuit that remembers which step it is in, and decides from that and its inputs what comes next. | [06](../1-foundations/06-combination-lock) |
| **One-hot** | A way to store a state: one register per state, and only one of them is 1. | [06](../1-foundations/06-combination-lock) |
| **Active low** | A signal that does its work when it is 0. On the Basys 3 the display lights up this way. | [05](../1-foundations/05-stopwatch-display) |
| **Debouncing** | Waiting until a button is steady before believing it, because its contacts bounce. | [04](../1-foundations/04-buttons-and-debouncing) |
| **Multiplexing** | Sharing wires by taking turns, like four digits on one set of segments. | [05](../1-foundations/05-stopwatch-display) |
| **PWM** | Pulse-width modulation: switching on and off so fast that it looks half on. | [07](../2-building-blocks/07-pwm-dimming) |
| **FIFO** | First in, first out: a queue in hardware, between a part that writes and a part that reads. | [10](../2-building-blocks/10-fifo-and-coverage) |
| **Fixed point** | Whole numbers that stand for fractions, because everyone agrees where the point is. | [20](../4-systems/20-fir-filter) |

## Talking to other parts

| Word | Meaning | Lesson |
|---|---|---|
| **UART** | A simple serial link: one wire in each direction and no shared clock. | [09](../2-building-blocks/09-uart) |
| **Baud** | The number of signal steps per second. For a UART this equals bits per second, start and stop bits included. | [09](../2-building-blocks/09-uart) |
| **Handshake** | `valid` says "I have data", `ready` says "I can take it". Data moves only in a cycle where both are 1. | [09](../2-building-blocks/09-uart) |
| **AXI4-Lite** | The standard way for a processor to read and write registers in your hardware. The *register map* is the table that says which address does what. | [21](../4-systems/21-axi4-lite-peripheral) |
| **AXI4-Stream** | The standard way to pass a flow of data from block to block, without addresses. | [22](../4-systems/22-axi4-stream) |
| **Back-pressure** | A receiver that is not ready makes the sender wait. | [22](../4-systems/22-axi4-stream) |
| **DMA** | Direct memory access: hardware that moves data to or from memory without the processor copying each word. | [30](../5-memory-and-links/30-zynq) |

## Testing and debugging

| Word | Meaning | Lesson |
|---|---|---|
| **Assertion** | A rule in the code, such as "never write when full". The simulator reports it when the rule is broken. | [10](../2-building-blocks/10-fifo-and-coverage) |
| **Coverage** | A count of which situations your test has really tried. | [10](../2-building-blocks/10-fifo-and-coverage) |
| **Scoreboard** | The part of a testbench that remembers what should come out, and compares. | [10](../2-building-blocks/10-fifo-and-coverage) |
| **ILA** | Integrated logic analyser: records signals inside the running chip and shows them as waveforms in Vivado. Its companion, the VIO, gives you switches and lights on the screen. | [18](../3-vivado-in-depth/18-on-chip-debug) |
| **UVM** | A large SystemVerilog library for building testbenches the way chip companies do. | [Project C](../6-projects/c-uvm-fifo) |

## Special ways to build

| Word | Meaning | Lesson |
|---|---|---|
| **HLS** | High-level synthesis: writing C++ and letting a tool make the Verilog. | [24](../4-systems/24-high-level-synthesis) |
| **DFX** | Dynamic Function eXchange: replacing a part of the design while the rest keeps running. | [25](../4-systems/25-dynamic-function-exchange) |
