# Setting up

You need a 64-bit Windows or Linux computer, a free AMD account, and at least 8 GB of memory (this course was tested on 8 GB;
more makes building faster). A board is optional.

## 1. Install Vivado 2025.2

1. Sign in at AMD and open the [2025.2 download page](https://www.amd.com/en/support/downloads/adaptive-socs-and-fpgas/development-tools/2025-2.html).
2. Download the *Unified Installer* for your system and run it.
3. Choose **Vivado**, then **Vivado ML Standard**. It is free and needs no licence file.
4. In the device list, keep only **Artix-7** under *7 Series*. This saves a lot of disk space. You can add more later with **Help** → **Add Design Tools or Devices**.
5. Install to a short path without spaces, such as `C:\AMDDesignTools`.

On Linux, also install the system libraries that [UG973](https://docs.amd.com/r/2025.2-English/ug973-vivado-release-notes-install-license) lists for your distribution.

### If you have 2026.1 or later

The free tier is now called **BASIC** and needs a free licence file that you renew every year. AMD's release notes also say that
free users who start with 2026.1 or later do not get access to older versions. If you cannot get 2025.2, use the newer version:
Vivado will offer to upgrade each project when you open it. This course has not been tested that way, so expect slightly
different numbers. According to AMD, BASIC leaves out a few features; the [roadmap](ROADMAP.md#editions) names the lessons that use them.

### What each level needs

| Lessons | Device files | Also |
|---|---|---|
| 00 to 23, 25, projects | Artix-7 | |
| 24 | Artix-7 | **Vitis**, for the C++ compiler. It needs tens of gigabytes more, so add it when you get there |
| 26 to 29 | Artix-7 | The boards are an Arty A7-100T and a LiteFury, but the simulations need neither |
| 30 | Zynq-7000 | The board is a PYNQ-Z2 |

## 2. Get this repository

```text
git clone https://github.com/dhirajkrishnas/Vivado_Examples.git
```

Or use **Code** → **Download ZIP** on GitHub. Two tips for Windows:

- Put it somewhere short, such as `C:\fpga\Vivado_Examples`. Vivado creates deep folders, and Windows limits the length of a path.
- Avoid spaces in the path, and folders that sync to the cloud, such as OneDrive.

## 3. Check that it works

Open `1-foundations/00-switches-to-leds/vivado/00-switches-to-leds.xpr` and choose **Run Simulation** → **Run Behavioral Simulation**.
The Tcl Console should print `PASS: switches_to_leds_tb (16 patterns)`. You are ready for [lesson 00](../1-foundations/00-switches-to-leds).

## Working with the projects

| I want to | Do this |
|---|---|
| Run the tests | **Run Simulation** → **Run Behavioral Simulation** |
| Run another testbench | In *Simulation Sources*, right-click it → **Set as Top** |
| Meet the planted bug | Right-click `sim_bug` → **Make Active**, then run the simulation |
| Build for the board | **Generate Bitstream** |
| Compare design versions | **Design Runs** tab: right-click a run → **Launch Runs** |
| Start again from a clean project | Close Vivado and run `git restore .` in the lesson folder |

Git will show the `.xpr` file as changed as soon as you open it, because Vivado writes notes to itself in there. Ignore it, or undo it with
`git restore`. Everything else that Vivado creates is ignored by Git.

## When something goes wrong

| Problem | Likely reason |
|---|---|
| *Part xc7a35tcpg236-1 not found* | The Artix-7 device files are not installed: **Help** → **Add Design Tools or Devices** |
| *Project is read-only* or *created with a newer version* | Your Vivado is older than 2025.2, which cannot open these projects |
| A file cannot be created or opened, though it is there | The path is too long or contains spaces |
| Vivado stops without a message during a build | Usually out of memory: close other programs, and launch one run at a time |
| Opening a project takes a minute, or a run called `..._synth_1` starts first | Normal in lessons 23, 26 and 28 to 30. Vivado is creating its own blocks for the first time |
| *No hardware target* | Board switched off, a charge-only USB cable, or missing cable drivers |
