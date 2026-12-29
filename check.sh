#!/usr/bin/env bash
# Run inside the candidate with no network, host files, credentials or SDK.
set -eu
. /etc/os-release
test "$ID:$VERSION_ID:$(uname -m)" = ubuntu:22.04:x86_64
test "$(id -un):$(id -u)" = builder:10001
test "$PWD" = /work/escreen
for dir in /work/escreen /work/sdk /output /home/builder/rk3506; do
    test -d "$dir" && test -z "$(ls -A "$dir")" || exit 1
done
test -w /output
test ! -e "$HOME/.ssh"
test ! -e "$HOME/.config/escreen"
test ! -e /var/run/docker.sock
if command -v arm-buildroot-linux-gnueabihf-gcc; then exit 1; fi
for tool in git gcc g++ make cmake pkg-config python3 openssl zstd x11vnc Xvfb pulseaudio parec \
            curl wget rsync cpio bison flex scons unbuffer dtc hexdump lz4 mkimage; do
    command -v "$tool" >/dev/null
done
python -c 'import sys; assert sys.version_info[:2] == (3,10)'
python2 -c 'import sys; assert sys.version_info[:2] == (2,7)'
lz4 -h 2>&1 | grep -q favor-decSpeed
pkg-config --exists sdl2 dbus-1 freetype2 libpng libjpeg alsa libavcodec libavformat libswscale libavutil x11
cd /tmp
printf 'int main(void){return 0;}\n' | gcc -m32 -x c - -o test32
# Test the compiler and headers, without requiring a 32-bit kernel personality.
file test32 | grep -q 'ELF 32-bit'
printf '#include <openssl/ssl.h>\n#include <gmp.h>\n#include <mpc.h>\n#include <ncurses.h>\n' | gcc -E -x c - >/dev/null
cat > display.c <<'C'
#include <SDL2/SDL.h>
int main(void) {
    if (SDL_Init(SDL_INIT_VIDEO)) return 1;
    SDL_Window *w = SDL_CreateWindow("check", 0, 0, 536, 240, 0);
    if (!w) return 2;
    SDL_DestroyWindow(w);
    SDL_Quit();
    return 0;
}
C
gcc display.c -o display $(pkg-config --cflags --libs sdl2)
Xvfb :17 -screen 0 640x480x24 -nolisten tcp &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
for n in $(seq 1 100); do
    if test -S /tmp/.X11-unix/X17; then break; fi
    sleep .1
done
DISPLAY=:17 XDG_CACHE_HOME=/tmp/cache SDL_VIDEODRIVER=x11 ./display
echo 'Ubuntu, user, empty workspace, firmware tools and SDL display checks passed.'
