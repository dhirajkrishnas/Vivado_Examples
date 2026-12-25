# Setting up

You need a 64-bit Windows or Linux computer, a free AMD account, and at least 8 GB of memory (this course was tested on 8 GB;
more makes building faster). A board is optional.

## 1. Install Vivado 2025.2

1. Sign in at AMD and open the [2025.2 download page](https://www.amd.com/en/support/downloads/adaptive-socs-and-fpgas/development-tools/2025-2.html).
2. Under *Unified Installer 2025.2*, download the **Self Extracting Web Installer** for Windows or Linux, and run it. On Linux, first make it
   executable: `chmod +x FPGAs_AdaptiveSoCs_Unified*.bin`, then `./FPGAs_AdaptiveSoCs_Unified*.bin`.
3. Sign in again and choose **Download and Install Now**. Then choose **Vivado**, then **Vivado ML Standard**. It is free and needs no licence file.
4. In the device list, keep only **Artix-7** under *7 Series*. This saves a lot of disk space. You can add more later with **Help** → **Add Design Tools or Devices**.
5. On Windows, if you have a board, also tick **Install Cable Drivers**.
6. Install to a short path without spaces, such as `C:\AMDDesignTools`.

On Linux, also install the system libraries that [UG973](https://docs.amd.com/r/2025.2-English/ug973-vivado-release-notes-install-license) lists for your distribution. If you have a
board, install the cable drivers afterwards (`/opt/Xilinx` stands for the folder that you chose):

```text
cd /opt/Xilinx/2025.2/Vivado/data/xicom/cable_drivers/lin64/install_script/install_drivers
sudo ./install_drivers
```

### If you have 2026.1 or later

The free tier is now called **BASIC** and needs a free licence file that you renew every year. AMD's release notes also say that
free users who start with 2026.1 or later do not get access to older versions. If you cannot get 2025.2, use the newer version:
Vivado will offer to upgrade each project when you open it. This course has not been tested that way, so expect slightly
different numbers. According to AMD:

- Vivado does not start at all without the licence file. Get it first, as [AMD's licensing FAQ](https://www.amd.com/en/products/software/adaptive-socs-and-fpgas/licensing-faq.html) explains.
- BASIC works with the main releases, such as 2026.1, but not with updates such as 2026.1.1. Do not install the update.
- Choose only the *BASIC* licence. With the free *Alveo* licence in the same file, Vivado may say that no parts are installed.
- BASIC leaves out a few features. The [roadmap](ROADMAP.md#editions) names the lessons that use them.

### What each level needs

| Lessons | Device files | Also |
|---|---|---|
| 00 to 23, 25, projects | Artix-7 | |
| 24 | Artix-7 | **Vitis**, for the C++ compiler. It needs tens of gigabytes more, so add it when you get there |
| 26 to 29 | Artix-7 | The boards are an Arty A7-100T and a LiteFury, but the simulations need neither |
| 30 | Zynq-7000 | The board is a PYNQ-Z2 |

**Python** is needed only if you want to change a C program (lesson 23, projects A and B) or the filter of lesson 20. The compiled programs are already here.
You need version 3.10 or later. If you have none, use the one that comes with Vivado, for example `C:\AMDDesignTools\2025.2\tps\win64\python-3.13.0\python.exe`.

## 2. Get this repository

If you have [Git](https://git-scm.com):

```text
git clone https://github.com/dhirajkrishnas/Vivado_Examples.git
```

If not, open the [page of this repository](https://github.com/dhirajkrishnas/Vivado_Examples), choose **Code** → **Download ZIP**, and unpack it. Two tips for Windows:

- Put it somewhere short, such as `C:\fpga\Vivado_Examples`. Vivado creates deep folders, and Windows limits the length of a path.
- Avoid spaces in the path, and folders that sync to the cloud, such as OneDrive.

## 3. Check that it works

On Windows, start Vivado from the Start menu. On Linux, use a terminal:

```text
source /opt/Xilinx/2025.2/Vivado/settings64.sh
vivado
```

Choose **Open Project** and open `1-foundations/00-switches-to-leds/vivado/00-switches-to-leds.xpr`. (On Windows you can also double-click that file.) Then choose **Run Simulation** → **Run Behavioral Simulation**.
The Tcl Console should print `PASS: switches_to_leds_tb (16 patterns)`. You are ready for [lesson 00](../1-foundations/00-switches-to-leds).

## Working with the projects

| I want to | Do this |
|---|---|
| Run the tests | **Run Simulation** → **Run Behavioral Simulation** |
| Run another testbench | In *Simulation Sources*, right-click it → **Set as Top** |
| Meet the planted bug | Right-click `sim_bug` → **Make Active**, then run the simulation |
| Build for the board | **Generate Bitstream** |
| Build a design without a board | **Run Implementation**. Lessons 10, 14 to 17 and 20 to 22 have no pins, so they cannot make a bitstream. Project C has nothing to build |
| Compare design versions | **Design Runs** tab: right-click a run → **Launch Runs** |
| Start again from a clean project | See below |
| Use other pins of the Basys 3 | Copy the lines from [`basys3_all_pins.xdc`](../common/constraints/basys3_all_pins.xdc) into your own `.xdc` file |

**To start again:** close Vivado. In the lesson folder, run the two commands below. They undo **all** your changes in that folder and delete everything that
Vivado made there. Without Git, unpack the ZIP file again.

```text
git restore .
git clean -fdX .
```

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
| *No hardware target* | Board switched off, a charge-only USB cable, or missing cable drivers. On Windows, open a command prompt as administrator, go to `C:\AMDDesignTools\2025.2\Vivado\data\xicom\cable_drivers\nt64` and run `install_drivers_wrapper.bat %TEMP%`. On Linux, see [step 1](#1-install-vivado-20252) |
