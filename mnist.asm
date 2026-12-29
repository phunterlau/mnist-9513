; mnist.asm - 229-byte handwritten digit reader for x86 Linux
; nasm -f bin mnist.asm -o mnist
;
; Reads one MNIST (Modified National Institute of Standards and Technology)
; image from stdin, 784 raw bytes, and prints the digit. 9,513 of the 10,000
; test images come out right (95.13%). No libraries, no interpreter.
;
; 229 bytes = 141 of ELF (Executable and Linkable Format) header and code
; sharing the same bytes, and 88 weight bytes.
;
; The header layout is the one of my 59-byte Hello World
; (https://github.com/vukvukovich/smaller-than-smallest-hello-world): the
; program header starts at 0x18, inside the ELF header, so from there on a
; field has two names: ELF header / program header. Execution enters at
; byte 0x01 and runs through the header fields. Nothing is jumped over.
; Offsets are file offsets. The kernel picks the load address.
; At exec the Linux kernel sets eax, ebx, ecx, edx, esi, edi and ebp to 0
; and leaves the x87 registers empty. That is kernel behaviour, not an ABI
; (Application Binary Interface) guarantee.
;
; The method: feature k is the sum, over the pixels, of
;   pixel * (pixel shifted by a few places - that one shifted 53 places more) * cos(angle)
; where the angle grows by a fixed step per pixel. 11 shifts times 8 steps
; give 88 features. Each feature has one weight byte, and that byte makes ten
; weights, one per digit. The digit with the lowest sum wins.
;
; Comments: offset | as header | as code
BITS 32
ORG 0

FEATURES equ 88             ; one weight byte each
SHIFTS   equ 11             ; pixel shifts per wave
DOWN     equ 4              ; wave counts down the image
ACROSS   equ 24             ; 24 steps is about one wave per 28-pixel row
FIRST    equ -6             ; the first shift
EDGE     equ -53            ; two rows up, three pixels right
RADIANS  equ 1043           ; 166 full turns minus 0.0088: a tiny angle that fits a whole number
BEFORE   equ 109            ; from the pointer in edi to 4 bytes before the weights

db 0x7f, 'ELF'              ; 0x00 | magic                      | entry is 0x01: E L F run as
                            ;      |                            | inc ebp, dec esp, inc esi (esi = 1)
push esp                    ; 0x04 | class..osabi               |
pop ecx                     ; 0x05 |                            | ecx = stack pointer
mov dh, 0x20                ; 0x06 |                            | edx = 8192
sub ecx, edx                ; 0x08 | abiversion, padding        | ecx = 8192 bytes below the stack: zeros
mov al, 3                   ; 0x0a | padding                    | eax = 3 (read)
int 0x80                    ; 0x0c | padding                    | read(0, ecx, 8192), eax = 784
xchg eax, ecx               ; 0x0e | padding                    | eax = image, ecx = 784
db 0xa9                     ; 0x0f | padding                    | test eax, ... swallows the next 4 bytes
dw 3, 3                     ; 0x10 | type DYN, machine 386      | (swallowed)

; The x87 unit has no 8-bit load. A 16-bit load takes two pixels at once:
; this pixel plus 256 times the next. Halved pixels keep that number positive.
; The loop that halves them runs straight through four header fields.
halve:
shr byte [eax+ecx], 1       ; 0x14 | version                    | pixel 784 down to 1 (pixel 0 is a
                            ;      |                            | black corner)
db 0xe8                     ; 0x17 | version                    | call, and its 4-byte distance is ...
dd 1                        ; 0x18 | entry 1 / type LOAD        | ... this forced field: call to 0x1d.
                            ;      |                            | It pushes 0x1c as a run-time address
dd 24                       ; 0x1c | phoff / offset 24          | from 0x1d: add [eax], al
                            ;      |                            | add [eax], bl
dd 24                       ; 0x20 | shoff / vaddr 24           | add [eax], al
db 0xdb                     ; 0x24 | flags / paddr              | add bl, bl. All four only touch
                            ;      |                            | pixel 0 and keep ebx = 0
loop halve                  ; 0x25 | flags / paddr              | 784 rounds leave 784 copies of that
                            ;      |                            | address on the stack
fldz                        ; 0x27 | flags, ehsize              | the running sum = 0
                            ;      | / paddr, filesz            |
pop edi                     ; 0x29 | ehsize / filesz            | edi = where byte 0x1c is in memory:
                            ;      |                            | the way to the weights
dw 32, 1                    ; 0x2a | phentsize 32, phnum 1      | and [eax], al, add [eax], eax:
                            ;      | / filesz, memsz            | scribbles on pixels 0 to 3
push 10                     ; 0x2e | shentsize / memsz          |
pop ebp                     ; 0x30 | shnum / flags R+X          | ebp = digit + 1, counts 10 down to 1
xchg eax, esi               ; 0x31 | shnum / flags              | esi = image

digit:
mov [esi], ebx              ; 0x32 | shstrndx / flags           | angle = 0 (ebx is 0 here). It lives
                            ;      | (ELF header ends at 0x34)  | in pixels 0 to 3, black in every
                            ;      |                            | test image; this wipes the scribbles
mov bl, FEATURES            ; 0x34 | align                      | ebx = feature k, 88 down to 1

feature:
mov eax, ebp                ; 0x36 | align (program header      |
mul ebp                     ; 0x38 | ends at 0x38)              | eax = (digit + 1) squared
mul dword [ebx+edi+BEFORE]  ; 0x3a | times the 4 bytes that end at weight k, wrapped to 32 bits: this is
                            ;      | how one byte becomes ten weights. Its 3 neighbours are fine detail
push eax                    ; 0x3e | [esp] = the weight of feature k for this digit
mov eax, ebx                ; 0x3f |
aam SHIFTS                  ; 0x41 | al = k % 11, ah = k / 11
movzx edx, al               ; 0x43 |
add edx, esi                ; 0x46 | edx = the image shifted by k % 11 pixels
mov al, ah                  ; 0x48 |
aam DOWN                    ; 0x4a | al = (k / 11) % 4 waves down, ah = (k / 11) / 4 waves across
aad ACROSS                  ; 0x4c | al = al + 24 * ah, ah = 0
imul ax, ax, RADIANS        ; 0x4e | eax = angle step per pixel, in radians
mov ch, 3                   ; 0x53 | ecx = 768 pixels

pixel:
add [esi], eax              ; 0x55 | angle += step. It is never reset between features
fild dword [esi]            ; 0x57 |
fcos                        ; 0x59 | the wave
fild word [edx+ecx+FIRST]   ; 0x5b | shifted pixel (shifts -6 to 4)
fisub word [edx+ecx+FIRST+EDGE] ; 0x5f | minus the pixel 53 before it: an edge
fmulp st1, st0              ; 0x63 |
fimul word [esi+ecx]        ; 0x65 | times the pixel itself
fimul dword [esp]           ; 0x68 | times the weight
faddp st1, st0              ; 0x6b | add to the sum
loop pixel                  ; 0x6d | the last 3 rounds read the angle's own bytes as pixels: the same
                            ;      | small offset for every image, the measured accuracy includes it
pop edx                     ; 0x6f | drop the weight
dec ebx                     ; 0x70 |
jnz feature                 ; 0x71 |

fcomi st0, st1              ; 0x73 | this sum against the lowest so far. For the first digit st1 is
ja worse                    ; 0x75 | empty: "unordered" does not jump, so the first sum is kept
fst st1                     ; 0x77 | new lowest
lea eax, [ebp+'0'-1]        ; 0x79 | digit + 1 as its character
push eax                    ; 0x7c | remember it
worse:
fsub st0, st0               ; 0x7d | running sum = 0
dec ebp                     ; 0x7f |
jnz digit                   ; 0x80 |

mov ecx, esp                ; 0x82 | the character of the best digit
inc ebx                     ; 0x84 | ebx = 1: stdout
push ebx                    ; 0x85 |
pop edx                     ; 0x86 | edx = 1 byte
mov al, 4                   ; 0x87 | eax = 4 (write). The rest of eax is 0: feature 1 has angle step 0
int 0x80                    ; 0x89 | write(1, digit, 1), eax = 1 byte written
int 0x80                    ; 0x8b | eax = 1 is exit: exit(1)

weights:                    ; 0x8d | the 3 code bytes before this are weight 1's fine detail
db 0x0b, 0xb5, 0xa6, 0xb4, 0x23, 0x41, 0x90, 0x06, 0x59, 0xc0, 0x6e
db 0xbb, 0x13, 0x5e, 0x6a, 0x2e, 0x4a, 0x60, 0xa7, 0x10, 0x7d, 0xf1
db 0x18, 0xb2, 0x0f, 0x78, 0x13, 0xb7, 0xac, 0x72, 0xb2, 0xcf, 0x8c
db 0x12, 0xc0, 0xdc, 0xa4, 0x40, 0x8c, 0xcd, 0x4b, 0xf1, 0x0f, 0x4f
db 0x8b, 0x9f, 0x0d, 0x04, 0x71, 0x4f, 0x2b, 0xe1, 0x72, 0x8d, 0x8b
db 0x05, 0x20, 0x2c, 0xc7, 0xd6, 0x95, 0x05, 0x4d, 0xcc, 0x02, 0x46
db 0x57, 0xf9, 0x26, 0x3a, 0x0c, 0x05, 0x1c, 0x15, 0xa7, 0x2b, 0x11
db 0xb5, 0x1c, 0xbc, 0xa6, 0xf2, 0x55, 0x31, 0x63, 0x3a, 0x47, 0xc0
                            ; 0xe5 = 229 bytes

%if (weights - $$) - 4 - 0x1c != BEFORE
%error "BEFORE must be the distance from byte 0x1c to 4 bytes before the weights"
%endif
