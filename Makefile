# inputs
AS = nasm

# bootloader
BOOTLOADER_SRC = src/bootloader/bootloader.asm

# QEMU Emulation Flags (only if testing from QEMu)
QEMU = qemu-system-x86_64
QEMU_EXTRA_FLAGS = # yet no flags...

# outputs
OUTPUT_DIR = img
TARGET = $(OUTPUT_DIR)/ZebOS.img

all:
	@mkdir -p $(OUTPUT_DIR) # making the output directory if it dosent exist

	# NOTE: Curruntly, I am just assembling this bootloader directly to the
	# Target. When this project gonna have a lotta files, this hard coring will
	# NOT work, so, then, change this.
	$(AS) $(BOOTLOADER_SRC) -fbin -o $(TARGET)

# will clean up the output and only keep the source code
clean:
	rm -fr $(OUTPUT_DIR)

# this will run the $(TARGET) in qemu
emulate-qemu:
	$(QEMU) $(QEMU_EXTRA_FLAGS) -hda $(TARGET)
