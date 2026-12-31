#!/bin/sh
# scripts/ksu_susfs_verify_hidden.sh
#
# Post-build safety net for CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS.
#
# scripts/kallsyms.c drops symbols from the kallsyms table by EXACT NAME
# (ksu_susfs_hidden_symbols[]). That list is hand-maintained and can go
# stale silently: a renamed/added susfs function, or a compiler-generated
# static local getting a new numeric suffix (ksu_foo._rs.80 instead of
# ksu_foo._rs.79) after a toolchain bump or an unrelated source change
# elsewhere in the kernel, will no longer match any entry and will quietly
# reappear in /proc/kallsyms.
#
# This re-derives the candidate symbol set from the final vmlinux using
# the same prefixes the OLD runtime filter in kernel/kallsyms.c used
# (before it was replaced by compile-time removal in patch 0001), then
# reports any candidate not already in the exact-match list. These
# prefixes are anchored at the start of the name, so they do not suffer
# the "ksu" substring problem that the old prefix scheme had (chksum_*,
# skb_checksum, nf_ip_checksum, rmnet_map_checksum_* all contain "ksu" as
# a substring but none of them START with any of these prefixes).
#
# Usage: scripts/ksu_susfs_verify_hidden.sh <vmlinux> <path-to-kallsyms.c>
# Exit status: 0 = clean, 1 = candidates found that aren't hidden yet.

set -e

VMLINUX="${1:?usage: $0 <vmlinux> <kallsyms.c>}"
KALLSYMS_SRC="${2:?usage: $0 <vmlinux> <kallsyms.c>}"
NM="${NM:-${CROSS_COMPILE}nm}"

PATTERN='^(ksu_|__ksu_|susfs_|ksud|is_ksu_|is_manager_|escape_to_|setup_selinux|track_throne|on_post_fs_data|try_umount|kernelsu|__initcall__kmod_kernelsu|apply_kernelsu|handle_sepolicy|getenforce|setenforce|is_zygote)'

# All candidate symbol names currently in the final binary.
candidates=$("${NM}" -n "${VMLINUX}" | awk '{print $3}' | grep -E "${PATTERN}" || true)

# Names already covered by the exact-match hidden list in kallsyms.c.
hidden=$(grep -oE '"[^"]+"' "${KALLSYMS_SRC}" | tr -d '"')

missing=""
for sym in ${candidates}; do
	if ! printf '%s\n' "${hidden}" | grep -qxF "${sym}"; then
		missing="${missing}${sym}
"
	fi
done

if [ -n "${missing}" ]; then
	echo "warning: ksu/susfs-looking symbols present in ${VMLINUX} but NOT" >&2
	echo "         in ksu_susfs_hidden_symbols[] (${KALLSYMS_SRC}):" >&2
	printf '%s' "${missing}" | sed 's/^/  - /' >&2
	echo "Re-check these against actual source (some may be legit new-name" >&2
	echo "false positives) and add the real ones to the array." >&2
	exit 1
fi

exit 0
