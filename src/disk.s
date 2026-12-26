*****************************************************************************
*
*   RINK A DINK  -  LEMON. 1993
*
*   The disk: 80 tracks * 2 sides * 11 sectors.
*
*****************************************************************************

* There is no directory and there are no files; every part knows the sector numbers it
* wants.  The "build/" files are made by the Makefile: the ".bin" files come directly
* from vasm, the ".pdr" files were packed after that (see tools/pdrpack.py).

SECTOR	macro					; go on at this sector
	ds.b	(\1)*512-(*-Disk)
	endm

FILLER	macro					; so many sectors that were never written:
	rept	(\1)*512/8			; this is what X-Copy leaves in each of
	dc.b	"(W)XCOPY"			; them when it formats a disk
	endr
	endm

Disk:
	incbin	"build/boot.bin"		; 0: boot block
	SECTOR	2
	incbin	"build/loader.bin"		; 2: loader

; loaded by the loader while the title picture is on the screen
	SECTOR	52
	incbin	"build/presents.pdr"		; animation of "PRESENTS"
	SECTOR	144
	incbin	"build/logos.pdr"
	SECTOR	196
	incbin	"build/plasma.pdr"
	SECTOR	228
	incbin	"build/text.pdr"
	SECTOR	238
	incbin	"build/zoom.pdr"
	SECTOR	304
	incbin	"build/greets.pdr"
	SECTOR	314
	incbin	"build/vector.pdr"
	SECTOR	344				; not packed: three line animations
	incbin	"data/anim_1.bin"
	incbin	"data/anim_2.bin"
	incbin	"data/anim_3.bin"
	SECTOR	654				; FORGOTTEN: the first two sectors of an
	incbin	"data/forgotten_end.bin"	; older version of the end part
	SECTOR	656
	incbin	"build/end.pdr"
	SECTOR	694				; not packed: texture for the end part
	incbin	"data/end_texture.bin"
	SECTOR	758

; empty, but AmigaDOS was here
	FILLER	880-758
	incbin	"build/rootblock.bin"		; FORGOTTEN: root block and bitmap
	dc.l	0				; 882: filler again, but without its
	dc.b	"COPY"				; first longword
	rept	63
	dc.b	"(W)XCOPY"
	endr
	FILLER	1000-883

; loaded by the main program
	incbin	"build/logodata.pdr"		; 1000: tables and LEMON. logo
	SECTOR	1090
	FILLER	1170-1090

; loaded by the loader, at the very beginning
	incbin	"build/title.pdr"		; 1170: title picture
	SECTOR	1250
	incbin	"build/main.pdr"		; main program and music

; HIDDEN: keep a mouse button pressed while booting
	SECTOR	1550
	incbin	"build/point.pdr"		; the secret intro LEMON-POINT
	SECTOR	1750
	FILLER	1760-1750

	end
