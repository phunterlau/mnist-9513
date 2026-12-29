#!/bin/sh
# Boot Linux in QEMU and run mnist on MNIST test images START..START+COUNT-1.
# usage: test-linux.sh VMLINUZ ROOTFS_DIR MNIST_DIR START COUNT
# VMLINUZ and ROOTFS_DIR: Alpine x86_64 netboot "vmlinuz-virt" and an unpacked minirootfs.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
mkdir -p "$work/root/img"; cp -R "$2/." "$work/root/"
cp "$here/mnist" "$work/root/mnist"; chmod +x "$work/root/mnist"
cat > "$work/root/init" <<'INIT'
#!/bin/sh
/bin/mount -t proc proc /proc
echo "KERNEL $(uname -srm)"
cd /img
for f in *; do echo "R $f $(/mnist <$f)"; done
/sbin/poweroff -f
INIT
chmod +x "$work/root/init"
python3 -I - "$3" "$work/root/img" "$4" "$5" <<'PY'
import sys
folder, out, start, count = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
images = open(folder + "/t10k-images-idx3-ubyte", "rb").read()[16:]
labels = open(folder + "/t10k-labels-idx1-ubyte", "rb").read()[8:]
for i in range(start, start + count):
    open(f"{out}/{i:05d}-{labels[i]}", "wb").write(images[i * 784:i * 784 + 784])
PY
(cd "$work/root" && find . | cpio -o -H newc 2>/dev/null | gzip -1 > ../initrd)
qemu-system-x86_64 -cpu max -m 512 -nographic -no-reboot -kernel "$1" -initrd "$work/initrd" \
  -append "console=ttyS0 quiet panic=-1 rdinit=/init" < /dev/null | tr -d '\r' > "$work/log"
grep -ao 'KERNEL .*' "$work/log"
awk '/^R /{split($2,a,"-"); n++; ok+=($3==a[2])} END{print ok+0 " correct of " n+0}' "$work/log"
