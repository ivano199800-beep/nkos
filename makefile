compile:
	rm -f *.o
	gcc kernel.c -c -o kernel.o -m64 -ffreestanding -mno-red-zone -fno-stack-protector -fno-pic
	fasm inline.s
	ld -e kNell -Ttext 0x100000 kernel.o -o iso/boot/kernel.elf
image:
	fasm boot.s iso/boot/boot.bin
	hexdump iso/boot/boot.bin
	mkisofs -o nkos.iso -V NKOS -R -b boot/boot.bin -c boot/boot.catalog -no-emul-boot -boot-load-size 16 iso/
disk:
	dd if=/dev/zero of=disk.img bs=512 count=1024000 status=progress
run:
	qemu-system-x86_64 -drive file=nkos.iso,format=raw,media=cdrom,if=ide,index=2 -boot order=d -drive format=raw,file=disk.img -m 1024 -monitor stdio -no-reboot -no-shutdown -machine q35,acpi=on
