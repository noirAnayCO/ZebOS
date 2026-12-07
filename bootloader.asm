; Stuck in REAL MODE(16-bit mode)
; GOAL: Switch to 32-bit for basic initialisation

[bits 16] ; Tell NASM(Assembler) to generate code designed for 16-bit proccessing for now on
[org 0x7c00] ; The BIOS loads 512 bytes from disk and drops it in address 0x7c00 in RAM. So telling the assembler the origin
   
;  WE going to delete all of the bootloader and then we going to rebuild the GDT onther time

boot_start:
    cli ; Clears interrupt flag this ensures that the cpu doesn't get interrupted and pauses maskable interupts(interrupts that can be avoided) where as inmaskable intterupts can't be avoided)
    cld                     ; Clear direction flag (forward string ops)
    xor ax, ax
    ; Now setting all to zero
    ;CS 	Code Segment (Dont, this is the program itself)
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

    mov sp, 0x7C00 ; Sets the top of the stack to the orig

    lgdt[get_description]   ; making the GDT being ready with description
    
    ; Clear memory on 0x4000 for space for the kernel
    mov di, 0x4000 
    mov cx, 256
    xor al, al
    rep stosb
    
    ; Load 16 Sectors (8KB) from Disk (Sector 2+) into RAM at 0x8000
    sti                     ; Temporarily enable interrupts for BIOS Disk I/O
    mov ax, 0x0210          ; AH = 0x02 (Read Sectors), AL = 0x10 (16 sectors = 8KB)
    mov cx, 0x0002          ; CH = 0 (Cylinder 0), CL = 2 (Start at Sector 2, right after MBR)
    mov dx, bp              ; Restore BIOS drive number into DL
    xor dh, dh              ; DH = 0 (Head 0)
    mov bx, 0x8000          ; Destination buffer: ES:BX = 0x0000:0x8000
    int 0x13                ; Execute BIOS Disk Read

    mov eax, cr0
    or eax, 1
    mov cr0, eax

    ;Enabling A20 gate
    in al, 0x92
    or al, 2
    and al, 0xFE            ; Ensure bit 0 (System Reset) stays 0!
    out 0x92, al
    jmp 0x08:Protecting_mode_enable

; ==============================================================================
; 32-bit Global Descriptor Table (GDT)
; ==============================================================================
align 8
gdt_start:
    dq 0x0000000000000000   ; 0x00: Null Descriptor (Mandatory)
    dq 0x00CF9A000000FFFF   ; 0x08: 32-bit Code (Base=0, Limit=4GB, RX, 32-bit)
    dq 0x00CF92000000FFFF   ; 0x10: 32-bit Data (Base=0, Limit=4GB, RW, 32-bit)
gdt_end:

gdt_descriptor:
    dw gdt_end - gdt_start - 1
    dd gdt_start


; ==============================================================================
; 32-bit Protected Mode Entry
; ==============================================================================
[bits 32]
    ; 1. Clean 12KB for 64-bit Page Tables at 0x10000 (PML4), 0x11000 (PDPT), 0x12000 (PD)
    mov edi, 0x10000
    xor eax, eax
    mov ecx, 3072               ; 3072 * 4 = 12,288 bytes (12KB)
    rep stosd

    ; 2. Link PML4[0] -> PDPT (0x11000) & PDPT[0] -> PD (0x12000)
    mov dword [0x10000], 0x11003    ; Present | RW
    mov dword [0x11000], 0x12003    ; Present | RW

    ; 3. Map first 100 x 2MB Huge Pages (0x00000000 - 0x0C7FFFFF = 200MB) in PD (0x12000)
    ;    Covers 0x7C00 (MBR), 0x8000 (Stage 2), 0x10000 (Page Tables), and 0x100000+ (Kernel)!
    mov edx, 0x12000            ; PD base address
    mov eax, 0x00000083         ; Base 0x0 | Present(1) | RW(2) | 2MB Page Size(0x80)
    mov ecx, 100                ; 100 entries * 2MB = 200MB

loop_PD_entries:
    mov dword [edx], eax
    add edx, 8                  ; Next 8-byte PDE
    add eax, 0x00200000         ; Advance +2MB per entry!
    dec ecx
    jnz loop_PD_entries         ; Valid NASM syntax

    ; 4. Load PML4 Base (0x10000) into CR3 BEFORE enabling Paging
    mov eax, 0x10000
    mov cr3, eax

    ; 5. Enable PAE(5), PGE(7), UMIP(11), VMXE(13), FSGSBASE(16), SMEP(20), SMAP(21) in CR4
    mov eax, cr4
    or  eax, 0x003128A0
    mov cr4, eax

    ; 6. Enable Long Mode (LME=8), No-Execute (NXE=11), and SYSCALL (SCE=0) in IA32_EFER
    mov ecx, 0xC0000080
    rdmsr
    or  eax, 0x00000901
    wrmsr

    ; 7. NOW enable Paging (PG=31) & Write-Protect (WP=16) in CR0!
    mov eax, cr0
    and eax, 0x9FFBFFF3         ; Clear EM(2), TS(3), AM(18), NW(29), CD(30)
    or  eax, 0x80010033         ; Set PG(31), WP(16), NE(5), ET(4), MP(1), PE(0)
    mov cr0, eax

    ; 8. Now that CR0.WP=1, enable Bit 23 (CET) in CR4 (Total = 0x00B128A0)
    mov eax, cr4
    or  eax, 0x00800000
    mov cr4, eax

    ; 4. Far Jump to 64-bit Code Segment (Selector 0x08 with L=1, D=0 in GDT)
    jmp 0x08:long_mode_64_entry

    long_mode_64_entry:



times 510-($-$$) db 0
dw 0xAA55
