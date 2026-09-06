#!/bin/sh
set -eu
cd "$(dirname "$0")"
x86_64-w64-mingw32-gcc -std=c11 -Os -Wall -Wextra -Werror -shared -static-libgcc \
  -Wl,--no-insert-timestamp -o 000_WhiskyFiberFix.asi fiber_fix.c sha256.c
