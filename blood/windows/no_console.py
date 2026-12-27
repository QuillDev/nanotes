#!/usr/bin/python3
"""Marks a built Windows program as one without a console, so Windows opens none beside it.

    python3 windows/no_console.py nako.exe

Blood's packages can't pass the linker's /SUBSYSTEM flag. This changes that one field, and only when the file is what we expect.
"""
import struct, sys

path = sys.argv[1]
data = bytearray(open(path, "rb").read())
pe = struct.unpack_from("<I", data, 0x3C)[0] if data[:2] == b"MZ" else sys.exit(f"{path}: not a Windows program")
if data[pe:pe + 4] != b"PE\0\0": sys.exit(f"{path}: no PE header")
if struct.unpack_from("<H", data, pe + 24)[0] != 0x20B: sys.exit(f"{path}: not 64-bit")
at = pe + 24 + 68
if (was := struct.unpack_from("<H", data, at)[0]) != 3: sys.exit(f"{path}: the subsystem is {was}, not 3 (console)")
if struct.unpack_from("<I", data, pe + 24 + 64)[0] != 0: sys.exit(f"{path}: has a checksum, which this would break")
struct.pack_into("<H", data, at, 2)
open(path, "wb").write(data)
print(f"{path}: byte {at} changed from 3 to 2, no console")
