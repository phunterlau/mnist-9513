# MNIST 9513

This repository is a fork of Vuk Vuković’s [mnist-binary](https://github.com/vukvukovich/mnist-binary).
It adds a standalone C11 port of the original 229-byte x86 Linux digit reader
and a compact neural diffusion generator.

## C version

[**mnist-951.C**](mnist-951.C) embeds the original 88 trained weight bytes and
ports the same 88 image features and class scoring to C. Its source forms
**951** in ASCII art, using the shapes of three MNIST training images
(zero-based indices 19, 0, and 23). The file contains **951 characters**
excluding whitespace.

The C version uses the standard C library and math library. It accepts
consecutive 784-byte grayscale images on standard input and prints one digit
per line. It scored **9,513 out of 10,000 (95.13%)** on the MNIST test set,
matching the upstream project’s reported accuracy.

```sh
cc -x c -std=c11 -O2 mnist-951.C -lm -o mnist-c
tail -c +17 t10k-images-idx3-ubyte | ./mnist-c
```

The pipeline skips the 16-byte header of the uncompressed MNIST test image
file and streams all 10,000 images.

## Neural diffusion generator

[mnist-generate-neural-compact.c](mnist-generate-neural-compact.c) is a
**2,782-byte** standalone C11 program whose entire source spells **MNIST**.
It embeds a denoiser and decoder trained on MNIST. The program starts from
noise, runs 32 deterministic DDIM steps, and renders each requested digit
as $12 \times 12$ ASCII art.

```sh
cc -std=c11 -O2 mnist-generate-neural-compact.c -lm -o mnist-neural
./mnist-neural 9513 42
```

Pass a string of digits and an optional decimal seed for repeatable output.
The [diffusion math note](notes/neural-diffusion-math-2026-12-30.md) derives
the DDIM update and maps its coefficients to the C loop.

## Original 229-byte Linux executable

The sections below describe Vuk Vuković’s upstream assembly implementation.

This program is 229 bytes. It is an x86 Linux ELF (Executable and Linkable
Format) file that reads a picture of a handwritten digit and prints the
digit. It gets 9,513 of the 10,000 MNIST (Modified National Institute of
Standards and Technology) test images right: 95.13%.

The weights are inside the 229 bytes. There is no Python, no library and no
interpreter underneath, only the Linux kernel.

It is my answer to [Miles Cranmer's
challenge](https://x.com/MilesCranmer/status/2137236204248764563): the
smallest classifier that reaches 95% on MNIST. The entries there are smaller
(154 bytes of Python with NumPy, under 100 bytes of Jelly), but they count
only their own source, not the megabytes that run it. This one counts
everything in the file you execute.

Work in progress, smaller versions are being worked on. Sizes so far: 238
bytes, then 229 with the same weights and the same answers.

### Build and run

Needs `make` and `nasm`, and an x86 Linux to run it.

```sh
make
wc -c mnist            # 229
sha256sum mnist        # 07037263f8f644862da2f71a1e3e15a5a0dc9832d46c44843a761f8583a28b77
```

The input is one image as 784 raw bytes, the way they sit in the MNIST file
`t10k-images-idx3-ubyte` after its 16-byte header:

```sh
tail -c +17 t10k-images-idx3-ubyte | head -c 784 > first.raw
./mnist < first.raw    # prints 7
```

Good to know:

- The exit code is always 1. Exiting with 0 would cost bytes.
- Give it a file on stdin. It reads once, so a pipe that delivers the image
  in pieces would cut it short.
- It reserves about 175 MB (megabytes) of address space to start, it does
  not use them. That comes from header fields that double as code. It ran
  in a virtual machine with 512 MB.

### How it works

`mnist.asm` is the whole program, one line per instruction. Every header
byte is commented as both header field and code.

The header is the layout of my [59-byte Hello
World](https://github.com/vukvukovich/smaller-than-smallest-hello-world):
the program header sits inside the ELF header, execution starts at the
second byte of the file, and the header fields are run as instructions
instead of being jumped over. One of them, a field Linux forces to the value
1, serves as the distance of a `call`, which is how the program finds its
own weights in two bytes.

1. Read the image onto the stack and halve every pixel.
2. Compute 88 numbers ("features") from the image. Each one is a sum over
   the pixels of: the pixel, times the difference of two shifted pixels (an
   edge detector), times a cosine wave that runs across the image. There
   are 11 shifts and 8 waves, 11 x 8 = 88.
3. Each feature has one weight byte. Ten digits need ten weights per
   feature, so the byte (with its three neighbours as fine detail) is
   multiplied by 1, 4, 9 ... 100 and the overflow is thrown away. What is
   left are ten different-looking numbers from one byte.
4. Add up weight times feature for each digit. The lowest sum wins.

The cosine waves need no table and no division: the angle grows by a whole
number of radians per pixel, and 1043 radians happens to be 166 full turns
minus 0.0088. So "add 1043" means "turn by a tiny angle".

### How it was tested

`test-linux.sh` boots a real Linux kernel in QEMU (Quick Emulator) and runs
the program on test images:

```sh
./test-linux.sh VMLINUZ ROOTFS_DIR MNIST_DIR START COUNT
```

`VMLINUZ` and `ROOTFS_DIR` are the Alpine Linux x86_64 netboot kernel
(`vmlinuz-virt`) and an unpacked Alpine minirootfs. `MNIST_DIR` holds the
unpacked MNIST test files.

Result on Linux 7.3.9 for all 10,000 test images: 9,513 right. It also
starts as a user without privileges.

What that number does and does not say:

- The processor was emulated by QEMU. It has not run on a physical x86
  machine yet.
- The weights were fitted on training images only (the first 50,000). But I
  compared about ten designs on the test images along the way, so there is
  some luck in the 95.13%. The margin over 95% is 13 images.
- The code that searches for the weights is not in this repository yet.

### Credits

- Miles Cranmer for the challenge and the method: the image times its own
  edges, summed against low-frequency waves, with one byte expanded into ten
  weights.
- Yoichiro Nishimura for
  [tiny-mnist-exe](https://github.com/ynishi2014/tiny-mnist-exe), an x86
  version of that method in about one kilobyte, with a drawing surface. I
  studied its features before writing this.
- [lillycham/mnist-golf](https://github.com/lillycham/mnist-golf) for x86
  classifier code that reads its own bytes as data.
- Brian Raiter for the
  [tiny ELF work](https://www.muppetlabs.com/~breadbox/software/tiny/) all
  of this builds on. Joshua Rayton and Kikuyan for the header ideas behind
  the Hello World layout used here; details are in that repository's
  credits.

### License

MIT (Massachusetts Institute of Technology) License. See `LICENSE`.
