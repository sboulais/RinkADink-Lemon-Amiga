*****************************************************************************
*
*   RINK A DINK  -  LEMON. 1993
*
*   Leftovers of AmigaDOS in the middle of the disk (sectors 880-881).
*
*****************************************************************************

* The demo never reads these two sectors: it has no files, only a track loader.  But the
* disk was formatted (and named!) with the Workbench or a disk tool before the data was
* written around them, so here is the date of the final disk:
* 20 September 1993, 14:39.

*----------------------------------------------------------------------------
* Root block.
*----------------------------------------------------------------------------
RootBlock:
	dc.l	2				; type: T.HEADER
	dc.l	0,0
	dc.l	72				; size of the hash table
	dc.l	0
	dc.l	$91d955c1			; checksum
	ds.l	72				; hash table: not one file
	dc.l	1				; bitmap is valid
	dc.l	881				; block of the bitmap
	ds.l	25
	dc.l	5741,879,72			; root changed: day 5741 since 1.1.1978, 14:39
	dc.b	16,"PaRaDrOiD/LeMoM."		; name of the disk (yes, with two Ms)
	ds.b	31-16
	ds.l	2
	dc.l	0,0,0				; disk changed: never, not one file was saved
	dc.l	5741,879,72			; disk created
	dc.l	0,0,0
	dc.l	1				; secondary type: ST.ROOT

*----------------------------------------------------------------------------
* Bitmap: 1 = free.  Only the two blocks above are in use, says AmigaDOS...
*----------------------------------------------------------------------------
Bitmap:
	dc.l	$c000c037			; checksum
	dcb.l	27,$ffffffff
	dc.l	$ffff3fff			; blocks 880 and 881
	dcb.l	26,$ffffffff
	dc.l	$3fffffff			; blocks 2-1759 are 1758 bits
	ds.l	72

	end
