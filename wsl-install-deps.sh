#!/bin/bash
set -eu
echo "=== installing base deps (needs sudo) ==="
sudo dnf install -y \
  git cmake make gcc gcc-c++ autoconf automake libtool \
  patch file python3 python3-pip tar gzip xz unzip zip \
  openssh-clients rsync curl wget \
  gperf help2man bison texinfo flex gawk \
  ncurses-devel \
  librsvg2-tools \
  nodejs24 nodejs24-npm || sudo dnf install -y nodejs24
echo "=== versions ==="
cmake --version | head -1
patch --version | head -1 || true
python3 --version
node --version || /usr/bin/node --version
npm --version
rsvg-convert --version | head -1
git --version
