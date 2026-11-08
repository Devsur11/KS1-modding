#!/usr/bin/env python3
"""Convert a QEMU PPM screenshot to PNG for viewing. Usage: convert-shot.py IN.ppm OUT.png"""
import sys

from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
im = Image.open(src)
print(im.size, im.mode)
im.save(dst)
print("saved", dst)
