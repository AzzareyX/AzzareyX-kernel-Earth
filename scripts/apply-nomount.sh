#!/usr/bin/env bash
# Integrasikan NoMount-Suite (hookless) ke source kernel 4.19 (Redmi 12C / earth).
# Pemakaian (dari root source kernel):
#   scripts/apply-nomount.sh /path/ke/checkout/NoMount-Suite
#
# Catatan urutan: di workflow ini SUSFS sudah diterapkan lebih dulu dan SUSFS
# juga menyunting show_map_vma() di fs/proc/task_mmu.c. README hookless meminta
# NoMount sebelum SUSFS dan melarang hunk task_mmu masuk lewat fuzz. Karena
# hunk itu tidak bisa lagi cocok utuh setelah SUSFS, hunk tersebut dipasang
# terpisah dengan anchor eksak (bukan fuzz): hasil akhirnya identik dengan
# urutan resmi NoMount-lalu-SUSFS.
set -euo pipefail

NM_ROOT=${1:?usage: $0 /path/ke/checkout/NoMount-Suite}
NM=$NM_ROOT/hookless
PATCH_INT=$NM/patches/nomount_kernel_integration.patch
# 4.9-5.4 (termasuk 4.19): FIONREAD ada di file_ioctl(), bukan do_vfs_ioctl().
PATCH_SIZE=$NM/patches/nomount_fionread_file_ioctl.patch

for f in "$PATCH_INT" "$PATCH_SIZE" "$NM/src/nomount.c" "$NM/src/nomount.h"; do
    [ -f "$f" ] || { echo "error: $f tidak ada" >&2; exit 1; }
done
[ -f fs/proc/task_mmu.c ] && [ -f fs/xattr.c ] && [ -f fs/ioctl.c ] && [ -f fs/locks.c ] \
    || { echo "error: jalankan dari root source kernel" >&2; exit 1; }

# 1. Semua hunk kecuali task_mmu.c.
git apply --exclude=fs/proc/task_mmu.c --whitespace=nowarn "$PATCH_INT"

# 2. Hunk task_mmu.c: sisipkan tepat setelah `ino = inode->i_ino;` di
#    show_map_vma(), memakai teks persis dari patch resmi.
python3 - "$PATCH_INT" <<'PY'
import sys
from pathlib import Path

patch = Path(sys.argv[1]).read_text().splitlines()
block, inside = [], False
for line in patch:
    if line.startswith('diff --git '):
        inside = line.endswith(' b/fs/proc/task_mmu.c')
        continue
    if not inside or line.startswith(('@@', '---', '+++')):
        continue
    if line.startswith('+'):
        block.append(line[1:])

if not block:
    sys.exit('hunk task_mmu.c tidak ditemukan di patch NoMount')

path = Path('fs/proc/task_mmu.c')
text = path.read_text()
anchor = '\t\tino = inode->i_ino;\n'
count = text.count(anchor)
if count != 1:
    sys.exit(f'anchor show_map_vma muncul {count}x (harus 1); task_mmu.c tidak dikenali')

text = text.replace(anchor, anchor + '\n'.join(block) + '\n', 1)
path.write_text(text)
PY

# 3. Size hooks 4.19: FIONREAD, FIOQSIZE, dan flock SEEK_END.
patch -p1 --fuzz=0 --batch < "$PATCH_SIZE"

# 4. Engine in-tree.
cp "$NM/src/nomount.c" "$NM/src/nomount.h" fs/

# 5. Verifikasi hasil.
grep -q 'config NOMOUNT' fs/Kconfig
grep -q 'obj-$(CONFIG_NOMOUNT) += nomount.o' fs/Makefile
test -f fs/nomount.c && test -f fs/nomount.h
grep -q 'vfs_map_meta_override(inode, &dev, &ino);' fs/proc/task_mmu.c
grep -q 'nm_inode_hidden_from_caller(inode)' fs/xattr.c
grep -q 'nm_fionread_isize(filp, inode)' fs/ioctl.c
grep -q 'nm_lock_eof(filp)' fs/locks.c

echo "NoMount-Suite hookless terpasang (engine in-tree, CONFIG_NOMOUNT)"
