/* The resolver behind the stubs that lazylib.sh generates. LAZY_TABLE is the
 * generated file with the library's names, functions and options. */
#include <dlfcn.h>
#include <stdio.h>
#include <stddef.h>

#include LAZY_TABLE

#define LAZY_CAT_(a, b, c) a##b##c
#define LAZY_CAT(a, b, c)  LAZY_CAT_(a, b, c)
#define LAZY_HIDDEN        __attribute__((visibility("hidden")))

/* Read by the stubs: a function's address once it has been looked up */
LAZY_HIDDEN void *LAZY_CAT(lazy_, LAZY_ID, _slots)[LAZY_COUNT];

static void *lazy_handle;
static int lazy_opened;

/* Stands in for what the library does not have: drivers take the zero as the
 * failure it is and are passed over. */
static long long lazy_missing(void)
{
   return 0;
}

static void *lazy_open(void)
{
   size_t i;
   void *handle;
   if (__atomic_load_n(&lazy_opened, __ATOMIC_ACQUIRE))
      return lazy_handle;
   handle = NULL;
   /* Global, as a linked library is: cores may count on it */
   for (i = 0; !handle && i < sizeof(lazy_sonames) / sizeof(*lazy_sonames); i++)
      handle = dlopen(lazy_sonames[i], RTLD_LAZY | RTLD_GLOBAL);
   if (!handle)
      fprintf(stderr, "[lazylib] %s is not available.\n", lazy_sonames[0]);
   /* A thread that raced here holds the same handle */
   lazy_handle = handle;
   __atomic_store_n(&lazy_opened, 1, __ATOMIC_RELEASE);
   return handle;
}

LAZY_HIDDEN void *LAZY_CAT(lazy_, LAZY_ID, _resolve)(unsigned long index)
{
   void *handle  = lazy_open();
   void *address = handle ? dlsym(handle, lazy_names[index]) : NULL;
   if (!address)
      address    = (void*)lazy_missing;
   __atomic_store_n(&LAZY_CAT(lazy_, LAZY_ID, _slots)[index], address,
         __ATOMIC_RELEASE);
   return address;
}

#ifdef LAZY_EAGER
/* Before any core is loaded, for those that use it without linking it */
__attribute__((constructor)) static void lazy_preload(void)
{
   lazy_open();
}
#endif
