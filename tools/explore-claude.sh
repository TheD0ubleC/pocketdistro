#!/bin/sh
# Claude Code (a 400 MB Bun executable) in the Debian root the app bundles, with lxrun
# as it is and with every AOT table the app links (aot/, aot-debian/): on the phone its
# interface dies with "SyntaxError: Invalid character '\0'", in plain lxrun it runs.
# usage: sudo sh tools/explore-claude.sh ROOT
R=$1
DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$DIR" || exit 1
CORE=$(sed -n 's/^CORE *:= //p' Makefile)
mkdir -p build tabs
make -s build/lxrun || exit 1
cp aot/aot_*.c aot-debian/aot_*.c tabs/ 2>/dev/null; rm -f tabs/aot_table.c
names=$(for f in tabs/aot_*.c; do basename "$f" .c; done)
echo "== tables: $names"
{ echo '#ifdef AOI_AOT'; echo '#include "aot.h"'
  for n in $names; do echo "extern const struct aoi_aot_lib $n;"; done
  printf 'const struct aoi_aot_lib *const aoi_aot_libs[] = {'; for n in $names; do printf ' &%s,' "$n"; done; echo ' 0 };'
  echo '#endif'; } > tabs/aot_table.c
for n in $names; do cc -O1 -g0 -w -std=gnu11 -Icore -DAOI_AOT -c "tabs/$n.c" -o "tabs/$n.o" || exit 1; done
cc -O2 -g -std=c11 -Icore -DAOI_AOT -o build/lxrun-aot tools/lxrun.c $CORE tabs/aot_*.o tabs/aot_table.c -lm -lpthread || exit 1
cp /etc/resolv.conf "$R/etc/resolv.conf"
v=$(curl -fsSL https://downloads.claude.ai/claude-code-releases/latest)
curl -fsSL -o "$R/tmp/claude" "https://downloads.claude.ai/claude-code-releases/$v/linux-arm64/claude" && chmod +x "$R/tmp/claude"
for b in lxrun-aot lxrun; do
    for cmd in '/tmp/claude --version' 'HOME=/root /tmp/claude -p hi < /dev/null 2>&1 | head -n 12'; do
        echo "== $b: $cmd"
        LXRUN_QUIET=1 timeout 600 /usr/bin/time -f "   (%e s, peak RSS %M KB, rc %x)" build/$b "$R" /bin/bash -c "$cmd" 2>&1 | tail -n 14
    done
done
