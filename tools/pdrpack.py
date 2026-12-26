#!/usr/bin/env python3
"""Packer and depacker for the "PDR" files of the Rink A Dink disk.

A PDR file is a Rob Northen Computing ProPack file, method 1, whose "RNC",1
signature was replaced by "PDR",1 (ParaDRoid) so that ordinary RNC rippers do
not recognise it:

    dc.b  "PDR",1       signature
    dc.l  unpacked size
    dc.l  packed size (without this 18 byte header)
    dc.w  CRC-16 of the unpacked data, CRC-16 of the packed data
    dc.b  leeway (0), number of blocks
    ...   packed data

Each block covers up to 12288 bytes and starts with three Huffman tables:
literal run lengths, match offsets, match lengths.  The bits are stored in 16
bit little-endian words, least significant bit first; the literals are stored
as plain bytes between the words.

pack() makes the same choices as the original ProPack: the longest match (the
nearest one if there are several) within 32 KB, given up when the next byte
starts a longer one.  In a handful of places ProPack did something else, for
reasons that depend on its internal search tables; those places are listed
in a "hints" file, one per line:

    POSITION LENGTH OFFSET      take this match at this position (hexadecimal
                                position; length 1: store a literal instead)

usage: pdrpack.py pack   <raw> <packed> [--hints FILE]
       pdrpack.py unpack <packed> <raw> [--offset N]
       pdrpack.py learn  <packed> <hints file> [--offset N]
"""
import argparse
import struct
import sys

SIGNATURE = b"PDR\x01"
BLOCK, WINDOW, LONGEST = 0x3000, 0x8000, 0x1000

CRCTAB = []
for _i in range(256):
    for _ in range(8):
        _i = _i >> 1 ^ 0xA001 if _i & 1 else _i >> 1
    CRCTAB.append(_i)


def crc16(data):
    c = 0
    for x in data:
        c = c >> 8 ^ CRCTAB[(c ^ x) & 255]
    return c


def bitclass(v):
    """Huffman symbol of a value: 0, 1, then the number of significant bits."""
    return v if v < 2 else v.bit_length()


def codes(lengths):
    """Canonical codes, bit reversed because the stream is LSB first."""
    out, c = {}, 0
    for n in range(1, 17):
        for i, x in enumerate(lengths):
            if x == n:
                out[i] = (int(format(c >> 16 - n, "0%db" % n)[::-1], 2), n)
                c += 1 << 16 - n
    return out


def huffman(freq):
    """Code lengths: merge the two rarest nodes; the first in the table wins."""
    length = [0] * len(freq)
    nodes = [[f, [i]] for i, f in enumerate(freq) if f]
    if len(nodes) == 1:
        length[nodes[0][1][0]] = 1
    while len(nodes) > 1:
        a = min(range(len(nodes)), key=lambda k: nodes[k][0])
        b = min((k for k in range(len(nodes)) if k != a), key=lambda k: nodes[k][0])
        for i in nodes[a][1] + nodes[b][1]:
            length[i] += 1
        nodes[a] = [nodes[a][0] + nodes[b][0], nodes[a][1] + nodes[b][1]]
        del nodes[b]
    while length and not length[-1]:
        length.pop()
    return length


# -- packing -----------------------------------------------------------------------
def common(data, p, q, limit):
    """Number of equal bytes at p and q (q < p)."""
    n, step = 0, 64
    while n < limit:
        k = min(step, limit - n)
        if data[p + n:p + n + k] == data[q + n:q + n + k]:
            n, step = n + k, step * 2
        elif k == 1:
            break
        else:
            step = k // 2
    return n


def find(data, p):
    """(length, offset) of the longest, then nearest, match for position p."""
    limit, best, off = min(LONGEST, len(data) - p), 1, 0
    low, q = max(0, p - WINDOW), p
    while best < limit:
        q = data.rfind(data[p:p + best + 1], low, q + best)
        if q < 0:
            break
        best, off = common(data, p, q, limit), p - q
    return (1, 0) if best < 2 or best == 2 and off > 0x100 else (best, off)


def parse(data, hints, follow=None):
    """Cut the data into blocks of (literals, offset, length).

    With follow, {position: (length, offset)} of an existing file, the choices
    of that file are used and those which differ from ours go into hints.
    """
    blocks, p, size = [], 0, len(data)
    while p < size:
        end, ops, lits = min(p + BLOCK, size), [], 0
        while True:
            left = end - p
            if left == 0 or left == 1 and end < size:
                break
            n, off = find(data, p)
            if n > 1 and left >= 3:                 # better match one byte further?
                n2, off2 = find(data, p + 1)
                if n2 > n and off2 != 1:
                    n, off = 1, 0
            if follow is not None:
                wanted = follow.get(p, (1, 0))
                if wanted != (n, off) and not (n > left and wanted[0] == 1):
                    hints[p] = wanted
            n, off = hints.get(p, (n, off))
            if n < 2:
                lits, p = lits + 1, p + 1
                continue
            if n > left:
                break                               # it starts the next block
            ops.append((lits, off, n))
            lits, p = 0, p + n
        ops.append((lits, 0, 0))
        blocks.append(ops)
    return blocks


class Writer:
    def __init__(self):
        self.out, self.slot, self.free, self.word = bytearray(), 0, 0, 0

    def bits(self, v, n):
        for i in range(n):
            if not self.free:
                self.slot, self.free, self.word = len(self.out), 16, 0
                self.out += b"\0\0"
            self.word |= (v >> i & 1) << 16 - self.free
            self.free -= 1
            self.out[self.slot:self.slot + 2] = struct.pack("<H", self.word)

    def value(self, v, table):
        c = bitclass(v)
        self.bits(*table[c])
        if c > 1:
            self.bits(v & (1 << c - 1) - 1, c - 1)


def pack(data, hints=None):
    return encode(data, parse(data, hints or {}))


def encode(data, blocks):
    w, p = Writer(), 0
    w.bits(0, 2)                                    # not locked, not encrypted
    for ops in blocks:
        freq = [[0] * 17 for _ in range(3)]
        for lits, off, n in ops:
            freq[0][bitclass(lits)] += 1
            if n:
                freq[1][bitclass(off - 1)] += 1
                freq[2][bitclass(n - 2)] += 1
        tables = []
        for f in freq:
            lengths = huffman(f)
            w.bits(len(lengths), 5)
            for x in lengths:
                w.bits(x, 4)
            tables.append(codes(lengths))
        w.bits(len(ops), 16)
        for lits, off, n in ops:
            w.value(lits, tables[0])
            w.out += data[p:p + lits]
            p += lits + n
            if n:
                w.value(off - 1, tables[1])
                w.value(n - 2, tables[2])
    if w.free >= 8 and w.slot == len(w.out) - 2:    # upper byte of the last word unused
        w.out.pop()
    return SIGNATURE + struct.pack(">IIHHBB", len(data), len(w.out), crc16(data),
                                   crc16(w.out), 0, len(blocks)) + bytes(w.out)


# -- unpacking ---------------------------------------------------------------------
class Reader:
    def __init__(self, data):
        self.data, self.p, self.left, self.word = data + b"\0\0", 0, 0, 0

    def bits(self, n):
        r = 0
        for i in range(n):
            if not self.left:
                self.word = self.data[self.p] | self.data[self.p + 1] << 8
                self.p, self.left = self.p + 2, 16
            r |= (self.word & 1) << i
            self.word, self.left = self.word >> 1, self.left - 1
        return r

    def table(self):
        t = codes([self.bits(4) for _ in range(self.bits(5))])
        return {(n, c): i for i, (c, n) in t.items()}

    def value(self, table):
        c = 0
        for n in range(1, 17):
            c |= self.bits(1) << n - 1
            if (n, c) in table:
                i = table[n, c]
                return i if i < 2 else 1 << i - 1 | self.bits(i - 1)
        raise ValueError("bad Huffman code")


def unpack(d, o=0, ops=None):
    """Return (unpacked data, size of the packed file with its header)."""
    if d[o:o + 3] not in (b"PDR", b"RNC") or d[o + 3] != 1:
        raise ValueError("not a PDR file")
    size, psize, crc, pcrc, _, blocks = struct.unpack(">IIHHBB", d[o + 4:o + 18])
    body = d[o + 18:o + 18 + psize]
    if crc16(body) != pcrc:
        raise ValueError("bad CRC of the packed data")
    r, out = Reader(body), bytearray()
    r.bits(2)
    for _ in range(blocks):
        t = [r.table() for _ in range(3)]
        block = []
        for left in range(r.bits(16) - 1, -1, -1):
            n = r.value(t[0])
            out += body[r.p:r.p + n]
            r.p += n
            off = m = 0
            if left:
                off, m = r.value(t[1]) + 1, r.value(t[2]) + 2
                for k in range(len(out) - off, len(out) - off + m):
                    out.append(out[k])
            block.append((n, off, m))
        if ops is not None:
            ops.append(block)
    if len(out) != size or crc16(out) != crc:
        raise ValueError("bad CRC of the unpacked data")
    return bytes(out), 18 + psize


def read_hints(path):
    h = {}
    for ln in open(path):
        f = ln.split("#")[0].split()
        if f:
            h[int(f[0], 16)] = int(f[1]), int(f[2])
    return h


def hints_text(h):
    return "# places where ProPack did not take the obvious match\n" \
           "# position, length (1 = literal), offset\n" + \
           "".join("%05x %d %d\n" % (p, *h[p]) for p in sorted(h))


def learn(d, o=0):
    """The hints needed to pack the contents of an existing file identically."""
    ops, follow, hints, p = [], {}, {}, 0
    data, size = unpack(d, o, ops)
    for lits, off, n in (x for block in ops for x in block):
        p += lits
        if n:
            follow[p] = n, off
        p += n
    parse(data, hints, follow)
    if pack(data, hints) != d[o:o + size]:
        raise ValueError("cannot reproduce this file")
    return hints


def main():
    a = argparse.ArgumentParser(usage=__doc__)
    a.add_argument("mode", choices=("pack", "unpack", "learn"))
    a.add_argument("source")
    a.add_argument("output")
    a.add_argument("--hints")
    a.add_argument("--offset", type=lambda x: int(x, 0), default=0)
    a = a.parse_args()
    d = open(a.source, "rb").read()
    if a.mode == "learn":
        h = learn(d, a.offset)
        with open(a.output, "w") as f:
            f.write(hints_text(h))
        print("%d hints" % len(h))
        return
    out = pack(d, read_hints(a.hints) if a.hints else None) if a.mode == "pack" \
        else unpack(d, a.offset)[0]
    with open(a.output, "wb") as f:
        f.write(out)


if __name__ == "__main__":
    main()
