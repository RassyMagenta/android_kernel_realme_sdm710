/*
 * Author: andip71, 01.09.2017
 *
 * Version 1.1.0
 *
 * This software is licensed under the terms of the GNU General Public
 * License version 2, as published by the Free Software Foundation, and
 * may be copied, distributed, and modified under those terms.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 */

#define BOEFFLA_WL_BLOCKER_VERSION	"1.1.0"

#define LIST_WL_DEFAULT				""

#define LENGTH_LIST_WL				1024
#define LENGTH_LIST_WL_DEFAULT		1024
#define LENGTH_LIST_WL_SEARCH		LENGTH_LIST_WL + LENGTH_LIST_WL_DEFAULT + 5

/*
 * list_wl_search / wl_blocker_active are written from sysfs store
 * callbacks (process context, no lock) and read from check_for_block()
 * in wakeup.c (atomic context, under ws->lock with irqs already off).
 * This lock closes that race so a concurrent sysfs write can't be
 * observed half-updated by the atomic-context reader.
 */
extern spinlock_t wl_blocker_lock;
