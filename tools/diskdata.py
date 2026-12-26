#!/usr/bin/env python3
"""Everything on the disk that is not one of the 12 programs.

usage: diskdata.py <original.adf> <outdir>

Writes into <outdir>
    logodata.s                  tables and LEMON. logo for the logo part (sector 1000)
    data/logodata_logo.bin      its pictures
    data/presents_anim.bin      animation of "PRESENTS" (sector 52)
    data/anim_1.bin ...3.bin    line animations of the vector part (sector 344)
    data/end_texture.bin        texture of the last part (sector 694)
    data/forgotten_end.bin      start of an older version of the last part (sector 654)
    hints/*.txt                 see pdrpack.py
"""
import multiprocessing
import os
import sys

import pdrpack

BASE = 0x5D000                                  # where the logo part expects its data
HEADER = """\
*****************************************************************************
*
*   RINK A DINK  -  LEMON. 1993
*
*   Tables and LEMON. logo of the logo part, loaded to $%05x.
*
*****************************************************************************

	include	"hardware.i"

	org	$%05x

*----------------------------------------------------------------------------
* The logo turns away: one copper subroutine for every width.  The main copper list
* "calls" one of these lists in each scanline (see TurnLogo in logos.s): COPJMP2
* is the call and COPJMP1 the return.  Each list has 40 MOVEs into BPLCON1, so that
* the line is shifted by another number of pixels every 8 pixels, and that makes
* it narrower without touching a single bit of the picture.
*
*   64 widths: 8 lists for each of the 8 sizes in which the logo was drawn
*----------------------------------------------------------------------------
SCALE	macro					; number of blocks, pixels to the right
	dcb.l	\\1,BPLCON1<<16|\\2<<4|\\2
	endm

ScaleLists:
"""


def runs(values):
    out = []
    for v in values:
        if out and out[-1][1] == v:
            out[-1][0] += 1
        else:
            out.append([1, v])
    return out


def logodata(d, out):
    s = [HEADER % (BASE, BASE)]
    for n in range(64):
        t = d[n * 0xA8:(n + 1) * 0xA8]
        w = [int.from_bytes(t[i:i + 2], "big") for i in range(0, 0xA8, 2)]
        assert w[80:] == [0x102, 0, 0x88, 0] and w[0:80:2] == [0x102] * 40
        assert all(v >> 4 == v & 15 for v in w[1:80:2])
        s.append("; list %d\n" % n)
        s += ["\tSCALE\t%d,%d\n" % (k, v & 15) for k, v in runs(w[1:80:2])]
        s.append("\tdc.w\tBPLCON1,$0000\n\tdc.w\tCOPJMP1,$0000\t\t\t; return\n")
    end = 64 * 0xA8
    assert not any(d[end:0x3000]) and len(d) == 0x3000 + 0x1FD00
    s.append("\n\tds.b\t$60000-*\n\n")
    s.append("*" + "-" * 76 + "\n* The logo: four planes in blocks of 32 KB, each one with\n* 8 sizes of 320 * 100 pixels.\n*"
             + "-" * 76 + "\nLogoGfx:\n\tincbin\t\"data/logodata_logo.bin\"\t; %d bytes\n\n\tend\n"
             % (len(d) - 0x3000))
    save(out, "logodata.s", "".join(s).encode())
    save(out, "data/logodata_logo.bin", d[0x3000:])


def save(out, name, data):
    p = os.path.join(out, name)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(data)


PACKED = {"presents": 52, "logos": 144, "plasma": 196, "text": 228, "zoom": 238, "greets": 304,
          "vector": 314, "end": 656, "logodata": 1000, "title": 1170, "main": 1250, "point": 1550}


def main():
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    adf, out = open(sys.argv[1], "rb").read(), sys.argv[2]

    def part(first, last):
        return adf[first * 512:last * 512]
    a = part(344, 654)                          # three animations and their padding
    ends = [0, 0xDCD9, 0x18ECE, 0x269F7]        # each one ends with $fe
    for n in range(3):
        d = a[ends[n]:ends[n + 1]]
        assert d.endswith(b"\xfe")
        save(out, "data/anim_%d.bin" % (n + 1), d)
    assert not any(a[ends[3]:])
    save(out, "data/end_texture.bin", part(694, 758))
    save(out, "data/forgotten_end.bin", part(654, 656))
    save(out, "data/presents_anim.bin", pdrpack.unpack(adf, 52 * 512)[0])
    logodata(pdrpack.unpack(adf, 1000 * 512)[0], out)
    with multiprocessing.Pool() as pool:
        hints = pool.starmap(pdrpack.learn, [(adf, s * 512) for s in PACKED.values()])
    for (name, sector), h in zip(PACKED.items(), hints):
        if h:
            save(out, "hints/%s.txt" % name, pdrpack.hints_text(h).encode())
        print("%-10s sector %4d  %2d packer hints" % (name, sector, len(h)))


if __name__ == "__main__":
    main()
