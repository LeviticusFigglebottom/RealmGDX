#!/bin/bash
# The template to ship: build_template.sh inside the system Godot's own builds use (build-containers: Fedora 44, its MinGW GCC;
# the official 4.8 beta 5 template says "Fedora MinGW 16.1.1-1.fc44"), unpacked into a folder. As root, on a Linux with unshare
# and chroot (WSL will do); nothing outside <work folder> is changed.
#   bash tools/engine/build_as_official.sh <work folder> <out folder> [jobs=8]        PREPARE=1: everything but the build
set -euo pipefail
W=$1; OUT=$2; JOBS=${3:-8}
HERE="$(cd "$(dirname "$0")" && pwd)"
URL=https://dl.fedoraproject.org/pub/fedora/linux/releases/44/Container/x86_64/images
IMG=Fedora-Container-Base-Generic-44-1.7.x86_64.oci.tar.xz
mkdir -p "$W" "$OUT"; W="$(cd "$W" && pwd)"; OUT="$(cd "$OUT" && pwd)"; R="$W/fedora44"
if [ ! -x "$R/usr/bin/bash" ]; then
  cd "$W"
  curl -sfLO "$URL/Fedora-Container-44-1.7-x86_64-CHECKSUM"
  [ -f $IMG ] || curl -sfLO "$URL/$IMG"
  grep "^SHA256 ($IMG)" Fedora-Container-44-1.7-x86_64-CHECKSUM | sed 's/^SHA256 (\(.*\)) = \(.*\)$/\2  \1/' | sha256sum -c -
  rm -rf oci && mkdir oci && tar xf $IMG -C oci
  mkdir -p "$R"
  python3 - oci > layers.txt <<'P'
import json, os, sys
d = sys.argv[1]
blob = lambda x: os.path.join(d, "blobs", *x["digest"].split(":"))
m = json.load(open(os.path.join(d, "index.json")))["manifests"][0]
for l in json.load(open(blob(m)))["layers"]:
    print(blob(l))
P
  while read -r l; do tar xf "$l" -C "$R"; done < layers.txt
  rm -rf oci
fi
cp /etc/resolv.conf "$R/etc/resolv.conf"
mkdir -p "$R/engine" "$R/work" "$R/out"
cp "$HERE"/build_template.sh "$HERE"/gdscript_operator_race.patch "$R/engine/"
cat > "$R/engine/inside.sh" <<'I'
set -euo pipefail
export HOME=/root LANG=C.UTF-8
# dnf checks the packages' signatures with the keys the image brings
rpm -q mingw64-gcc-c++ mingw64-winpthreads-static python3-pip git > /dev/null 2>&1 || dnf -y -q install --setopt=install_weak_deps=False \
  bash bzip2 curl file findutils git make patch pkgconfig python3-pip unzip which xz mingw64-gcc mingw64-gcc-c++ mingw64-winpthreads-static
command -v scons > /dev/null || pip install -q scons==4.10.1
x86_64-w64-mingw32-gcc --version | head -1; scons --version | sed -n 2p
[ -z "${PREPARE:-}" ] || { DRY=1 bash /engine/build_template.sh /work /out 2; exit 0; }
bash /engine/build_template.sh /work /out "$1"
I
unshare --mount --pid --fork bash -c "mount --make-rprivate / && mount --bind '$R' '$R' && mount -t proc proc '$R/proc' && mount --rbind /dev '$R/dev' && mount -t tmpfs tmpfs '$R/tmp' && exec env -i PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin PREPARE='${PREPARE:-}' chroot '$R' /bin/bash /engine/inside.sh $JOBS"
[ -n "${PREPARE:-}" ] || { cp "$R"/out/* "$OUT/"; ls -la "$OUT"; cat "$OUT/build.txt"; }
