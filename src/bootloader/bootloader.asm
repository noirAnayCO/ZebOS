; Stuck in REAL MODE(16-bit mode)
; GOAL: Switch to 32-bit for basic initialisation
; Progress:
;  - Enabled A20 line

[bits 16] ; Tell NASM(Assembler) to generate code designed for 16-bit proccessing for now on
[org 0x7c00] ; The BIOS loads 512 bytes from disk and drops it in address 0x7c00 in RAM. So telling the assembler the origin

boot_start: 
    xor ax, ax ; Sets ax to 0

    ; Now we setup temporary stack and segments
    ; Now setting all to zero
    ;CS 	Code Segment (Don't, this is the program itself)
    ;DS 	Data Segment
    ;ES 	Extra Segment
    ;SS 	Stack Segment
    ;FS 	General Purpose F Segment
    ;GS 	General Purpose G Segment

    mov ds, ax
    mov es, ax
    mov ss, ax
    mov fs, ax
    mov gs, ax

    mov sp, 0x7c00 ; Sets the top of the stack to the orig

    ; Clear memory on 0x4000 for space for the kernel
    mov di, 0x4000
    mov cx, 256
    xor al, al
    cld ; clearing distination flags to make rep stosb for a garuntied to count
        ; to forward
    rep stosb

    ; Clearing the screen
    ;
    ; So, to clear the screen, I am gonna use the set video mode function in
    ; BIOS (AX=0x0003, intrrupt 0x10). Whenever BIOS sets or resets video mode,
    ; apparently, it clears the entire video buffer and reset cursor to (0, 0)
    ;
    ; NOTE: Because it re initializes the VGA hardware, it can cause a slight
    ; screen flicker on real hardware and resets any custom text colors, cursor
    ; shapes, or custom fonts which might've been loaded.
    ; But, ig, mostly in a bootloader, this dosen't matter.
    mov ax, 0x0003
    int 0x10

    ; Enabling A20 Line
    ;
    ; A20 Line is veryyy important before jumping to protected mode cuz it
    ; allows the CPU to access memory >1MB.
    in al, 0x92 ; this reads 1 byte from hardware IO port 0x92 into AL. Port
                ; 0x92 is the SYSTEM CONTROL PORT A on the motherboard which
                ; controls the fast A20 gate and all
    or al, 2 ; this will set bit 1 to 1 (00000010). Bit 1 of the port 0x92 is
             ; the A20 switch --- 1=on, 0=off
    out 0x92, al ; writing back the updated (enabled the A20 switch) back to
                 ; the oroginal port


    ; NOTE: Things like keyboard presses are sent to the cpu for processing which is sent as a interrupt
    cli ; Clears interrupt flag this ensures that the cpu doesn't get interrupted and pauses maskable interupts(interrupts that can be avoided) where as inmaskable intterupts can't be avoided)

    ; jmp boot_hang ; do ts when other functions comes in middle

; hanging the CPU, else the code will continusly execute even after end. Just
; for safty
boot_hang:
    cli ; clearing the intrrupts
    hlt ; now CPU will halt and most lekely it'll halt forever
    jmp boot_hang ; but if SOMEHOW it escape halt, peating ts cycle again,
                  ; keeping the CPU always in sleep

; msg_loading:            db 'Loading...', ENDL, 0
; msg_read_failed:        db 'Read from disk failed!', ENDL, 0
; msg_kernel_not_found:   db 'KERNEL.BIN file not found!', ENDL, 0
; file_kernel_bin:        db 'KERNEL  BIN'
; kernel_cluster:         dw 0

times 510-($-$$) db 0
dw 0xAA55
