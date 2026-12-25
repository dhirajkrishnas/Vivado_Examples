# 27 · Ethernet

```text
> ping 192.168.1.50
Reply from 192.168.1.50: bytes=32 time<1ms TTL=128
```

No processor and no software: here the hardware itself answers. You will take a network frame apart byte by byte and see that there is no magic in it.

**Before this:** [15 · Clock-domain crossing](../../3-vivado-in-depth/15-clock-domain-crossing), [09 · UART](../../2-building-blocks/09-uart)

> [!NOTE]
> This lesson is for the **Arty A7-100T**, which has an Ethernet chip. The simulation needs no board.

## The idea

A separate chip, the **PHY**, takes care of the voltages on the cable. It passes on the bits over a bus called **MII**: four data wires at 25 MHz, which makes 100 Mbit/s.

```mermaid
flowchart LR
    cable((cable)) --> phy[PHY chip]
    phy -->|"rx_clk, 4 bits"| rx[mii_receiver] --> fifo[async_fifo] --> answerer[ping_answerer]
    answerer --> tx[mii_transmitter] -->|"tx_clk, 4 bits"| phy
```

A frame is a row of envelopes, one inside the other:

| Bytes | Layer | What is in it |
|---|---|---|
| 0–13 | Ethernet | To which hardware, from which hardware, and what kind of content |
| 14–33 | IP | From which address to which address, across the whole world |
| 34–… | ICMP | "Are you there?" and some bytes to send back |
| last 4 | Ethernet | A checksum over everything (CRC-32) |

Before the first ping, the computer only knows the IP address. So it asks everybody: *who has 192.168.1.50?* That question is called **ARP**, and the FPGA must answer it too.

## The design

| File | What it does |
|---|---|
| [`crc32_pkg.sv`](rtl/crc32_pkg.sv) | The frame checksum, in one line of XOR |
| [`mii_receiver.sv`](rtl/mii_receiver.sv) | Finds the start of a frame, makes bytes, checks the checksum |
| [`ping_answerer.sv`](rtl/ping_answerer.sv) | Decides whether to answer, and turns the question into the answer |
| [`mii_transmitter.sv`](rtl/mii_transmitter.sv) | Sends a frame with everything around it |
| [`ethernet_core.sv`](rtl/ethernet_core.sv) | Puts them together, with a FIFO between the two clocks |

The nicest part is in `ping_answerer`. An answer is the question with sender and receiver swapped and one byte changed. So it does not build a new frame. It reads the old one back and takes a few bytes from
another place. Even the TTL is the one that your computer sent: 128 from Windows, 64 from Linux.

## Simulate

Open [`vivado/27-ethernet.xpr`](vivado). The testbench is a computer with bad habits. It sends pings of all sizes, damaged frames, frames for others, and a second question while the first is being answered.

It also writes the whole conversation to `conversation.txt`, in the simulation's folder. [Wireshark](https://www.wireshark.org) can open that: **File** → **Import from Hex Dump**. Click through a frame and find
every field of the table above.

**Find the bug:** make `sim_bug` active. Most pings work.

<details><summary>Answer</summary>

The ping checksum grows by `0800`. If that overflows 16 bits, the bit that falls out at the top must be added again at the bottom. The buggy version drops it. That matters for about
one ping in 32, because it depends on the contents. This is why the testbench sends dozens of random ones. On a real network this bug would look like "the cable is a bit unreliable".
</details>

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `ethernet_board` | 259 | 280 | 0.5 | 0 | +6.79 ns | 312 MHz | passed |
<!-- results:end -->

Compare the constraints with lesson 12. The numbers for `set_input_delay` come from the data sheet of the PHY chip.

One pin, `eth_col`, is there although the design never looks at it. During its reset, the PHY reads some of its pins to learn how it should work, and this one is part of its address on the board. It must be 1. Vivado gives every *unused* pin
a weak pull towards 0, and that could win. So the pin is used after all, with a weak pull towards 1. *A pin that you do not use is still connected to something.*

**On a board** (nobody has tried this yet): connect the Arty to your computer with a cable. Give that network port the fixed address `192.168.1.1` with the mask `255.255.255.0`. Then type `ping 192.168.1.50`.
The LEDs count the answers. Do this on a cable of its own, not in a network where somebody may already have that address.

## Where to go from here

AMD's IP Catalog has complete Ethernet blocks. *AXI EthernetLite* is free, and together with MicroBlaze V and Vitis it gives you TCP and web pages. Write it yourself to understand it, or if you need an answer after exactly the same number of
nanoseconds every time. That is why stock exchanges are full of FPGAs.

## Try it yourself

1. Change the IP address, with a parameter of `ethernet_core`.
2. Answer UDP packets as well: swap the ports, as with the addresses. Then talk to the board with a few lines of Python.
3. Let the switches or LEDs be read and set by the contents of a UDP packet. Now it is a device on the network.

**Next:** [28 · High-speed transceivers](../28-high-speed-transceivers)
