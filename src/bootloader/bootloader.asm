; Stuck in REAL MODE(16-bit mode)
; GOAL: Switch to 32-bit for basic initialisation

[bits 16] ; Tell NASM(Assembler) to generate code designed for 16-bit proccessing for now on
[org 0x7c00] ; The BIOS loads 512 bytes from disk and drops it in address 0x7c00 in RAM. So telling the assembler the origin

boot_start: 
        ; NOTE: Things like keyboard presses are sent to the cpu for processing which is sent as a interrupt
    cli ; Clears interrupt flag this ensures that the cpu doesn't get interrupted and pauses maskable interupts(interrupts that can be avoided) where as inmaskable intterupts can't be avoided)
    xor ax, ax ; Sets ax to 0
    
    ; Now we setup temporary stack and segments
    ; Now setting all to zero
    ;CS 	Code Segment (Don't, this is the program itself)
    ;DS 	Data Segment
    ;ES 	Extra Segment
    ;SS 	Stack Segment
    ;FS 	General Purpose F Segment
    ;GS 	General Purpose G Segment

    mov ax, ds 
    mov ax, es
    mov ax, ss
    mov ax, fs
    mov ax, gs

    mov sp, 0x7c00 ; Sets the top of the stack to the orig

    ; Clear memory on 0x4000 for space for the kernel
    mov di, 0x4000 
    mov cx, 256
    xor al, al
    rep stosb
    
    ; msg_loading:            db 'Loading...', ENDL, 0
    ; msg_read_failed:        db 'Read from disk failed!', ENDL, 0
    ; msg_kernel_not_found:   db 'KERNEL.BIN file not found!', ENDL, 0
    ; file_kernel_bin:        db 'KERNEL  BIN'
    ; kernel_cluster:         dw 0

	mov eax, 
times 510-($-$$) db 0
dw 0xAA55

