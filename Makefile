# Compiler & linker
ASM           = nasm
LIN           = ld
CC            = gcc

# Directory
SOURCE_FOLDER = src
OUTPUT_FOLDER = bin
ISO_NAME      = HuTaOS
DISK_NAME     = storage

# Flags
WARNING_CFLAG = -Wall -Wextra -Werror
DEBUG_CFLAG   = -fshort-wchar -g
STRIP_CFLAG   = -nostdlib -fno-stack-protector -nostartfiles -nodefaultlibs -ffreestanding
CFLAGS        = $(DEBUG_CFLAG) $(WARNING_CFLAG) $(STRIP_CFLAG) -m32 -c -I$(SOURCE_FOLDER)
AFLAGS        = -f elf32 -g -F dwarf
LFLAGS        = -T $(SOURCE_FOLDER)/linker.ld -melf_i386

C_SOURCES := $(shell find $(SOURCE_FOLDER) -name "*.c")
C_OBJECTS := $(patsubst $(SOURCE_FOLDER)/%.c, $(OUTPUT_FOLDER)/src/%.o, $(C_SOURCES))

run: all
	@qemu-system-i386 -s -drive file=$(OUTPUT_FOLDER)/$(DISK_NAME).bin,format=raw,if=ide,index=0,media=disk -cdrom $(OUTPUT_FOLDER)/$(ISO_NAME).iso
all: build
build: iso
clean:
	rm -rf *.o *.iso $(OUTPUT_FOLDER)/kernel

disk:
	@qemu-img create -f raw $(OUTPUT_FOLDER)/$(DISK_NAME).bin 512M

kernel: $(C_OBJECTS) $(OUTPUT_FOLDER)/kernel-entrypoint.o $(OUTPUT_FOLDER)/intsetup.o
	@$(LIN) $(LFLAGS) $(C_OBJECTS) $(OUTPUT_FOLDER)/kernel-entrypoint.o $(OUTPUT_FOLDER)/intsetup.o -o $(OUTPUT_FOLDER)/kernel
	@echo Linking object files and generate elf32...

$(OUTPUT_FOLDER)/kernel-entrypoint.o: $(SOURCE_FOLDER)/kernel-entrypoint.s
	@$(ASM) $(AFLAGS) $< -o $@

$(OUTPUT_FOLDER)/intsetup.o: $(SOURCE_FOLDER)/c/interrupt/intsetup.s
	@$(ASM) $(AFLAGS) $< -o $@

$(C_OBJECTS): $(OUTPUT_FOLDER)/src/%.o: $(SOURCE_FOLDER)/%.c
	@mkdir -p $(dir $@)
	@$(CC) $(CFLAGS) $< -o $@

iso: kernel
	@mkdir -p $(OUTPUT_FOLDER)/iso/boot/grub
	@cp $(OUTPUT_FOLDER)/kernel     $(OUTPUT_FOLDER)/iso/boot/
	@cp other/grub1                 $(OUTPUT_FOLDER)/iso/boot/grub/
	@cp $(SOURCE_FOLDER)/menu.lst   $(OUTPUT_FOLDER)/iso/boot/grub/
	@cd $(OUTPUT_FOLDER) && genisoimage -R \
		-b boot/grub/grub1 \
		-no-emul-boot \
		-boot-load-size 4 \
		-A "$(ISO_NAME)" \
		-input-charset utf-8 \
		-quiet \
		-boot-info-table \
		-o $(ISO_NAME).iso iso
	@rm -r $(OUTPUT_FOLDER)/iso/