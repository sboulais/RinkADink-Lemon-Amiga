# Rink a Dink – LEMON. (1993) – reconstructed source code

Commented 68000 source code of *Rink a Dink*, the Amiga demo by LEMON.
(code: Paradroid, graphics: Facet and Danny, music: Nuke). It assembles with
**vasm in Devpac mode**, and the disk image it builds is **byte for byte the
original one**:

    sha1  4543f89b748c59cc626ca937fca16e1027efe989   LEMON-RinkADink.adf
    sha1  4543f89b748c59cc626ca937fca16e1027efe989   build/RinkADink.adf

Devpac is not a random choice. In the last scroller Paradroid tells somebody:
*"I hope it was only DEVPAC you took off my hard drive when I walked into the
room"*.

* [Building](#building)
* [What happens, from power on to the end](#what-happens-from-power-on-to-the-end)
* [Memory](#memory) and [disk](#the-disk)
* [The effects, one by one](#the-effects-one-by-one)
* [Tips and tricks](#tips-and-tricks)
* [Hidden things](#hidden-things)
* [Unused routines and data](#unused-routines-and-data)
* [Forgotten on the disk](#forgotten-on-the-disk)
* [A bug, after all these years](#a-bug-after-all-these-years)
* [How this was made, and what is a guess](#how-this-was-made-and-what-is-a-guess)

## Building

You need `make`, Python 3 (no modules) and `vasmm68k_mot` in the path (tested with vasm 2.0g).

    make            # builds build/RinkADink.adf
    make check      # ... and compares it with LEMON-RinkADink.adf
    make -j8        # the packer is the slow part, so this helps

The three steps are:

1. every `src/<part>.s` → `build/<part>.bin` with `vasmm68k_mot -Fbin -devpac`;
2. `tools/pdrpack.py` packs the parts the way ProPack did in 1993 → `build/<part>.pdr`;
3. `src/disk.s` puts everything at its sector. The ADF comes out of the assembler, too.

| File | Lines | What it is |
|---|---:|---|
| `src/boot.s` | 190 | boot block |
| `src/loader.s` | 1,900 | track loader, machine checks, title picture |
| `src/title.s` | 1,450 | the title picture comes out of big pixels |
| `src/main.s` | 2,250 | stays in memory: runs the parts, plays the music |
| `src/logos.s` | 6,200 | LEMON. / PRESENTS / RINK A DINK |
| `src/plasma.s` | 1,750 | plasma in a square |
| `src/text.s` | 600 | text with the green curtain |
| `src/zoom.s` | 2,700 | the rotozoomer |
| `src/greets.s` | 800 | addresses and the hill of dots |
| `src/vector.s` | 3,500 | credits, line vectors, falling star |
| `src/end.s` | 1,600 | "Game over", last rotozoomer, long text |
| `src/point.s` | 1,750 | **LEMON-POINT, the secret intro** |
| `src/logodata.s` | 750 | copper tables and logo for `logos.s` |
| `src/rootblock.s` | 50 | leftovers of AmigaDOS |
| `src/disk.s` | 80 | the disk |
| `src/hardware.i` | | custom chip registers |
| `src/data/` | | pictures, fonts, modules, animations |
| `src/hints/` | | 14 decisions of ProPack, see [below](#how-this-was-made-and-what-is-a-guess) |

## What happens, from power on to the end

1. **`boot.s`** The boot block takes the machine at once: it points the `TRAP #0`
   vector at itself, executes `TRAP #0` and never comes back, so everything runs in
   supervisor mode. It copies itself to `$67800`, fades the screen from white
   to black, and reads the loader with the `trackdisk.device` that Kickstart still has open.
   It asks exec for memory at `$80000` (1 MB chip), `$c00000` (trapdoor) or
   `$200000` (fast), and jumps to `$68000`. The OS is not used again.
2. **`loader.s`** looks at the mouse buttons (see [Hidden things](#hidden-things)), refuses to run
   without extra memory, on accelerated machines and on AGA, and then loads the title.
   Behind the title picture it loads **the whole demo**; most of it stays packed in
   the extra memory. Only one texture is read later.
3. **`main.s`** is at `$800` until the end. It starts the music and then calls one part after
   the other. Each part gets five addresses in `d0-d4`: the extra memory,
   the interrupt routine, the frame counter, the depacker and the disk loader.
4. The parts are independent programs with a fixed address. The two small
   ones (`text.s`, `greets.s`) are there to **hide the unpacking** of the next big one: they
   run in the vertical blank interrupt, at `$70000` and `$60000`, while the main
   program unpacks to `$3c000` below them.

Timing is done with the frame counter: *"wait until frame 25, and if it is
already later, turn the screen black until the left mouse button is pressed"*. That was
a debugging aid, and it was never removed: if a machine is too slow you will see a black
screen, and a click continues.

## Memory

| Address | Content |
|---|---|
| `$00800-$3ae1b` | `main.s` with the depacker, the trackloader and the main module |
| `$3c000-...` | the current big part and, right behind it, its screens |
| `$5d000-$7fcff` | during the first part: `logodata.s` |
| `$60000` / `$70000` | `greets.s` / `text.s` |
| `$67800` / `$68000` | boot block / loader, during loading |
| `$30000` / `$10000` | title part / secret intro |

Extra memory (512 KB, "ExtMem"):

| Offset | Content |
|---|---|
| `$00000` | animation of "PRESENTS", unpacked; then 8 textures of 32 KB (`zoom.s`); then the texture of `end.s` |
| `$2b000` `$3a000` `$30000` | plasma, text, rotozoomer (packed) |
| `$40000` `$42000` `$50000` | greetings, credits + vectors, end (packed) |
| `$58000` `$65cd9` `$70ece` | the three line animations |

## The disk

There is no file system: every address is a sector number in the code.

| Sectors | Content |
|---|---|
| 0–1 | boot block |
| 2–51 | loader |
| 52–142 | animation of "PRESENTS" (packed) |
| 144–194 | `logos.s` (packed) |
| 196–227 | `plasma.s` (packed) |
| 228–236 | `text.s` (packed) |
| 238–303 | `zoom.s` (packed) |
| 304–312 | `greets.s` (packed) |
| 314–342 | `vector.s` (packed) |
| 344–653 | three line animations, **not** packed: `x1,y1,x2,y2` as bytes, `$ff` = next frame, `$fe` = end |
| **654–655** | **forgotten**: start of an older `end.s` |
| 656–693 | `end.s` (packed) |
| 694–757 | texture for `end.s`, 128×128 words |
| 758–879 | `(W)XCOPY` filler |
| **880–881** | **forgotten**: AmigaDOS root block and bitmap |
| 882–999 | `(W)XCOPY` filler |
| 1000–1075 | `logodata.s` (packed) |
| 1090–1169 | `(W)XCOPY` filler |
| 1170–1235 | `title.s` (packed) |
| 1250–1539 | `main.s` with the music (packed) |
| **1550–1749** | **hidden**: `point.s` (packed) |
| 1750–1759 | `(W)XCOPY` filler |

The gaps between the files are zeros.

## The effects, one by one

**Title (`title.s`).** The picture gets sharp in steps from 21×21 blocks to single
pixels. For blocks of N×N the blitter ANDs each Nth line with a mask that lets one pixel out of N
survive, and then smears it to the right by ORing the screen with itself, shifted by
1, 2, 4… pixels: log₂N passes instead of N. The height is free: a copper list per
size repeats the lines with the bitplane modulos.

**LEMON. turns away (`logos.s`, `logodata.s`).** The height is made with one set of bitplane
pointers per line. The width is made by changing `BPLCON1`, the scroll register, *in
the middle of the line*, every 8 pixels. These 40 MOVEs are the same in every line, so
they are a **copper subroutine**: `COP1LC` holds the return address, `COP2LC`
the list for the current width, `COPJMP2` is the call and the `COPJMP1` at its end
the return.

**PRESENTS.** The animation only stores where a column changes from clear to set. The CPU flips one
bit for each change, and the blitter goes down the screen with *line = line EOR line
above*, which fills the letters. Their colours are a single line of four planes, shown again
and again; for each dot a jump table picks one of 16 routines with the right combination of
`BSET`s, without a single test.

**Coloured blocks.** The random number is moved straight into the condition codes
(`move.w d0,ccr`). Then every `Scc` instruction makes one byte – a block of 8
pixels in one plane.

**Blinds.** The entire screen is *one* line, 148 bytes wide, repeated. One step of the blinds means
moving five pointers by 32 pixels.

**Plasma (`plasma.s`).** There is no bitmap: the copper list is the picture, with a different
`COLOR00` every 8 pixels. Each of the 31×60 blocks must be written into four lines. The
blitter does that with only channel D switched on and a constant in `BLTADAT`: a blit of 1
word × 4 lines, and `BLTDPT` then already points to the next block. So a block is four
instructions, and nobody waits for the blitter, because it is always ready in time. Every
other line is moved by 4 pixels, and two lists that do this the other way round
alternate, so the edges of the blocks melt.

**Curtain (`text.s`).** No drawing at all. The plane contains a big triangle, whose edge moves by one pixel per
line. The copper selects a line of the triangle for each display line, so the number of that
line *is* the horizontal position of the edge.

**Rotozoomer (`zoom.s`).** *"This is 68000 and Amiga hardware in perfect harmony!!!"* 192×192 pixels in blocks
of 4×4 out of 4096 colours, 25 times per second. But the copper needs 8 pixels for a MOVE; how
can a block be 4 pixels wide?

* One line of graphics, repeated all the time, has stripes of 4 pixels in
  `COLOR01`, nothing, `COLOR02`, nothing… Four bitplanes make 15 stripes, six sprites nine
  more. These 24 colours are loaded in the horizontal blank, in one line of each four.
* Between the stripes `COLOR00` shines through, and there the copper changes it live, 24 times per line.

The first kind of block needs one word: the CPU writes it. The second kind needs
four: that is a job for the blitter, as in the plasma. The loops are completely unrolled, and there are 8
textures with different brightness (256 KB) for the fades.

**Hill of dots (`greets.s`).** The CPU sets one dot per column, the sum of three sine waves. The
blitter EORs each line with the one above it, and everything below the dots is filled. Meanwhile
the next part is unpacked and the disk loader reads.

**Credits (`vector.s`).** The zooming names are stored as **edges**: a bit is set if the pixel is different from
its left neighbour. To make a name wider, 96 columns of one dot are put
somewhere else, and one exclusive blitter fill closes all the gaps. The height costs nothing: 20 WAITs in
the copper list say how often each line is repeated. The titles on the black disc wobble by
*y² · amplitude · wave* pixels.

**Line vectors.** 256 frames of ready-made coordinates per animation. The lines are **anti-aliased for
free**: the same bitplane is shown four times – as it is, one line lower, and both once more moved by one pixel
with `BPLCON1`. So the colour number tells how many bits are set in a square of 2×2 pixels. The
background inside of the window is `COLOR00`, faded by one blit into 224 lines of the copper list.

**The end (`end.s`).** Another rotozoomer, 44×46 blocks of 8×6 pixels, with the plasma method. The text is
drawn twice, into two copies of the screen one below the other, two characters per frame: it
scrolls for ever and nothing is ever copied.

## Tips and tricks

| Trick | Where |
|---|---|
| Copper subroutines with `COP1LC`/`COP2LC` as return address and call | `logos.s` `TurnLogo` |
| Chunky screens made of copper MOVEs, written by "D only" blits of a constant | `plasma.s`, `zoom.s` `DrawZoom`, `end.s` `DrawEndZoom` |
| Not waiting for the blitter where it is always ready in time | the same |
| 4 pixel blocks out of 8 pixel MOVEs | `zoom.s` |
| Sprite DMA is switched off after the first line: the sprites keep their data and repeat for free | `zoom.s` copper lists |
| A CPU copy that would take too long is divided into 8 slices, one per frame | `zoom.s` `ScrollText` |
| Filling with *line EOR line above*, or with the exclusive fill mode, after setting only the edges | `logos.s` `DrawPresents`, `greets.s` `DrawHill`, `vector.s` `DrawName` |
| Clipping for filled polygons: lines leaving at the right are closed with a vertical line | `ClipPolygon` (5 parts) |
| Anti-aliasing with four copies of one plane | `vector.s` `DrawFrame` |
| Zooming the height with the copper only | `title.s`, `logos.s`, `vector.s` |
| All the colour fades are calculated in advance, each gun with its own 8.8 step | `MakeFade` |
| A flag register as random block generator | `logos.s` `RandomBlocks` |
| Jump tables and unrolled code instead of tests | `logos.s` `DrawColours`, `title.s` |
| Replay without waiting for the sound DMA: CIA-A timer A gives level 2 interrupts that start the channels and then set the loops | `main.s` music |
| The next part is unpacked while the current one runs in the interrupt; it enters the main routine at *+4*, behind its `MOVEM` | `text.s`, `greets.s`, `end.s` |
| Tracks are read in two halves around the gap and decoded while the DMA is still busy | `loader.s` `ReadTrack` |
| CPU test: does the beam reach the next line during 110 `NOP`s? | `loader.s` |
| AGA test: bit 2 of `$dff07c`, read 256 times, because on old chips it is only bus noise | `loader.s` |
| The packed files begin with `PDR` instead of `RNC`, so that the rippers of the time did not find them | `Unpack` |

## Hidden things

* **A secret intro.** Hold **any mouse button** while the disk boots. The loader goes
  to sectors 1550–1749 and starts LEMON-POINT (`point.s`), a complete little intro
  with its own crazy music and a scroller about the group name, Melon and
  Lemon. Nothing in the demo tells you about it.
* **A message in the boot block.** 192 bytes, EORed with `$e9` (`HiddenText`):

      ***   HELLO!!! This Message Was Hidden And Now It Is Not... WhatA Total
      HERO You Are For FindingIt, Ten Golden Lemon's Would Be Your Prize But I
      Don't Have Any!!! SIGNED:PARADROID/LEMON.   ***

  The boot code even decrypts it in memory, but never shows it.
* **The checksum is a signature.** Where the boot checksum should be, there is the `*LEM` of
  `*LEMON.*`. The last long word of the block makes the sum right.
* **Error colours**: `$804` = unpack error, `$084` = read error, `$048` = exception. The
  greetings part, instead, executes an `ILLEGAL` when the disk cannot be read.
* **Hold the text** of the last part with a mouse button – the text itself says so.

## Unused routines and data

| What | Where |
|---|---|
| `WriteTrack`, `FormatTrack`: the trackloader can still write and format disks | `loader.s`, `main.s` |
| `FadeTextOut` | `loader.s` |
| `LoadExtra`, `UnpackExtra2`, `StopMusic` | `main.s` |
| `Random` | `end.s` |
| `Finished`: a flag that is set and never read | `title.s` |
| `PathSlow`, `PathMedium`: two slower versions of the turning logo | `logos.s` |
| `FadeUnused`: a colour fade that is calculated and not shown | `logos.s` |
| `PointPairs`: a list of lines, loaded into `a1` by every polygon routine and ignored | 5 parts |
| Rotation around X and Y: the angles are counted and looked up, but only `zoom.s` still has the code for them | 4 parts |
| `Unused1` / `Unused2` in both rotozoomers, `Unused1` (4,544 bytes of graphics) in the plasma part | `zoom.s`, `end.s`, `plasma.s` |
| Key handling of encrypted ProPack files: only a `ror.w #1,d5` is left | `Unpack` |

## Forgotten on the disk

* **Sectors 654–655: an older version of the end part.** Its first 1,024 bytes survived, because the final file starts
  two sectors later. The loader even loads them, together with the animations. They
  still have their header (217,976 bytes, packed to 19,107), and the first 1,052 bytes can be unpacked.
  Compared with the final version, the code that clears the screens with the blitter is missing: the
  old file simply contained 70 KB of empty screens. And the rotozoomer started after
  150 frames instead of 300.
* **Sectors 880–881: an AmigaDOS root block.** The disk was formatted before the
  data was written around it. Name: `PaRaDrOiD/LeMoM.` (sic), date: **20 September 1993, 14:39**. No files.
* **`(W)XCOPY`** in 330 sectors: the pattern that X-Copy writes when it formats.
* **Traces of the last test run.** Several files were saved from memory *after* running them:
  the loader still has a stack with an exception frame (`SR=$2700`, `PC=$826`, inside
  `main.s`), the main program contains the address of Paradroid's extra memory
  (`$c00000`), and the screens of the secret intro are still full of the star.

## A bug, after all these years

The last rotozoomer (`end.s`) reads its texture from **`$c00000`**. That address is
a constant in `TexturePtr`; nothing ever changes it, although the greetings part loads the texture
to *whatever extra memory was found*. The big rotozoomer does it right and copies `ExtMem` to its own
`TexturePtr`.

On an A500 with 512 KB in the trapdoor, like the coder's own, both are the same and everything is
fine. With 1 MB of chip memory or with fast memory at `$200000` the effect shows whatever is at
`$c00000`. The fix would be one instruction, `move.l ExtMem,TexturePtr`, but
then the disk would not be the original any more – so it is described in the source, and not
corrected.

## How this was made, and what is a guess

The sources were made from the disk image with the disassembler in `tools/`:

* `disasm.py`, `m68k.py` … – the tools that were there already;
* `mksrc.py` + `maps/*.map` – all names and comments, as notes on addresses; it writes `src/*.s`;
* `diskdata.py` – extracts what is not a program (animations, texture, logo tables, hints);
* `pdrpack.py` – packer and depacker.

`src/` is complete without them; only `make` needs `pdrpack.py`. If you want to change the demo, edit `src/*.s`
and do not run `mksrc.py` again, as it would overwrite your work.

Please keep in mind:

* **Names and comments are not Paradroid's.** The disk contains no symbols. They were written from the behaviour
  of the code, in the style of the time. Only the code and the data are original.
* **The packer needs 14 hints.** `pdrpack.py` makes the same choices as ProPack for 7 of the 12 packed files. In the
  other five there are 14 places where ProPack took another match, for reasons inside of its search
  tables. They are listed in `src/hints/`. They change nothing in the unpacked data.
* **Origins that are likely, but not signed:** the trackloader and the depacker are Rob Northen's (the format is
  ProPack method 1, checksum included); the module layout is the one of the Pha Packer.
* The proof is the identical disk image. The rebuilt disk was not tested on a real Amiga – it is the
  same disk.
* Labels are used everywhere, so code can be inserted and still assembles, but a few
  things have fixed places: screens behind the parts (`equ` lines at the top), the load
  addresses, and the sector numbers in `disk.s`.
