#!/usr/bin/env python3
"""Inject C8CloneMenu.dylib + Thanos/Lua patch resources into a decrypted iOS IPA."""

import argparse
import os
import struct
import zipfile


def add_lc_load_dylib(macho: bytearray, dylib_path: str) -> bytearray:
    """Append LC_LOAD_DYLIB to a 64-bit Mach-O binary if not already present."""
    magic = struct.unpack("<I", macho[:4])[0]
    if magic != 0xFEEDFACF:
        raise ValueError(f"Expected 64-bit Mach-O (0xFEEDFACF), got {hex(magic)}")

    ncmds, sizeofcmds = struct.unpack("<II", macho[16:24])
    off = 32
    first_sect_off = len(macho)
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack("<II", macho[off : off + 8])
        if cmd == 0x19:  # LC_SEGMENT_64
            nsects = struct.unpack("<I", macho[off + 64 : off + 68])[0]
            soff = off + 72
            for _ in range(nsects):
                sect_fileoff = struct.unpack("<I", macho[soff + 48 : soff + 52])[0]
                if sect_fileoff > 0:
                    first_sect_off = min(first_sect_off, sect_fileoff)
                soff += 80
        elif cmd in (0xC, 0x18, 0x80000018):
            str_off = struct.unpack("<I", macho[off + 8 : off + 12])[0]
            existing = macho[off + str_off : off + cmdsize].split(b"\x00")[0].decode("utf-8", "ignore")
            if existing == dylib_path:
                return macho
        off += cmdsize

    raw_str = dylib_path.encode("utf-8") + b"\x00"
    cmd_len = (24 + len(raw_str) + 7) & ~7
    if 32 + sizeofcmds + cmd_len > first_sect_off:
        raise RuntimeError("Not enough header padding before first section")

    lc = struct.pack("<IIIIII", 0xC, cmd_len, 24, 0, 0x10000, 0x10000) + raw_str.ljust(cmd_len - 24, b"\x00")
    pos = 32 + sizeofcmds
    macho[pos : pos + cmd_len] = lc
    struct.pack_into("<II", macho, 16, ncmds + 1, sizeofcmds + cmd_len)
    return macho


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--ipa", required=True, help="Input decrypted IPA (e.g. kgvn_custom8.ipa)")
    parser.add_argument("--dylib", required=True, help="Compiled C8CloneMenu.dylib")
    parser.add_argument("--resources", required=True, help="Directory with HeroSkin_1..4.bytes & pkg.bytes")
    parser.add_argument("--out", required=True, help="Output IPA path")
    args = parser.parse_args()

    dylib_name = "@executable_path/Frameworks/C8CloneMenu.dylib"

    with zipfile.ZipFile(args.ipa, "r") as zin, zipfile.ZipFile(args.out, "w", zipfile.ZIP_DEFLATED) as zout:
        app_prefix = None
        for item in zin.infolist():
            if item.filename.endswith(".app/Info.plist") and item.filename.count("/") == 2:
                app_prefix = item.filename[: -len("Info.plist")]
                break
        if not app_prefix:
            raise RuntimeError("Could not locate Payload/*.app/Info.plist")

        app_exec = app_prefix + app_prefix.split("/")[1][:-4]
        for item in zin.infolist():
            data = zin.read(item.filename)
            if item.filename == app_exec:
                data = bytes(add_lc_load_dylib(bytearray(data), dylib_name))
            zout.writestr(item, data)

        zout.write(args.dylib, f"{app_prefix}Frameworks/C8CloneMenu.dylib")
        for fname in os.listdir(args.resources):
            fpath = os.path.join(args.resources, fname)
            if os.path.isfile(fpath):
                zout.write(fpath, f"{app_prefix}C8Resources/{fname}")

    print(f"Injected C8CloneMenu.dylib + C8Resources into {args.out}")


if __name__ == "__main__":
    main()
