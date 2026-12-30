from machine import Pin
import ice, time

FPGA_KW = dict(
    cdone=Pin(40),
    clock=Pin(21),
    creset=Pin(31),
    cram_cs=Pin(5),
    cram_mosi=Pin(4),
    cram_sck=Pin(6),
    frequency=48,
)
FLASH_KW = dict(miso=Pin(4), mosi=Pin(7), sck=Pin(6), cs=Pin(5))

def cram(path):
    fpga = ice.fpga(**FPGA_KW)
    fpga.start()
    f = open(path, "br")
    fpga.cram(f)
    f.close()
    time.sleep_ms(50)
    print("cdone:", Pin(40, Pin.IN).value())

def flash(path, erase_bytes=4096):
    fl = ice.flash(**FLASH_KW)
    print("flash methods:", dir(fl))
    fl.erase(erase_bytes)
    f = open(path, "br")
    fl.write(f)
    f.close()
    time.sleep_ms(100)
    fpga = ice.fpga(**FPGA_KW)
    fpga.start()
    time.sleep_ms(100)
    print("cdone:", Pin(40, Pin.IN).value())
