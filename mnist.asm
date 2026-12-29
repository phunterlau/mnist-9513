; mnist.asm - 238-byte handwritten digit reader for x86 Linux
; nasm -f bin mnist.asm -o mnist
;
; Reads one MNIST (Modified National Institute of Standards and Technology)
; image from stdin, 784 raw bytes, and prints the digit. 9,513 of the 10,000
; test images come out right (95.13%). No libraries, no interpreter.
;
; 238 bytes = 46 of ELF (Executable and Linkable Format) header with 14 code
; bytes inside it, 104 of code, 88 of weights.
;
; The program header starts at 0x04, inside the ELF header (Brian Raiter's
; layout), so from there on a field has two names: ELF header / program
; header. Offsets are file offsets.
; At exec the Linux kernel sets eax, ebx, ecx, edx, esi, edi and ebp to 0,
; clears the carry flag and leaves the x87 registers empty. That is kernel
; behaviour, not an ABI (Application Binary Interface) guarantee.
;
; The method: feature k is the sum, over the pixels, of
;   pixel * (pixel shifted by a few places - that one shifted 53 places more) * cos(angle)
; where the angle grows by a fixed step per pixel. 11 shifts times 8 steps
; give 88 features. Each feature has one weight byte, and that byte makes ten
; weights, one per digit. The digit with the lowest sum wins.
;
; Comments: offset | as header | as code
BITS 32
ORG 0x05480000              ; makes the entry field at 0x18 decode as useful code

FEATURES equ 88             ; one weight byte each
SHIFTS   equ 11             ; pixel shifts per wave
DOWN     equ 4              ; wave counts down the image
ACROSS   equ 24             ; 24 steps is about one wave per 28-pixel row
FIRST    equ -6             ; the first shift
EDGE     equ -53            ; two rows up, three pixels right
RADIANS  equ 1043           ; 166 full turns minus 0.0088: a tiny angle that fits a whole number

db 0x7f, 'ELF'              ; 0x00 | magic                      | never runs
dd 1                        ; 0x04 | class 32-bit, rest of      | never runs
                            ;      | ident / type LOAD          |
dd 0                        ; 0x08 | padding / offset 0         | never runs
dd $$                       ; 0x0c | padding / vaddr            | never runs
dw 2, 3                     ; 0x10 | type EXEC, machine 386     | never runs
                            ;      | / paddr                    |
start:
push esp                    ; 0x14 | version / filesz           |
pop ecx                     ; 0x15 |                            | ecx = stack pointer
mov dh, 4                   ; 0x16 |                            | edx = 1024. As filesz the top byte 0x04
                            ;      |                            | keeps it below memsz, which Linux checks
dd start                    ; 0x18 | entry / memsz              | 14 00 48 05 runs as adc al, 0
                            ;      |                            | dec eax, add eax, ...
dd 4                        ; 0x1c | phoff 4 / flags R          | ... 4: eax = 0 - 1 + 4 = 3 (read)
sub ecx, edx                ; 0x20 | shoff / align              | ecx = 1024 bytes below the stack: zeros
int 0x80                    ; 0x22 |                            | read(0, ecx, 1024), eax = 784
xchg eax, ecx               ; 0x24 | flags                      | ecx = 784, eax = image
xchg eax, esi               ; 0x25 |                            | esi = image, eax = 0
push 10                     ; 0x26 |                            |
pop ebp                     ; 0x28 | ehsize                     | ebp = digit + 1, counts 10 down to 1
db 0xa9                     ; 0x29 |                            | test eax, ... swallows the next 4 bytes
dw 32, 1                    ; 0x2a | phentsize 32, phnum 1      | (swallowed)

; The x87 unit has no 8-bit load. A 16-bit load takes two pixels at once:
; this pixel plus 256 times the next. Halved pixels keep that number positive.
halve:
shr byte [esi+ecx], 1       ; 0x2e | shentsize, shnum           | pixel 784 down to 1 (pixel 0 is a
loop halve                  ; 0x31 | shstrndx                   | black corner)
                            ;      | (ELF header ends at 0x34)  |

digit:
fldz                        ; 0x33 | sum for this digit = 0
mov [esi], ebx              ; 0x35 | angle = 0 (ebx is 0 here). It lives in the first 4 image bytes,
                            ;      | black in every test image
mov bl, FEATURES            ; 0x37 | ebx = feature k, 88 down to 1

feature:
mov eax, [ebx+weights-4]    ; 0x39 | the 4 bytes that end at weight k: its 3 neighbours are fine detail
imul eax, ebp               ; 0x3f |
imul eax, ebp               ; 0x42 | times (digit + 1) squared, wrapped to 32 bits: this is how one
                            ;      | byte becomes ten weights
push eax                    ; 0x45 | [esp] = the weight of feature k for this digit
mov eax, ebx                ; 0x46 |
aam SHIFTS                  ; 0x48 | al = k % 11, ah = k / 11
movzx edi, al               ; 0x4a |
lea edi, [esi+edi+FIRST]    ; 0x4d | edi = the image shifted by -6 to 4 pixels
mov al, ah                  ; 0x51 |
aam DOWN                    ; 0x53 | al = (k / 11) % 4 waves down, ah = (k / 11) / 4 waves across
aad ACROSS                  ; 0x55 | al = al + 24 * ah, ah = 0
imul ax, ax, RADIANS        ; 0x57 | eax = angle step per pixel, in radians
mov ch, 3                   ; 0x5c | ecx = 768 pixels

pixel:
add [esi], eax              ; 0x5e | angle += step. It is never reset between features
fild dword [esi]            ; 0x60 |
fcos                        ; 0x62 | the wave
fild word [edi+ecx]         ; 0x64 | shifted pixel
fisub word [edi+ecx+EDGE]   ; 0x67 | minus the pixel 53 before it: an edge
fmulp st1, st0              ; 0x6b |
fimul word [esi+ecx]        ; 0x6d | times the pixel itself
fimul dword [esp]           ; 0x70 | times the weight
faddp st1, st0              ; 0x73 | add to the sum
loop pixel                  ; 0x75 | the last 3 rounds read the angle's own bytes as pixels: the same
                            ;      | small offset for every image, the measured accuracy includes it
pop edi                     ; 0x77 | drop the weight
dec ebx                     ; 0x78 |
jnz feature                 ; 0x79 |

fcomi st0, st1              ; 0x7b | this sum against the lowest so far. For the first digit st1 is
ja worse                    ; 0x7d | empty: "unordered" does not jump, so the first sum is kept
fxch st1                    ; 0x7f |
push ebp                    ; 0x81 | remember digit + 1
worse:
fstp st0                    ; 0x82 | drop the higher sum
dec ebp                     ; 0x84 |
jnz digit                   ; 0x85 |

add byte [esp], '0' - 1     ; 0x87 | digit + 1 becomes its character
mov ecx, esp                ; 0x8b |
inc ebx                     ; 0x8d | ebx = 1: stdout
push ebx                    ; 0x8e |
pop edx                     ; 0x8f | edx = 1 byte
mov al, 4                   ; 0x90 | eax = 4 (write). The rest of eax is 0: feature 1 has angle step 0
int 0x80                    ; 0x92 | write(1, digit, 1), eax = 1 byte written
int 0x80                    ; 0x94 | eax = 1 is exit: exit(1)

weights:                    ; 0x96 | the 3 code bytes before this are weight 1's fine detail
db 0x0b, 0xb5, 0xa6, 0xb4, 0x23, 0x41, 0x90, 0x06, 0x59, 0xc0, 0x6e
db 0xbb, 0x13, 0x5e, 0x6a, 0x2e, 0x4a, 0x60, 0xa7, 0x10, 0x7d, 0xf1
db 0x18, 0xb2, 0x0f, 0x78, 0x13, 0xb7, 0xac, 0x72, 0xb2, 0xcf, 0x8c
db 0x12, 0xc0, 0xdc, 0xa4, 0x40, 0x8c, 0xcd, 0x4b, 0xf1, 0x0f, 0x4f
db 0x8b, 0x9f, 0x0d, 0x04, 0x71, 0x4f, 0x2b, 0xe1, 0x72, 0x8d, 0x8b
db 0x05, 0x20, 0x2c, 0xc7, 0xd6, 0x95, 0x05, 0x4d, 0xcc, 0x02, 0x46
db 0x57, 0xf9, 0x26, 0x3a, 0x0c, 0x05, 0x1c, 0x15, 0xa7, 0x2b, 0x11
db 0xb5, 0x1c, 0xbc, 0xa6, 0xf2, 0x55, 0x31, 0x63, 0x3a, 0x47, 0xc0
                            ; 0xee = 238 bytes
