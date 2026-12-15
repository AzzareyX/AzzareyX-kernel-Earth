#!/usr/bin/env bash
# Pasang backport MGLRU 4.19.325 + prasyarat swap-cache shadow.
#
# Pemakaian: scripts/apply-mglru.sh <kernel-dir> <mglru-patch-dir>
set -euo pipefail

KERNEL_DIR="${1:?pemakaian: $0 <kernel-dir> <mglru-patch-dir>}"
PATCH_DIR="${2:?pemakaian: $0 <kernel-dir> <mglru-patch-dir>}"

cd "$KERNEL_DIR"

apply_patch() {
	local patch="$1"

	echo "==> $(basename "$patch")"

	# Idempotensi: lewati kalau patch sudah terpasang.
	if git apply --reverse --check --whitespace=nowarn "$patch" 2>/dev/null; then
		echo "    sudah terpasang, dilewati"
		return 0
	fi

	if git apply --whitespace=nowarn "$patch"; then
		return 0
	fi

	echo "    git apply gagal; mencoba 3-way merge"
	if git apply --3way --whitespace=nowarn "$patch"; then
		return 0
	fi

	echo "::error::Gagal memasang $(basename "$patch") (konflik 3-way)."
	echo "Periksa file dengan marker konflik (git status), lalu selesaikan manual."
	return 1
}

apply_patch "$PATCH_DIR/0001-mm-swapcache-shadow-entries.patch"
apply_patch "$PATCH_DIR/0002-mglru-4.19.325.patch"

# Sanity check hasil akhir.
grep -q 'config LRU_GEN' mm/Kconfig
grep -q 'lru_gen_change_state' mm/vmscan.c
test -f Documentation/vm/multigen_lru.rst

echo "MGLRU 4.19.325 berhasil dipasang"
