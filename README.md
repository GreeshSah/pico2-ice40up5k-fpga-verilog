# pico2-ice40up5k-fpga-verilog



Quick-start workspace and reference for the **Pico2-ice** (RP2350 + Lattice iCE40UP5K-SG48) on **Windows + WSL2 (Ubuntu)** using **OSS CAD Suite** (`yosys`, `nextpnr-ice40`, `icepack`) and **MicroPython** (`mpremote`).



## Official Resources (tinyVision.ai)

- **Documentation:** https://pico2-ice.tinyvision.ai/

- **Hardware & Design Files:** https://github.com/tinyvision-ai-inc/pico2-ice

- **C/MicroPython SDK:** https://github.com/tinyvision-ai-inc/pico-ice-sdk

- **Product Page:** https://tinyvision.ai/products/raspberry-pi-pico-2-development-board-with-fpga



## Fast Restart (When Coming Back to This Project)

1. **Windows:** Double-click `scripts/pico2-ice-usb.bat` (auto-attaches bus `3-1` to WSL2 and re-attaches after resets).

   - Manual fallback (PowerShell Admin):

     ```powershell

     usbipd list

     usbipd attach --wsl --distribution Ubuntu --busid 3-1

     ```

2. **WSL2 Ubuntu:** Activate the toolchain and verify the board is visible:

   ```bash

   cd ~/workspaces/pico2-ice

   source env.sh

   ls -la /dev/ttyACM*

   ```



## Build -> Upload -> Run

Replace `leds_on` and `-top top` with your project filenames and top-level module.



### 1. Build Bitstream (WSL2 Ubuntu)

```bash

cd projects/leds-ON

yosys -p "synth_ice40 -top top -json leds_on.json" leds_on.v

nextpnr-ice40 --up5k --package sg48 --json leds_on.json --pcf leds_on.pcf --asc leds_on.asc

icepack leds_on.asc leds_on.bin

```



### 2. Copy Bitstream to the Board

```bash

mpremote connect /dev/ttyACM0 cp leds_on.bin :leds_on.bin

```



### 3. Run on the FPGA

- **RAM (CRAM — fast, temporary, no flash wear):**

  ```bash

  mpremote connect /dev/ttyACM0 exec "import boot_fpga as b; b.cram('leds_on.bin')"

  ```

- **SPI Flash (persistent across power cycles):**

  ```bash

  mpremote connect /dev/ttyACM0 exec "import boot_fpga as b; b.flash('leds_on.bin')"

  ```



## Diagrams & Floorplan (Example: `rgb_mood_lamp`)



### RTL Logic Diagram (Yosys)




Generated with:

```bash

yosys -p "read_verilog top.v; hierarchy -check -top top; proc; opt; show -format svg -prefix rtl_diagram"

```



### Placed FPGA Floorplan (`nextpnr-ice40`)




Generated with:

```bash

nextpnr-ice40 --up5k --package sg48 --json rgb_mood_lamp.json --pcf pico2_ice.pcf --asc rgb_mood_lamp.asc --placed-svg floorplan.svg

```



### Interactive Floorplan Viewer (`nextpnr-ice40 --gui`)

Open the interactive iCE40UP5K die view to inspect placed tiles, `SB_IO` pads, and routed nets:

```bash

nextpnr-ice40 --gui --up5k --package sg48 --json rgb_mood_lamp.json --pcf pico2_ice.pcf --asc rgb_mood_lamp.asc

```



## Where Everything Lives

- `projects/` — Verilog projects (`leds-ON/`, `blinky_test/`, `rgb_mood_lamp/`) with `.v` source and `.pcf` pin constraints.

- `scripts/pico2-ice-usb.bat` — Windows `usbipd` auto-attach helper (press **Ctrl+C** to detach when done).

- `env.sh` — Activates local OSS CAD Suite + Python `.venv` (`mpremote`).

- `boot_fpga.py` / `main.py` — Local copies of the MicroPython scripts running on the RP2350.

- `backup/` — Saved snapshots (`main.py.orig`, `blinky_test.bin`).

- `tools/`, `repos/`, `.venv/` — Local-only folders (gitignored).



## Quick Git Reminder

SSH is already configured for WSL2 (`WSL-Ubuntu`), so no password/token is needed:

```bash

cd ~/workspaces/pico2-ice

git pull

git add -A

git commit -m "Describe your change"

git push

```



## License

MIT — see `LICENSE`.
