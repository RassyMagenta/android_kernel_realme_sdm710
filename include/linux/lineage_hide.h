/* SPDX-License-Identifier: GPL-2.0 */
/* Adapted from 3515615107/android_kernel_oneplus_sm8250, d4c2d08ef989. */
#ifndef _LINUX_LINEAGE_HIDE_H
#define _LINUX_LINEAGE_HIDE_H

#include <linux/cred.h>
#include <linux/ctype.h>
#include <linux/kernel.h>
#include <linux/string.h>

/* Only edit the temporary, NUL-terminated display string from d_path(). */
static inline void lineage_hide_scrub_rom_names(char *path)
{
	static const char * const names[] = {
		"lineage", "crdroid", "aospa", "pixelexperience",
		"omnirom", "protonaosp",
	};
	size_t i;

	if (!path || uid_lt(current_uid(), KUIDT_INIT(10000)))
		return;

	for (i = 0; i < ARRAY_SIZE(names); i++) {
		const char *name = names[i];
		size_t len = strlen(name);
		char *p;

		for (p = path; *p; p++)
			if (tolower(*p) == name[0] && !strncasecmp(p, name, len))
				p[len - 1] = 'x';
	}
}

#endif /* _LINUX_LINEAGE_HIDE_H */
