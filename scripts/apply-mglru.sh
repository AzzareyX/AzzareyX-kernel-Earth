#!/usr/bin/env bash
# Pasang backport MGLRU 4.19.325 + prasyarat swap-cache shadow.
#
# Pemakaian: scripts/apply-mglru.sh <kernel-dir> <mglru-patch-dir>
#
# Kalau HEAD adalah merge commit (mis. hasil merge CIP/ST ke earth), patch
# diterapkan dulu di parent earth, lalu di-cherry-pick ke HEAD. Ini membuat
# 3-way merge punya base blob yang lengkap, termasuk file yang sudah diubah
# prasyarat swap-cache shadow.
set -euo pipefail

KERNEL_DIR="${1:?pemakaian: $0 <kernel-dir> <mglru-patch-dir>}"
PATCH_DIR="${2:?pemakaian: $0 <kernel-dir> <mglru-patch-dir>}"

cd "$KERNEL_DIR"

PATCH_SHADOW="$PATCH_DIR/0001-mm-swapcache-shadow-entries.patch"
PATCH_MGLRU="$PATCH_DIR/0002-mglru-4.19.325.patch"

apply_series() {
	if git apply --index --whitespace=nowarn "$PATCH_SHADOW"; then
		:
	else
		echo "::error::Gagal memasang $(basename "$PATCH_SHADOW")"
		return 1
	fi

	if git apply --index --whitespace=nowarn "$PATCH_MGLRU"; then
		:
	else
		echo "::error::Gagal memasang $(basename "$PATCH_MGLRU")"
		return 1
	fi
}

# Selesaikan konflik cherry-pick yang sudah diketahui.
resolve_known_conflicts() {
	local unresolved=0
	local path

	while IFS= read -r path; do
		case "$path" in
		mm/vmscan.c)
			# Konflik delete-vs-modify: CIP mengubah cond_resched()
			# menjadi cond_resched_tasks_rcu_qs() di loop lama yang
			# memang dihapus MGLRU. Ambil sisi MGLRU.
			git checkout --conflict=diff3 -- "$path"
			python3 - "$path" <<'PY'
import re
import sys

path = sys.argv[1]
text = open(path, encoding="utf-8", errors="surrogateescape").read()
block = re.compile(
    r"(?ms)^<<<<<<< [^\n]*\n(.*?)^\|\|\|\|\|\|\| [^\n]*\n(.*?)^=======\n(.*?)^>>>>>>> [^\n]*\n"
)


def resolve(match):
    ours, base, theirs = match.groups()
    # Hanya konflik yang dikenal: base satu baris cond_resched...,
    # sisi MGLRU berisi kode tier refs.
    if base.strip().startswith("cond_resched") and "LRU_REFS_FLAGS" in theirs:
        return theirs
    return match.group(0)


text = block.sub(resolve, text)
if "<<<<<<<" in text:
    sys.exit(1)
open(path, "w", encoding="utf-8", errors="surrogateescape").write(text)
PY
			git add -- "$path"
			echo "konflik $path diselesaikan (ambil sisi MGLRU)"
			;;
		*)
			echo "::error::Konflik belum tertangani: $path"
			unresolved=1
			;;
		esac
	done < <(git diff --name-only --diff-filter=U)

	return "$unresolved"
}

# Skenario normal di workflow: HEAD adalah merge CIP/ST ke earth.
ORIG_HEAD_SHA="$(git rev-parse HEAD)"
BASE_PARENT="$(git rev-parse HEAD^1 2>/dev/null || true)"

if [ -n "$BASE_PARENT" ] && git merge-base --is-ancestor "$BASE_PARENT" HEAD; then
	echo "==> HEAD merge terdeteksi; backport di parent ${BASE_PARENT:0:12} lalu cherry-pick"
	TMP_BRANCH="mglru-backport-$$"

	git checkout -q -B "$TMP_BRANCH" "$BASE_PARENT"
	apply_series
	git add -A
	git -c user.email=build@github-actions -c user.name="GitHub Actions" \
		commit -q -m "mglru: backport 4.19.325 (LRU_GEN)"

	MGLRU_COMMIT="$(git rev-parse HEAD)"
	git checkout -q "$ORIG_HEAD_SHA"

	if ! git -c user.email=build@github-actions -c user.name="GitHub Actions" \
		cherry-pick -x "$MGLRU_COMMIT"; then
		resolve_known_conflicts || {
			echo "::error::Cherry-pick MGLRU gagal; konflik belum terselesaikan."
			git cherry-pick --abort || true
			git branch -D "$TMP_BRANCH" || true
			exit 1
		}
		git -c user.email=build@github-actions -c user.name="GitHub Actions" \
			cherry-pick --continue --no-edit
	fi

	git branch -D "$TMP_BRANCH" || true
else
	echo "==> HEAD bukan merge commit; menerapkan patch berurutan"
	apply_series
fi

# Sanity check hasil akhir.
grep -q 'config LRU_GEN' mm/Kconfig
grep -q 'lru_gen_change_state' mm/vmscan.c
test -f Documentation/vm/multigen_lru.rst

echo "MGLRU 4.19.325 berhasil dipasang"
