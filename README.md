# pico2-ice40up5k-fpga-verilog

Open-source Verilog/FPGA workspace for the **Pico2-ice** (RP2350 + Lattice iCE40UP5K-SG48).

This workspace is set up on **Windows with WSL2 (Ubuntu)**:
- **Windows host:** Passes the USB device into WSL2 via `usbipd` (and `pico2-ice-usb.bat` auto-reattach helper).
- **WSL2 (Ubuntu):** Runs **OSS CAD Suite** (`yosys`, `nextpnr-ice40`, `icepack`) and **MicroPython** (`mpremote` in `.venv`).

## 1. Activate Environment (WSL2 Ubuntu)
```bash
source ~/workspaces/pico2-ice/env.sh
```

## 2. Build Bitstream (OSS CAD Suite)
```bash
yosys -p "synth_ice40 -top top -json leds_on.json" leds_on.v
nextpnr-ice40 --up5k --package sg48 --json leds_on.json --pcf leds_on.pcf --asc leds_on.asc
icepack leds_on.asc leds_on.bin
```

## 3. Attach USB Board (Windows PowerShell Admin)
```powershell
usbipd list
usbipd attach --wsl --distribution Ubuntu --busid 3-1
```
Verify in WSL2: `ls -la /dev/ttyACM*`

## 4. Upload & Run (`mpremote`)
```bash
mpremote connect /dev/ttyACM0 cp path/to/your_file.bin :your_file.bin
mpremote connect /dev/ttyACM0 exec "import boot_fpga as b; b.cram('blinky.bin')"
mpremote connect /dev/ttyACM0 exec "import boot_fpga as b; b.flash('blinky.bin')"
```
