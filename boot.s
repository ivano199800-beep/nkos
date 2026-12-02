use16
org 0x7c00
jmp _start
_start:
	xor ax , ax
	mov ss , ax
	mov ds , ax
	mov es , ax
	mov sp , 0x7c00


	cli
	lgdt [gdtr]
	mov eax , cr0
	or al , 1
	mov cr0 , eax
	jmp 0x8:prot

times 0x1000 db 0
use32
prot:
        mov eax , 0x10
        mov ss , ax
        mov ds , ax
        mov es , ax
        mov fs , ax
        mov gs , ax
	xor eax , eax
	mov cr3 , eax
        mov esp , 0x10000
	
	mov ebx , 0xb8000
	mov ecx , 0
	mov eax , (80 * 25 * 2)
.loop:
	cmp ecx , eax
	ja .t
	lea edx , [ebx + ecx]
	mov byte [edx] , ' '
	add ecx , 2
	jmp .loop
.t:
        mov edi , 0x1000
        mov ecx , 0x7000 / 4
        xor eax , eax
        rep stosd

        mov dword [0x1000] , 0x2003
        mov dword [0x2000] , 0x3003

        mov dword [0x3000] , 0x4003
        mov dword [0x3008] , 0x5003
        mov dword [0x3010] , 0x6003
        mov dword [0x3018] , 0x7003

        xor eax , eax
        mov ebx , 0x4000
        mov edx , 4

.pt:
        mov ecx , 512

.map:
        mov esi , eax
        or esi , 0x3
        mov [ebx] , esi

        add eax , 0x1000
        add ebx , 8

        loop .map

        dec edx
        jnz .pt

        mov eax , 0x1000
        mov cr3 , eax

        mov ecx , 0xC0000080
        rdmsr
        or eax , (1 shl 8)
        wrmsr

      
        mov eax , cr4
        or eax , (1 shl 5)
        mov cr4 , eax

        mov eax , cr0
        or eax , (1 shl 31) or 1
        mov cr0 , eax

        jmp 0x18:long_
use64
long_:
	mov byte [0xb8000] , 'L'
	; LONG MODE
	; figure out how to enumerate devices and load the kernel from boot rom then maybe the drivers in the primary drive
	
	xor rax , rax
	mov rbx , rax
	mov rcx , rax
	mov rdx , rax
	mov rsi , rax
	mov rdi , rax
	mov r9  , rax
	mov r10 , rax
	mov r11 , rax

FIND_EBDA:
	mov bx , [0x40e]
	shl rbx , 4
	cmp rbx , 0x40000
	ja OTHER
	mov rbx , 0xe0000
.loop:
	cmp rbx , 0xfffff
	ja hang
	call COMPARE
	test rax, rax
	jnz eas
	add rbx , 16
	jmp .loop

OTHER:
.loop:
        cmp rbx , 0xfffff
        ja hang
        call COMPARE
	test rax , rax
	jnz eas
        add rbx , 16
        jmp .loop


COMPARE:
        mov rax , [rbx]
	mov rcx , 'RSD PTR '
	cmp rax , rcx
	jne .fail
        mov rax , 1
        ret

.fail:
        xor rax , rax
        ret

eas:
	; it somehow got this convolouted
	mov byte [0xb8000] , 'A'
	
	movzx rax , byte [rbx + 15]
	cmp al , 2
	jb hang ; il deal with the other later
	mov rax , [rbx + 24]
	mov byte [0xb8000] , 'X'
	cmp dword [rax] , 'XSDT'
	jne hang
	mov byte [0xb8000] , 'D'
	mov ecx , [rax + 4]
	cmp rcx , 44
	jb hang
	
	add rax , rcx
	sub rax , 8
	sub rcx , 36
	shr rcx , 3
	mov byte [0xb8000] , 'M'
FIND_MCFG:
	test rcx , rcx
	jz hang
	mov rdx , [rax]
	cmp dword [rdx] , 'MCFG'
	je .found
	sub rax , 8
	dec rcx
	jmp FIND_MCFG
.found:
	mov byte [0xb8000] , 'H'
	jmp success
hang:
	mov byte [0xb8002] , 'F'
	.loop:
	jmp .loop
success:
	mov byte [0xb8002] , 'S'
	jmp hang.loop

gdt_start:
	dq 0
	dq (0x9A shl 40) or (0xC shl 52) or 0xFFFF
	dq (0x92 shl 40) or (0xC shl 52) or 0xFFFF
	dq 0x00AF9A000000FFFF
gdt_end:

gdtr:
    dw gdt_end - gdt_start - 1
    dd gdt_start
status:
	push rax
	mov rax , [rsp + 8]
	mov byte [0xb8000] , al 
	pop rax
	ret
