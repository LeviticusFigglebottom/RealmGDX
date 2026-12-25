#!/bin/bash
# Installs Ghidra + JDK in the hymn distro (once), analyses the reference fork, decompiles the voxel module.
set -e
G=~/realm/ghidra; mkdir -p $G && cd $G
sudo -n apt-get install -y -qq openjdk-25-jdk-headless unzip > apt.log 2>&1
if [ ! -d ghidra_dist ]; then
  URL=$(curl -s https://api.github.com/repos/NationalSecurityAgency/ghidra/releases/latest | grep -o 'https://[^"]*ghidra_[^"]*_PUBLIC_[0-9]*\.zip' | head -1)
  echo "downloading $URL"; curl -sL -o ghidra.zip "$URL" && unzip -q ghidra.zip && mv ghidra_*_PUBLIC ghidra_dist && rm ghidra.zip
fi
export JAVA_HOME=/usr/lib/jvm/java-25-openjdk-amd64
SRC=/mnt/c/Users/Aaron/Documents/GitHub/RealmGDX
cp -f $SRC/reference/engine/godot.windows.editor.x86_64.exe $G/fork.exe
cp -f $SRC/analysis/ghidra/DecompileVoxel.java $G/
mkdir -p $G/proj
sed -i 's/^MAXMEM=.*/MAXMEM=24G/' ghidra_dist/support/analyzeHeadless 2>/dev/null || true
ghidra_dist/support/analyzeHeadless $G/proj realm -import $G/fork.exe -overwrite \
  -scriptPath $G -postScript DecompileVoxel.java $SRC/analysis/ghidra/decomp \
  -analysisTimeoutPerFile 14400 -max-cpu 16 > $G/analyze.log 2>&1
echo "exit $?"; grep -E "DECOMPILED|ERROR" $G/analyze.log | tail -5
