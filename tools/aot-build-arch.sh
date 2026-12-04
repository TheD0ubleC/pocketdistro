#!/bin/sh
# Arch Linux ARM's pacman libraries translated ahead of time, for the app (core/aot.c), as
# tools/aot-build-debian.sh does for apt. Arch Linux ARM has no debug packages: function
# bounds come from each library's .eh_frame (tests/linux/prof_resolve.py). The root is the
# one the app's first run builds (lxios/LxTerm/Pacstrap.swift: the same packages, from the
# same mirrors, today's builds); the tables match a library by its build-id, so a later
# pacman -Syu that brings another build runs interpreted as before.
# Before OUT is written, lxrun is built with the tables and every check command must give
# the same output as without them. Names are arch_*.
# usage: sudo sh tools/aot-build-arch.sh WORKDIR OUT
set -u
DIR="$(cd "$(dirname "$0")/.." && pwd)"
R=$1/alarm; OUT=$2
cd "$DIR" || exit 1
CORE=$(sed -n 's/^CORE *:= //p' Makefile)
mkdir -p build
make -s build/lxrun || exit 1
cc -O2 -Wall -o build/aotgen tools/aotgen.c || exit 1
rm -rf "$R"
ALARM_KEEP=1 python3 tests/linux/fetch-alarm.py "$R" filesystem bash coreutils pacman pacman-mirrorlist \
    archlinuxarm-keyring ca-certificates sed grep gawk findutils tar gzip xz which less nano | tail -n 1 | cut -c1-80
cp /etc/resolv.conf "$R/etc/resolv.conf"
L=build/lxrun
LXRUN_QUIET=1 timeout 1200 $L "$R" /bin/bash -c 'systemd-sysusers >/dev/null 2>&1; sed -i "/^\[options\]/a DisableSandbox" /etc/pacman.conf; pacman-key --init; pacman-key --populate archlinuxarm; pacman -Sy --noconfirm' >/dev/null 2>&1

echo "== training (interpreted, sampled)"
rm -rf build/prof build/ranges; mkdir -p build/prof; k=0
for cmd in 'pacman -Si tree' 'pacman -Ss json' 'pacman -S --print base-devel' 'pacman -Qi bash' 'pacman -Ql coreutils | wc -l' \
           'pacman -S --print python nodejs git' 'pacman -Sl core | wc -l' 'pacman -Qk coreutils' \
           'pacman -S --noconfirm --overwrite "*" tree htop; pacman -R --noconfirm tree htop' \
           'for f in $(ls /var/cache/pacman/pkg/*.pkg.tar.xz | head -n 6); do gpg --homedir /etc/pacman.d/gnupg --batch --no-tty --lock-never --status-fd 1 --verify "$f.sig" "$f"; done'; do
    k=$((k + 1))
    LXRUN_PROF=build/prof/$k.prof LXRUN_QUIET=1 timeout 1200 $L "$R" /bin/bash -c "$cmd" > /dev/null 2>&1
done
PROF_EXCLUDE='^~?_*(mem(cpy|move|set|chr|cmp)|rawmemchr|str(len|nlen|chr|chrnul|rchr|cmp|ncmp|cpy)|stpcpy)(_|$)' \
    python3 tests/linux/prof_funcs.py "$R" 0.99 build/ranges build/prof/*.prof

echo "== translated"
LIBS="arch_z:usr/lib/libz.so.1 arch_archive:usr/lib/libarchive.so.13 arch_alpm:usr/lib/libalpm.so.16 arch_libc:usr/lib/libc.so.6 arch_ldso:usr/lib/ld-linux-aarch64.so.1 arch_pacman:usr/bin/pacman arch_bash:usr/bin/bash arch_gpg:usr/bin/gpg arch_gcrypt:usr/lib/libgcrypt.so.20 arch_lzma:usr/lib/liblzma.so.5"
rm -rf build/aot build/aot_*.o; mkdir -p build/aot
TABLE="#include \"aot.h\"
"; REFS=""; total=0
for l in $LIBS; do
    name=${l%%:*}; real=$(readlink -f "$R/${l#*:}")
    [ -f "$real" ] || { echo "   (no ${l#*:})"; continue; }
    rf="build/ranges/$(basename "$real").ranges"
    [ -s "$rf" ] || { echo "   (no samples in $(basename "$real"))"; continue; }
    build/aotgen "$real" "$name" "build/aot/aot_$name.c" "$rf" || { rm -f "build/aot/aot_$name.c"; continue; }
    cc -O1 -g0 -w -std=gnu11 -Icore -DAOI_AOT -c "build/aot/aot_$name.c" -o "build/aot_$name.o" || { rm -f "build/aot/aot_$name.c"; continue; }
    sz=$(stat -c %s "build/aot_$name.o"); total=$((total + sz)); echo "   $name $((sz / 1024)) KiB"
    TABLE="${TABLE}extern const struct aoi_aot_lib aot_$name;
"; REFS="$REFS &aot_$name,"
done
echo "   all translated code: $((total / 1024)) KiB of objects (this host)"
printf "#ifdef AOI_AOT\n${TABLE}const struct aoi_aot_lib *const aoi_aot_libs[] = {$REFS 0 };\n#endif\n" > build/aot/aot_table.c
cc -O2 -g -std=c11 -Icore -DAOI_AOT -o build/lxrun-aot tools/lxrun.c $CORE build/aot_*.o build/aot/aot_table.c -lm -lpthread || { echo "link failed"; exit 1; }

bad=0
check() {   # check LABEL COMMAND: same output with the tables, and the time
    for b in lxrun lxrun-aot; do
        t0=$(date +%s.%N)
        LXRUN_QUIET=1 timeout 1200 build/$b "$R" /bin/bash -c "$2" > /tmp/out.$b 2>&1
        echo "$(date +%s.%N) - $t0" | bc > /tmp/t.$b
    done
    if cmp -s /tmp/out.lxrun /tmp/out.lxrun-aot; then same=same; else same=DIFFERENT; bad=1; fi
    a=$(cat /tmp/t.lxrun); b=$(cat /tmp/t.lxrun-aot)
    printf '%-32s interpreted %6.2f s   translated %6.2f s   %4.0f%%   output %s\n' "$1" "$a" "$b" "$(echo "100 * (1 - $b / $a)" | bc -l)" "$same"
    [ $same = same ] || diff /tmp/out.lxrun /tmp/out.lxrun-aot | head -n 6
}
echo "== checks"
check "pacman -Si tree"              'pacman -Si tree'
check "pacman -Ss ^tree\$"           'pacman -Ss "^tree$"'
check "pacman -S --print vim git"    'pacman -S --print vim git'
check "pacman -S --print base-devel" 'pacman -S --print base-devel | sort'
check "pacman -Ss lib | wc -l"       'pacman -Ss lib | wc -l'
check "pacman -S tree, -R tree"      'pacman -S --noconfirm --overwrite "*" tree >/dev/null 2>&1; pacman -Q tree; pacman -R --noconfirm tree >/dev/null 2>&1; pacman -Q tree 2>&1'
check "gpg --verify"                 'f=$(ls /var/cache/pacman/pkg/which-*.pkg.tar.xz); gpg --homedir /etc/pacman.d/gnupg --batch --no-tty --lock-never --status-fd 1 --verify "$f.sig" "$f" 2>/dev/null | grep -E "GOODSIG|TRUST_" | cut -c1-30'
check "a tampered package"           'f=$(ls /var/cache/pacman/pkg/which-*.pkg.tar.xz); cp "$f" /tmp/x; printf x >> /tmp/x; gpg --homedir /etc/pacman.d/gnupg --batch --no-tty --lock-never --status-fd 1 --verify "$f.sig" /tmp/x 2>/dev/null | grep -cE "GOODSIG"'
[ $bad = 0 ] || { echo "outputs differ: no tables"; exit 1; }
rm -rf "$OUT"; mkdir -p "$OUT" && cp build/aot/*.c "$OUT/" && rm -f "$OUT/aot_table.c" && ls -l "$OUT"
