#!/bin/bash
# Make lib<name>.a, which stands in for a shared library at link time and opens
# the real one on the first call. The binary then starts on devices without it.
#
#    lazylib.sh <out dir> <name> <library.so> <symbol prefix> <sonames> [eager]
#
# <sonames> is comma separated, in the order to try. The functions are those
# the library exports whose names start with the prefix (a regex). "eager"
# opens the library at startup. CC, AR, NM and LAZY_CFLAGS come from the
# environment. Only functions are covered: see README.md for data.
set -e

OUT="$1" NAME="$2" LIBRARY="$3" PREFIX="$4" SONAMES="$5" EAGER="$6"
HERE="$(cd "$(dirname "$0")" && pwd)"
ID="$(echo "$NAME" | tr -c 'A-Za-z0-9\n' _)"
WORK="$OUT/$ID"
mkdir -p "$WORK"

"$NM" -D --defined-only "$LIBRARY" | awk '$2 ~ /^[TWi]$/ { print $3 }' |
   sed 's/@.*//' | grep -E "^($PREFIX)" | LC_ALL=C sort -u > "$WORK/symbols"
[ -s "$WORK/symbols" ] || { echo "lazylib: no symbols in $LIBRARY" >&2; exit 1; }

{
   echo "#define LAZY_ID $ID"
   echo "#define LAZY_COUNT $(wc -l < "$WORK/symbols")"
   [ "$EAGER" = eager ] && echo "#define LAZY_EAGER"
   echo "static const char *const lazy_sonames[] = {"
   echo "$SONAMES" | tr , '\n' | sed 's/.*/   "&",/'
   echo "};"
   echo "static const char *const lazy_names[] = {"
   sed 's/.*/   "&",/' "$WORK/symbols"
   echo "};"
} > "$WORK/table.h"

# Each stub jumps through its slot, or has it filled first. The argument
# registers survive the lookup, so the function sees the original call.
case "$("$CC" -dumpmachine)" in
aarch64*)
   awk -v id="$ID" '
   BEGIN {
      print ".text"
      print ".align 4"
      print "lazy_" id "_lookup:"
      print "  stp x29, x30, [sp, #-224]!"
      print "  mov x29, sp"
      print "  stp x0, x1, [sp, #16]"
      print "  stp x2, x3, [sp, #32]"
      print "  stp x4, x5, [sp, #48]"
      print "  stp x6, x7, [sp, #64]"
      print "  str x8, [sp, #80]"
      print "  stp q0, q1, [sp, #96]"
      print "  stp q2, q3, [sp, #128]"
      print "  stp q4, q5, [sp, #160]"
      print "  stp q6, q7, [sp, #192]"
      print "  mov x0, x17"
      print "  bl lazy_" id "_resolve"
      print "  mov x16, x0"
      print "  ldp q6, q7, [sp, #192]"
      print "  ldp q4, q5, [sp, #160]"
      print "  ldp q2, q3, [sp, #128]"
      print "  ldp q0, q1, [sp, #96]"
      print "  ldr x8, [sp, #80]"
      print "  ldp x6, x7, [sp, #64]"
      print "  ldp x4, x5, [sp, #48]"
      print "  ldp x2, x3, [sp, #32]"
      print "  ldp x0, x1, [sp, #16]"
      print "  ldp x29, x30, [sp], #224"
      print "  br x16"
   }
   {
      i = NR - 1
      print ".globl " $1 "\n.hidden " $1 "\n.type " $1 ", %function"
      print $1 ":"
      print "  adrp x16, lazy_" id "_slots+" i * 8
      print "  ldr x16, [x16, #:lo12:lazy_" id "_slots+" i * 8 "]"
      print "  cbz x16, 1f"
      print "  br x16"
      print "1: mov x17, #" i
      print "  b lazy_" id "_lookup"
      print ".size " $1 ", .-" $1
   }
   END { print ".section .note.GNU-stack,\"\",%progbits" }
   ' "$WORK/symbols" > "$WORK/stubs.S"
   ;;
arm*)
   awk -v id="$ID" '
   BEGIN {
      print ".syntax unified"
      print ".text"
      print ".arm"
      print ".fpu vfpv3-d16"
      print ".align 2"
      print ".type lazy_" id "_lookup, %function"
      print "lazy_" id "_lookup:"
      print "  push {r0-r3, ip, lr}"
      print "  vpush {d0-d7}"
      print "  mov r0, ip"
      print "  bl lazy_" id "_resolve"
      print "  str r0, [sp, #80]"
      print "  vpop {d0-d7}"
      print "  pop {r0-r3, ip, lr}"
      print "  bx ip"
   }
   {
      i = NR - 1
      print ".globl " $1 "\n.hidden " $1 "\n.type " $1 ", %function"
      print $1 ":"
      print "  ldr ip, 2f"
      print "1: add ip, pc, ip"
      print "  ldr ip, [ip]"
      print "  cmp ip, #0"
      print "  bxne ip"
      print "  ldr ip, 3f"
      print "  b lazy_" id "_lookup"
      print "2: .word lazy_" id "_slots+" i * 4 "-(1b+8)"
      print "3: .word " i
      print ".size " $1 ", .-" $1
   }
   END { print ".section .note.GNU-stack,\"\",%progbits" }
   ' "$WORK/symbols" > "$WORK/stubs.S"
   ;;
*)
   echo "lazylib: no stubs for $("$CC" -dumpmachine)" >&2
   exit 1
   ;;
esac

# shellcheck disable=SC2086 # a list of flags
"$CC" $LAZY_CFLAGS -c -o "$WORK/stubs.o" "$WORK/stubs.S"
# shellcheck disable=SC2086
"$CC" $LAZY_CFLAGS -O2 -fPIC -Wall -DLAZY_TABLE="\"$WORK/table.h\"" \
   -c -o "$WORK/lazylib.o" "$HERE/lazylib.c"
rm -f "$OUT/lib$NAME.a"
"$AR" rcs "$OUT/lib$NAME.a" "$WORK/stubs.o" "$WORK/lazylib.o"
