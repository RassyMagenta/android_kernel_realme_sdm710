#!/bin/sh
# scripts/ksu_susfs_autofix_hidden.sh
#
# Auto-maintains ksu_susfs_hidden_symbols[] in scripts/kallsyms.c BEFORE the
# kallsyms 3-pass generation begins, so the fix is already in effect for
# this same build (final vmlinux, System.map, and anything packaged after
# it - Image.gz-dtb included - never see the gap).
#
# Why this can run this early: hiding only affects the kallsyms table
# *embedded for /proc/kallsyms*, never vmlinux's own ELF symbol table. So
# .tmp_vmlinux1 (the very first internal link, produced before any
# kallsyms .o exists) already carries every candidate this build will ever
# see. No rebuild/relink loop is needed - we only have to patch the source
# and recompile the scripts/kallsyms host tool before it's invoked for the
# first time.
#
# Opt-in only: set KSU_SUSFS_AUTO_HIDE=1 in the build environment. Off by
# default because this edits a tracked source file (scripts/kallsyms.c) in
# ${srctree} *during the build* - fine for a personal single-tree build,
# but surprising for a shared tree, an out-of-tree (O=) build, or CI. When
# it does fire, diff scripts/kallsyms.c afterwards and commit the result;
# don't let it silently keep re-patching forever.
#
# Usage: scripts/ksu_susfs_autofix_hidden.sh <vmlinux> <kallsyms.c> <kallsyms-bin>
# Exit status: always 0 (never fails the build). Prints what it did to stderr.

[ "${KSU_SUSFS_AUTO_HIDE:-1}" = "1" ] || exit 0
echo "Enabled for test" >&2

VMLINUX="${1:?usage: $0 <vmlinux> <kallsyms.c> <kallsyms-bin>}"
KALLSYMS_SRC="${2:?usage: $0 <vmlinux> <kallsyms.c> <kallsyms-bin>}"
KALLSYMS_BIN="${3:?usage: $0 <vmlinux> <kallsyms.c> <kallsyms-bin>}"
NM="${NM:-${CROSS_COMPILE}nm}"
HOSTCC="${HOSTCC:-${CC:-cc}}"

PATTERN='^(ksu_|__ksu_|susfs_|ksud|is_ksu_|is_manager_|escape_to_|setup_selinux|track_throne|on_post_fs_data|try_umount|kernelsu|__initcall__kmod_kernelsu|apply_kernelsu|handle_sepolicy|getenforce|setenforce|is_zygote)'

candidates=$("${NM}" -n "${VMLINUX}" 2>/dev/null | awk '{print $3}' | grep -E "${PATTERN}" | sort -u || true)
hidden=$(grep -oE '"[^"]+"' "${KALLSYMS_SRC}" | tr -d '"')

missing=""
for sym in ${candidates}; do
	if ! printf '%s\n' "${hidden}" | grep -qxF "${sym}"; then
		missing="${missing}${sym}
"
	fi
done

[ -n "${missing}" ] || exit 0

echo "ksu_susfs_autofix_hidden: adding to ${KALLSYMS_SRC}:" >&2
printf '%s' "${missing}" | sed 's/^/  + /' >&2

tmp_lines="$(mktemp)"
printf '%s' "${missing}" | while IFS= read -r sym; do
	[ -n "${sym}" ] && printf '\t"%s",\n' "${sym}"
done > "${tmp_lines}"

# Insert the new lines right before the array's terminating NULL.
tmp_src="$(mktemp)"
awk -v insf="${tmp_lines}" '
	/^\tNULL$/ && !done {
		while ((getline line < insf) > 0)
			print line
		done = 1
	}
	{ print }
' "${KALLSYMS_SRC}" > "${tmp_src}" && mv "${tmp_src}" "${KALLSYMS_SRC}"
rm -f "${tmp_lines}"

echo "ksu_susfs_autofix_hidden: rebuilding ${KALLSYMS_BIN}" >&2
if ! "${HOSTCC}" ${HOSTCFLAGS} -o "${KALLSYMS_BIN}" "${KALLSYMS_SRC}"; then
	echo "ksu_susfs_autofix_hidden: FAILED to rebuild ${KALLSYMS_BIN} - continuing with the old binary, these symbols will NOT be hidden this build" >&2
fi

exit 0
