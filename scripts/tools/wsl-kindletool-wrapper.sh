#!/bin/sh
# kindletool fatals on freopen(NULL,stdin) when stdin is a broken pipe (wsl --exec).
# eink-emulator always passes file args, so stdin is unused: feed /dev/null.
exec "$HOME/bin/kindletool.real" "$@" < /dev/null
