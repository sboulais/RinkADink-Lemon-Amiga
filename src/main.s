*----------------------------------------------------------------------------
* main.s - Main program, parts loader and music
* The program that stays in memory during the whole demo: it unpacks and calls the
* parts, one after the other, and plays the music from the interrupt.
*
* Memory map while it runs:
*   $00800-$3ae1b  this program and the music
*   $3c000-        the current part ($60000 and $70000 are used by the small ones)
*   $5d000-        tables and logo of the first part
*   ExtMem         the packed parts, loaded while the title picture was shown
*----------------------------------------------------------------------------

	include	"hardware.i"

PARTLOW		equ	$3c000		; the big parts run here
LOGODATA	equ	$5d000		; data of the logo part
PARTGREETS	equ	$60000		; the greetings here
PARTTEXT	equ	$70000		; and the text part here
EXTMEM_PLASMA	equ	$2b000		; packed plasma part
EXTMEM_TEXT	equ	$3a000		; packed text part
EXTMEM_GREETS	equ	$40000		; packed greetings
EXTMEM_END	equ	$50000		; packed end part
dl_drive	equ	-$24		; drive number
dl_sector	equ	-$22		; first sector
dl_count	equ	-$20		; sectors still to be transferred
dl_mode		equ	-$1e		; bit 15: motor off, low byte: 0/1/2
dl_data		equ	-$1c		; address of the data
dl_mfm		equ	-$18		; MFM buffer
dl_step		equ	-$14		; 2: one side out of two
dl_track	equ	-$12		; track*2+side
dl_first	equ	-$10		; first sector in this track
dl_todo		equ	-$e		; number of sectors in this track
dl_before	equ	-$c		; sectors before the gap
dl_after	equ	-$a		; sectors after the gap
dl_index	equ	-8		; sector being decoded
dl_found	equ	-6		; sectors transferred so far
dl_done		equ	-4		; one bit per sector
dl_intreq	equ	-2		; fake INTREQR for the second read
mfm_head	equ	8		; sector header: format, track, sector, gap
mfm_hsum	equ	$30		; checksum of the header
mfm_dsum	equ	$38		; checksum of the data
mfm_data	equ	$40		; 512 data bytes: odd bits, then even bits
MFMSIZE		equ	$440		; size of an encoded sector
ch_note		equ	0		; instrument.b, note.b, effect.b, parameter.b
ch_fx		equ	2		; effect, low nibble
ch_param	equ	3		; its parameter
ch_start	equ	4		; start of the sample
ch_length	equ	8		; its length in words
ch_loop		equ	$a		; start of the loop
ch_looplen	equ	$e		; length of the loop
ch_period	equ	$10
ch_finetune	equ	$12
ch_volume	equ	$13
ch_dma		equ	$14		; DMA bit of the channel
ch_portspeed	equ	$16		; tone portamento: speed
ch_target	equ	$18		; and the period to reach
ch_vibrato	equ	$1a		; speed and depth
ch_vibpos	equ	$1b
ch_tremolo	equ	$1c
ch_trempos	equ	$1d
ch_offset	equ	$20		; last sample offset
ch_repeat	equ	$28		; -n: the same note data for n rows
ch_tuning	equ	$2a		; offset into the period table
CHSIZE		equ	$2c
mod_pos		equ	$1b2		; position in the song * 4
mod_len		equ	$1b4		; length of the song * 4
mod_rows	equ	$1b6		; rows left in the pattern
mod_speed	equ	$1b8
mod_tick	equ	$1b9
mod_ptr		equ	$1ba		; next row
mod_timer	equ	$1be		; $19: an effect needs the timer interrupt
mod_song	equ	$1c0		; offsets of the patterns, in play order

	org	$800


Main:
	move.l	d0,ExtMem			; extra memory, from the loader
	move.w	#$2700,sr			; the usual cleaning
	lea	CUSTOM,a6
	lea	MFMBuffer,sp
	move.w	#$7fff,INTENA(a6)		; interrupts all
	move.w	#$7fff,INTREQ(a6)		; clear requests all
	move.w	#$7fff,DMACON(a6)		; disable all
	move.w	#$7fff,ADKCON(a6)
	move.w	#$2000,sr
	bsr.w	SetVectors
	move.l	#FrameInt,VEC_LEVEL3.w
	jsr	StartMusic			; music on
	move.l	#CL_Logos,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.w	#$87e0,DMACON(a6)		; enable SPRITE+BLITTER+COPPER+BITPLANE+MASTER+BLITHOG
	move.w	#$c010,INTENA(a6)		; enable COPER+INTEN
; the logo part needs 48 KB of tables and pictures: sectors 1000-1086
	lea	LOGODATA,a0
	move.w	#1000,d1
	moveq	#87,d2
	bsr.w	LoadSectors
	lea	LOGODATA,a0
	lea	LOGODATA,a1
	moveq	#-1,d1
	bsr.w	UnpackHere
; first part: already unpacked by the loader
	lea	PARTLOW,a0
	bsr.w	RunPart
; black screen, no frame interrupt list any more
	bsr.w	WaitVBL
	move.w	#0,BlackLine
	move.l	#CL_Black,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
; plasma
	lea	EXTMEM_PLASMA,a0
	lea	PARTLOW,a1
	moveq	#50,d1
	bsr.w	UnpackExtra
	lea	PARTLOW,a0
	bsr.w	RunPart
; text; it unpacks the rotozoomer behind the scenes, which is called next
	lea	EXTMEM_TEXT,a0
	lea	PARTTEXT,a1
	moveq	#20,d1
	bsr.w	UnpackExtra
	lea	PARTTEXT,a0
	bsr.w	RunPart
	lea	PARTLOW,a0
	bsr.w	RunPart
; greetings; they do the same with the credits and vectors
	lea	EXTMEM_GREETS,a0
	lea	PARTGREETS,a1
	moveq	#20,d1
	bsr.w	UnpackExtra
	lea	PARTGREETS,a0
	bsr.w	RunPart
	lea	PARTLOW,a0
	bsr.w	RunPart
; at the end nothing is needed from the disk any more
	bsr.w	WaitVBL
	move.w	#$253,BlackLine
	move.l	#CL_Black,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	lea	EXTMEM_END,a0
	lea	PARTLOW,a1
	moveq	#50,d1
	bsr.w	UnpackExtra
	lea	PARTLOW,a0
	bsr.w	RunPart
.forever
	bra.s	.forever			; the last part never returns

*----------------------------------------------------------------------------
* Run the part at a0.  Each one gets the addresses of what it may need:
*   d0  extra memory        d1  interrupt routine    d2  frame counter
*   d3  depacker            d4  disk loader
*----------------------------------------------------------------------------
RunPart:
	move.l	ExtMem(pc),d0
	move.l	#FrameInt,d1
	move.l	#FrameCount,d2
	move.l	#Unpack,d3
	move.l	#DiskLoad,d4
	jmp	(a0)

*----------------------------------------------------------------------------
* Load d2 sectors from sector d1 to a0.
*----------------------------------------------------------------------------
LoadSectors:
	moveq	#0,d0
	move.w	#$8000,d3
	jsr	DiskLoad
	tst.l	d0
	bne.w	ReadError
	rts

*----------------------------------------------------------------------------
* The same into the extra memory.  Not used.
*----------------------------------------------------------------------------
LoadExtra:
	moveq	#0,d0
	move.w	#$8000,d3
	add.l	ExtMem(pc),a0
	jsr	DiskLoad
	tst.l	d0
	bne.w	ReadError
	rts

*----------------------------------------------------------------------------
* Unpack from the extra memory (a0) to a1, but let at least d1 frames pass, so that
* the timing does not depend on the memory and on the luck of the drive.  When the
* unpacking took too long the screen turns black and the machine waits for a mouse
* button: I found the right values that way, and every part has a copy of it.
*----------------------------------------------------------------------------
UnpackExtra:
	clr.l	FrameCount
	add.l	ExtMem(pc),a0
	jsr	Unpack
	subq.l	#1,d0
	bmi.w	UnpackError
	tst.l	d1
	bmi.s	.done
.wait
	cmp.l	FrameCount,d1
	bgt.s	.wait
	beq.s	.done
.toolate
	clr.w	CUSTOM+COLOR00
	btst.b	#6,CIAAPRA			; left mouse button pressed?
	bne.s	.toolate
.done
	rts

*----------------------------------------------------------------------------
* The same with both addresses in the extra memory.  Not used.
*----------------------------------------------------------------------------
UnpackExtra2:
	clr.l	FrameCount
.start
	add.l	ExtMem(pc),a0
	add.l	ExtMem(pc),a1
	jsr	Unpack
	subq.l	#1,d0
	bmi.w	UnpackError
	tst.l	d1
	bmi.s	.done
.wait
	cmp.l	FrameCount,d1
	bgt.s	.wait
	beq.s	.done
.toolate
	clr.w	CUSTOM+COLOR00
	btst.b	#6,CIAAPRA			; left mouse button pressed?
	bne.s	.toolate
.done
	rts

*----------------------------------------------------------------------------
* And without any extra memory.  d1 < 0: do not wait.
*----------------------------------------------------------------------------
UnpackHere:
	clr.l	FrameCount
	jsr	Unpack
	subq.l	#1,d0
	bmi.w	UnpackError
	tst.l	d1
	bmi.s	.done
.wait
	cmp.l	FrameCount,d1
	bgt.s	.wait
	beq.s	.done
.toolate
	clr.w	CUSTOM+COLOR00
	btst.b	#6,CIAAPRA			; left mouse button pressed?
	bne.s	.toolate
.done
	rts

*----------------------------------------------------------------------------
* Send every exception and trap vector to the exception screen.
*----------------------------------------------------------------------------
SetVectors:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	#Exception,d0
	lea	$8,a0
.loop
	move.l	d0,(a0)+
	cmp.l	#$400,a0
	bne.s	.loop
	movem.l	(sp)+,d0-d7/a0-a6
	rts

*----------------------------------------------------------------------------
* Error screens: $804 unpack error, $084 read error, $048 exception.
*----------------------------------------------------------------------------
UnpackError:
	move.w	#$804,ErrorColour
	bra.s	ErrorScreen

ReadError:
	move.w	#132,ErrorColour
	bra.s	ErrorScreen

Exception:
	move.w	#72,ErrorColour

ErrorScreen:
	moveq	#0,d0
	move.w	#$7fff,d1
	lea	CUSTOM,a6
	move.w	d1,DMACON(a6)
	move.w	d1,INTENA(a6)
	move.w	d1,INTREQ(a6)
	move.w	d1,ADKCON(a6)
	move.w	d0,AUD0VOL(a6)			; silence
	move.w	d0,AUD1VOL(a6)
	move.w	d0,AUD2VOL(a6)
	move.w	d0,AUD3VOL(a6)
	move.l	d0,SPR0DATA(a6)			; no sprites
	move.l	d0,SPR1DATA(a6)
	move.l	d0,SPR2DATA(a6)
	move.l	d0,SPR3DATA(a6)
	move.l	d0,SPR4DATA(a6)
	move.l	d0,SPR5DATA(a6)
	move.l	d0,SPR6DATA(a6)
	move.l	d0,SPR7DATA(a6)
	move.l	#CL_Error,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.w	#$83c0,DMACON(a6)		; enable BLITTER+COPPER+BITPLANE+MASTER
.hang
	jmp	.hang
CL_Error:
	dc.w	DIWSTRT,$a371
	dc.w	DIWSTOP,$add1
	dc.w	DDFSTRT,$0080
	dc.w	DDFSTOP,$0088
	dc.w	BPL1MOD,$0004
	dc.w	BPL2MOD,$0004
	dc.w	BPLCON0,$2200			; 2 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0000
	dc.w	SPR0PTH,NoSprite>>16,SPR0PTL,NoSprite&$ffff
	dc.w	SPR1PTH,NoSprite>>16,SPR1PTL,NoSprite&$ffff
	dc.w	SPR2PTH,NoSprite>>16,SPR2PTL,NoSprite&$ffff
	dc.w	SPR3PTH,NoSprite>>16,SPR3PTL,NoSprite&$ffff
	dc.w	SPR4PTH,NoSprite>>16,SPR4PTL,NoSprite&$ffff
	dc.w	SPR5PTH,NoSprite>>16,SPR5PTL,NoSprite&$ffff
	dc.w	SPR6PTH,NoSprite>>16,SPR6PTL,NoSprite&$ffff
	dc.w	SPR7PTH,NoSprite>>16,SPR7PTL,NoSprite&$ffff
	dc.w	BPL1PTH,ErrorPic>>16,BPL1PTL,ErrorPic&$ffff
	dc.w	BPL2PTH,(ErrorPic+4)>>16,BPL2PTL,(ErrorPic+4)&$ffff
	dc.w	COLOR00
ErrorColour:
	dc.w	$0000
	dc.w	COLOR01,$0fff
	dc.w	COLOR02,$0444
	dc.w	COLOR03,$0000
	dc.w	$ffff,$fffe			; end of list
ErrorPic:
	dc.w	$3e7c,$f9fe,$3e7c,$f9fe
	dc.w	$5dbb,$76ed,$63c7,$8f1b
	dc.w	$b76e,$ddbf,$c993,$2649
	dc.w	$efdf,$bf7f,$9932,$64f9
	dc.w	$ffff,$ddef,$9932,$6619
	dc.w	$ffff,$b7ff,$9932,$4fc9
	dc.w	$ffff,$efff,$9932,$1fc9
	dc.w	$f7ef,$f7ff,$9932,$74cf
	dc.w	$bd7b,$c5ef,$c386,$4619
	dc.w	$7eff,$c3ff,$7eff,$c3ff

*============================================================================
* PDR depacker.  This is Rob Northen's ProPack, method 1 (Huffman coded LZ77),
* with the "RNC" signature patched to "PDR"$01, so that the usual rippers of 1993
* did not recognise the files.
*   a0  packed file        a1  destination, may be the same address
* d0 returns the unpacked size, or 0 when the file is not packed.
* When source and destination overlap the packed data is first moved to the end
* of the destination, and the few bytes that stick out are saved on the stack.
*============================================================================
Unpack:
	moveq	#0,d0
	movem.l	d0-d7/a0-a6,-(sp)
	lea	-$180(sp),sp			; room for three Huffman tables
	move.l	sp,a2
	bsr.w	GetLong
	moveq	#0,d1
	cmpi.l	#$50445201,d0			; "PDR",1
	bne.w	.notpacked
	bsr.w	GetLong
	move.l	d0,$180(sp)			; return the unpacked size in d0
	lea	$a(a0),a3			; a3 = packed data, skip the CRCs
	move.l	a1,a5				; a5 = destination
	lea	0(a5,d0.l),a6			; a6 = end of the destination
	bsr.w	GetLong				; packed size
	lea	0(a3,d0.l),a4			; a4 = end of the packed data
	clr.w	-(sp)				; no saved bytes so far
	cmp.l	a4,a5				; destination above the source:
	bcc.s	.start				; no need to move it
	moveq	#0,d0
	move.b	-2(a3),d0			; safety margin given by the packer
	lea	0(a6,d0.l),a0
	cmp.l	a4,a0
	bls.s	.start				; the data may stay where it is
; move the packed data out of the way
	addq.w	#2,sp
	move.l	a4,d0
	btst.l	#0,d0
	beq.s	.even
	addq.w	#1,a4
	addq.w	#1,a0
.even
	move.l	a0,d0
	btst.l	#0,d0
	beq.s	.even2
	addq.w	#1,a0
.even2
	moveq	#0,d0
.save
	cmp.l	a0,a6				; save the bytes that will be
	beq.s	.saved
	move.b	-(a0),d1
	move.w	d1,-(sp)			; overwritten behind the destination
	addq.b	#1,d0
	bra.s	.save
.saved
	move.w	d0,-(sp)
	add.l	d0,a0
.move
	lea	-$20(a4),a4			; copy downwards, 32 bytes a time
	movem.l	(a4),d0-d7
	movem.l	d0-d7,-(a0)
	cmp.l	a3,a4
	bhi.s	.move
	sub.l	a4,a3				; a3 follows the data
	add.l	a0,a3
.start
	moveq	#0,d7
	move.b	1(a3),d6			; the bit buffer is little endian
	rol.w	#8,d6
	move.b	(a3),d6
	moveq	#2,d0				; skip two flag bits (lock, key)
	moveq	#2,d1
	bsr.w	GetBits
.block
	move.l	a2,a0				; table 1: length of the literals
	bsr.w	MakeTable
	lea	$80(a2),a0			; table 2: distance of the match
	bsr.w	MakeTable
	lea	$100(a2),a0			; table 3: length of the match
	bsr.w	MakeTable
	moveq	#-1,d0				; number of pairs in the block
	moveq	#16,d1
	bsr.w	GetBits
	move.w	d0,d4
	subq.w	#1,d4
	bra.s	.literals
.match
	lea	$80(a2),a0
	moveq	#0,d0
	bsr.s	GetCode				; distance
	neg.l	d0
	lea	-1(a5,d0.l),a1			; a1 = where to copy from
	lea	$100(a2),a0
	bsr.s	GetCode				; length
	move.b	(a1)+,(a5)+
.copy
	move.b	(a1)+,(a5)+
	dbf	d0,.copy
.literals
	move.l	a2,a0
	bsr.s	GetCode
	subq.w	#1,d0
	bmi.s	.next
.literal
	move.b	(a3)+,(a5)+			; copy the plain bytes
	dbf	d0,.literal
; refill the bit buffer: 16 fresh bits behind the ones that are left
	ror.w	#1,d5				; (key of the encrypted ProPack files)
	move.b	1(a3),d0
	rol.w	#8,d0
	move.b	(a3),d0
	lsl.l	d7,d0
	moveq	#1,d1
	lsl.w	d7,d1
	subq.w	#1,d1
	and.l	d1,d6
	or.l	d0,d6
.next
	dbf	d4,.match
	cmp.l	a6,a5				; everything done?
	bcs.s	.block
	move.w	(sp)+,d0			; put back the saved bytes
	beq.s	.done
.restore
	move.w	(sp)+,d1
	move.b	d1,(a5)+
	subq.b	#1,d0
	bne.s	.restore
.done
	bra.s	.exit
.notpacked
	move.l	d1,$180(sp)
.exit
	lea	$180(sp),sp
	movem.l	(sp)+,d0-d7/a0-a6
	rts

*----------------------------------------------------------------------------
* Read one Huffman code.  a0 = table of 16 (mask, code) pairs followed by the
* length of each code and its number of extra bits.  Result in d0.
*----------------------------------------------------------------------------
GetCode:
	move.w	(a0)+,d0
	and.w	d6,d0
	sub.w	(a0)+,d0
	bne.s	GetCode				; try the next code
	move.b	$3c(a0),d1			; length of the code
	sub.b	d1,d7
	bge.s	.enough
	bsr.s	RefillBits
.enough
	lsr.l	d1,d6
	move.b	$3d(a0),d0			; number of value bits
	cmpi.b	#2,d0				; 0 and 1 are the value itself
	blt.s	.done
	subq.b	#1,d0
	move.b	d0,d1
	move.b	d0,d2
	move.w	$3e(a0),d0			; mask of the extra bits
	and.w	d6,d0
	sub.b	d1,d7
	bge.s	.enough2
	bsr.s	RefillBits
.enough2
	lsr.l	d1,d6
	bset.l	d2,d0				; the top bit is implied
.done
	rts

*----------------------------------------------------------------------------
* Get d1 bits (mask in d0) out of the bit buffer d6; d7 = number of bits left.
*----------------------------------------------------------------------------
GetBits:
	and.w	d6,d0
	sub.b	d1,d7
	bge.s	.enough
	bsr.s	RefillBits
.enough
	lsr.l	d1,d6
	rts

*----------------------------------------------------------------------------
* Fetch 16 more bits from (a3)+ into the bit buffer.
*----------------------------------------------------------------------------
RefillBits:
	add.b	d1,d7
	lsr.l	d7,d6
	swap	d6
	addq.w	#4,a3
	move.b	-(a3),d6
	rol.w	#8,d6
	move.b	-(a3),d6
	swap	d6
	sub.b	d7,d1
	moveq	#16,d7
	sub.b	d1,d7
	rts

*----------------------------------------------------------------------------
* Read a long word, a0 may be odd.
*----------------------------------------------------------------------------
GetLong:
	moveq	#3,d1
.byte
	lsl.l	#8,d0
	move.b	(a0)+,d0
	dbf	d1,.byte
	rts

*----------------------------------------------------------------------------
* Build a decoding table at a0: the file only holds the length of each code, the
* (canonical) codes themselves are worked out here.
*----------------------------------------------------------------------------
MakeTable:
	moveq	#31,d0
	moveq	#5,d1				; number of codes, 0-31
	bsr.s	GetBits
	subq.w	#1,d0
	bmi.s	.empty
	move.w	d0,d2
	move.w	d0,d3
	lea	-$10(sp),sp			; room for the 16 lengths
	move.l	sp,a1
.length
	moveq	#15,d0
	moveq	#4,d1				; 4 bits per length
	bsr.s	GetBits
	move.b	d0,(a1)+
	dbf	d2,.length
	moveq	#1,d0				; d0 = $80000000 >> length
	ror.l	#1,d0
	moveq	#1,d1
	moveq	#0,d2				; d2 = current code
	movem.l	d5-d7,-(sp)
.pass
	move.w	d3,d4
	lea	$c(sp),a1
.search
	cmp.b	(a1)+,d1			; a code of this length?
	bne.s	.other
	moveq	#1,d5
	lsl.w	d1,d5
	subq.w	#1,d5
	move.w	d5,(a0)+			; mask
	move.l	d2,d5
	swap	d5
	move.w	d1,d7
	subq.w	#1,d7
.reverse
	roxl.w	#1,d5				; reverse the bits of the code
	roxr.w	#1,d6
	dbf	d7,.reverse
	moveq	#16,d5
	sub.b	d1,d5
	lsr.w	d5,d6
	move.w	d6,(a0)+			; code
	move.b	d1,$3c(a0)			; length
	move.b	d3,d5
	sub.b	d4,d5
	move.b	d5,$3d(a0)			; number of extra bits
	moveq	#1,d6
	subq.b	#1,d5
	lsl.w	d5,d6
	subq.w	#1,d6				; mask of the extra bits
	move.w	d6,$3e(a0)
	add.l	d0,d2				; next code
.other
	dbf	d4,.search
	lsr.l	#1,d0
	addq.b	#1,d1				; next length
	cmpi.b	#17,d1
	bne.s	.pass
	movem.l	(sp)+,d5-d7
	lea	$10(sp),sp
.empty
	rts

*============================================================================
* Hardware trackloader, straight from the "professional" protection kits of the
* time (interface and error codes are those of Rob Northen's one).  Reads
* AmigaDOS sectors, without the OS and without any interrupt.
*   d0  drive (bits 0-1), bit 2: 40 track disk in an 80 track format
*   d1  first sector (0-1759)       d2  number of sectors
*   d3  low byte: 0 read, 1 write, 2 format;  bit 15: stop the motor when done
*   a0  data                        a1  MFM buffer (below the music)
* d0 returns 0 or an error:
*   24 no header found      25 data checksum      26 missing sectors
*   27 bad header           28 write protected    29 no disk in the drive
*   30 no drive, or beyond the end of the disk
* The demo only reads; the write and format code came along for free.
*============================================================================
DiskLoad:
	lea	MFMBuffer,a1
	movem.l	d1-d7/a0-a5,-(sp)
	link	a6,#-36
	move.w	d0,d4
	andi.w	#3,d4
	move.w	d4,dl_drive(a6)
	move.w	d1,dl_sector(a6)
	move.w	d2,dl_count(a6)
	move.w	d3,dl_mode(a6)
	move.l	a0,dl_data(a6)
	move.l	a1,dl_mfm(a6)
	ror.w	#2,d0
	andi.w	#1,d0
	addq.w	#1,d0
	move.w	d0,dl_step(a6)
	moveq	#0,d0
	move.w	d2,d3
	beq.w	.exit				; nothing to do
	moveq	#30,d0
	add.w	d1,d3
	cmp.w	#$6e0,d3			; is it behind the last sector?
	bgt.w	.bad				; 1760 sectors on a disk
	andi.l	#$ffff,d1
	divu.w	#11,d1				; sector / 11
	cmpi.w	#1,dl_step(a6)
	beq.s	.dside
	add.w	d1,d1
.dside
	move.w	d1,dl_track(a6)
	swap	d1				; the remainder: first sector
	move.w	d1,dl_first(a6)
	bsr.w	MotorOn				; motor on
	tst.b	dl_mode+1(a6)			; writing?
	beq.s	.track
	bsr.w	MakeGap				; prepare the gap
.track
	move.w	dl_first(a6),d0
	moveq	#11,d1				; how many sectors of this track?
	sub.w	d0,d1
	cmp.w	dl_count(a6),d1
	ble.s	.last
	move.w	dl_count(a6),d1
.last
	move.w	d1,dl_todo(a6)
	bsr.s	ReadTrack			; read it
	bne.s	.exit				; error
	tst.b	dl_mode+1(a6)			; writing?
	beq.s	.next
	bsr.w	WriteTrack			; write it back
	bne.s	.exit
.next
	move.w	dl_count(a6),d0
	sub.w	dl_todo(a6),d0
	beq.s	.exit				; no more sectors
	move.w	d0,dl_count(a6)
	move.w	dl_todo(a6),d0
	lsl.l	#8,d0
	add.l	d0,d0				; * 512
	add.l	d0,dl_data(a6)
	clr.w	dl_first(a6)			; next tracks start at sector 0
	move.w	dl_step(a6),d0
	add.w	d0,dl_track(a6)
	bra.s	.track
.exit
	move.l	d0,-(sp)
	bsr.w	MotorOff			; stop the motor
	move.l	(sp)+,d0
	beq.s	.bad
	moveq	#0,d1				; d1 returns the bad sector
	move.w	dl_track(a6),d1
	cmpi.w	#1,dl_step(a6)
	beq.s	.calc
	lsr.w	#1,d1
.calc
	mulu.w	#11,d1
	add.w	dl_first(a6),d1
	add.w	dl_found(a6),d1
	move.l	d1,$28(sp)
.bad
	unlk	a6
	tst.l	d0
	movem.l	(sp)+,d1-d7/a0-a5
	rts

*----------------------------------------------------------------------------
* Read one track and decode the wanted sectors, three tries.  The track is read
* in two parts, around the gap, and decoded while the DMA is still running.
*----------------------------------------------------------------------------
ReadTrack:
	moveq	#2,d4
.again
	clr.w	dl_done(a6)
	clr.w	dl_found(a6)
	clr.w	dl_index(a6)
	move.w	dl_track(a6),d2
	bsr.w	Seek				; move the head
	bne.w	.error
	moveq	#29,d0
	btst.b	#2,CIAAPRA			; disk in the drive?
	beq.w	.error
	moveq	#0,d0
	cmpi.b	#2,dl_mode+1(a6)		; format: do not read
	beq.w	.out
	move.l	dl_mfm(a6),a5
	lea	$400(a5),a5
	move.l	#$aaaaaaaa,(a5)
	move.w	#$4489,4(a5)
	bsr.w	ClearMarks
	bsr.w	FindGap				; find out where the gap is
	bne.s	.error
	move.w	dl_before(a6),d0		; sectors before the gap
	beq.s	.rest
	mulu.w	#$440,d0
	lea	6(a5),a0
	bsr.w	StartRead			; read those first
	lea	CUSTOM+INTREQR,a4
	bsr.w	DecodeSectors			; decode as the data comes in
	bne.s	.retry
	cmpi.b	#1,dl_mode+1(a6)
	beq.s	.second				; writing: the whole track is needed
	move.w	dl_found(a6),d0
	sub.w	dl_todo(a6),d0
	beq.s	.out				; got them all?
.second
	move.l	dl_mfm(a6),a5
	lea	$400(a5),a5
	move.w	dl_before(a6),d0
	mulu.w	#$440,d0
	add.l	d0,a5
	move.l	#$aaaaaaaa,(a5)
	move.w	#$4489,4(a5)
	move.l	a5,a0
	bsr.w	FixClock			; repair the first clock bit
.rest
	move.w	dl_after(a6),d0			; sectors behind the gap
	beq.s	.check
	mulu.w	#$440,d0
	lea	6(a5),a0
	bsr.w	StartRead			; read them
	lea	dl_intreq(a6),a4		; never "finished" in there
	clr.w	(a4)
	bsr.w	DecodeSectors
	bne.s	.retry
.check
	move.w	dl_found(a6),d0
	sub.w	dl_todo(a6),d0
	beq.s	.out
	moveq	#26,d0				; some sectors are missing
.error
	move.l	d0,-(sp)
	moveq	#2,d2
	bsr.w	Seek				; shake the head: track 2, track 0
	bsr.w	FindTrack0
	move.l	(sp)+,d0
	btst.b	#2,CIAAPRA			; disk removed: give up
	beq.s	.out
.retry
	dbf	d4,.again
.out
	bra.w	StopDisk

*----------------------------------------------------------------------------
* Write the track that ReadTrack left (modified) in the MFM buffer.  Never used
* in this demo.
*----------------------------------------------------------------------------
WriteTrack:
	moveq	#2,d4
	clr.w	dl_found(a6)
	cmpi.b	#2,dl_mode+1(a6)
	bne.s	.again
	move.w	dl_track(a6),d0			; format: make a new track
	move.l	dl_mfm(a6),a0
	bsr.s	FormatTrack
.again
	bsr.w	SelectSide
	moveq	#100,d0				; head settle
	bsr.w	Delay
	moveq	#28,d0
	btst.b	#3,CIAAPRA			; write protected?
	beq.s	.exit
	lea	CUSTOM,a0
	move.w	#$4000,DSKLEN(a0)
	move.l	dl_mfm(a6),DSKPT(a0)
	move.w	#$6600,ADKCON(a0)
	move.w	#$9100,ADKCON(a0)
	cmpi.w	#80,dl_track(a6)		; precompensation for the inner tracks
	bcs.s	.start
	move.w	#$a000,ADKCON(a0)		; 140 ns
.start
	move.w	#$8010,DMACON(a0)
	move.w	#2,INTREQ(a0)
	move.w	#$d961,DSKLEN(a0)		; 6497 words, write
	move.w	#$d961,DSKLEN(a0)
	bsr.w	WaitDisk			; wait until it is done
	beq.s	.exit
	dbf	d4,.again
.exit
	move.l	d0,-(sp)
	moveq	#2,d0
	bsr.w	Delay
	move.l	(sp)+,d0
	rts

*----------------------------------------------------------------------------
* Build the 11 sector headers of an empty track d0 at a0.  Never used either.
*----------------------------------------------------------------------------
FormatTrack:
	move.l	d0,d3
	ori.w	#$ff00,d3
	swap	d3				; $ff, track, sector, sectors to gap
	move.w	#11,d3
	lea	$400(a0),a0
.sector
	addq.w	#4,a0
	move.l	#$44894489,(a0)+		; two sync words
	move.l	d3,d0
	bsr.w	PutMFM
	lea	-8(a0),a0
	bsr.w	FixClock
	moveq	#40,d1
	bsr.w	MFMSum
	bsr.w	PutMFM				; checksum of the header
	lea	-8(a0),a0
	bsr.w	FixClock
	lea	$410(a0),a0
	addi.w	#$100,d3
	subq.b	#1,d3				; next sector
	bne.s	.sector
	rts

*----------------------------------------------------------------------------
* Read headers until a good one tells how far the gap is.
*----------------------------------------------------------------------------
FindGap:
	moveq	#10,d2
.try
	lea	6(a5),a0
	move.w	#64,d0
	bsr.w	StartRead			; 128 bytes are enough
	bsr.w	WaitDisk
	bne.s	.out
	bsr.w	CheckHeader
	beq.s	.header				; checksum OK
	dbf	d2,.try
	bra.s	NoHeader
.header
	bsr.w	GetHeader
	bne.s	BadHeader
	cmp.w	dl_track(a6),d1			; right track?
	bne.s	BadHeader
	cmp.b	#11,d2
	bge.s	BadHeader
	cmp.b	#11,d3
	bgt.s	BadHeader
	subq.b	#1,d3
	move.w	d3,dl_before(a6)		; sectors before the gap
	move.w	#11,dl_after(a6)		; and behind it
	sub.w	d3,dl_after(a6)
	moveq	#0,d0
.out
	rts

NoHeader:
	moveq	#24,d0
	rts

BadHeader:
	moveq	#27,d0
	rts

BadData:
	moveq	#25,d0
	rts

*----------------------------------------------------------------------------
* Decode the sectors while they arrive.  a4 points to INTREQR, or to a dummy for
* the second part, so that "DMA finished" is only seen when it is relevant.
*----------------------------------------------------------------------------
DecodeSectors:
	move.l	dl_mfm(a6),a5
	lea	$400(a5),a5
	move.w	dl_index(a6),d0
	mulu.w	#$440,d0
	add.l	d0,a5
	move.l	#6000,d0
	bsr.w	StartTimer			; timeout
.arrive
	btst.b	#1,1(a4)			; disk DMA finished?
	bne.w	.finished
	bsr.w	Timeout
	beq.w	.timeout			; timeout
	tst.l	MFMSIZE(a5)			; the start of the next sector is
	beq.s	.arrive				; there: this one is complete
	bsr.w	CheckHeader
	bne.s	NoHeader
	bsr.w	GetHeader
	bne.s	BadHeader
	cmp.w	dl_track(a6),d1			; checks the track number
	bne.s	BadHeader
	move.w	d2,d3				; d3 = sector number
	lea	mfm_head(a5),a0
	bsr.w	GetMFM
	move.b	#11,d0
	sub.b	dl_index+1(a6),d0
	lea	mfm_head(a5),a0
	bsr.w	PutMFM				; new distance to the gap
	bsr.w	HeaderSum
	lea	mfm_hsum(a5),a0
	bsr.w	PutMFM
	cmp.w	dl_first(a6),d3
	blt.w	.skip				; before the first one we want
	move.w	dl_todo(a6),d0
	add.w	dl_first(a6),d0
	cmp.w	d0,d3
	bge.w	.skip				; behind the last one
	btst.b	#1,1(a4)
	bne.w	.finished
	move.w	dl_done(a6),d0			; already done?
	btst.l	d3,d0
	bne.s	.skip
	tst.b	dl_mode+1(a6)			; reading or writing?
	beq.s	.read
	bsr.w	SectorOffset
; write: encode the new data into the track buffer
	move.l	dl_data(a6),a0
	add.l	d1,a0
	lea	mfm_data(a5),a1
	bsr.w	EncodeData
	btst.b	#1,1(a4)
	bne.s	.finished
	lea	mfm_data(a5),a0
	move.w	#$400,d1
	bsr.w	MFMSum
	lea	mfm_dsum(a5),a0
	bsr.w	PutMFM
	bsr.s	SectorDone
	bra.s	.skip
.read
	lea	mfm_data(a5),a0
	move.w	#$400,d1
	bsr.w	MFMSum				; compute the checksum
	move.l	d0,-(sp)
	lea	mfm_dsum(a5),a0
	bsr.w	GetMFM
	cmp.l	(sp)+,d0
	bne.w	BadData				; bad data
	btst.b	#1,1(a4)
	bne.s	.finished
	bsr.s	SectorOffset
	lea	mfm_data(a5),a0
	move.l	dl_data(a6),a1
	add.l	d1,a1
	bsr.w	DecodeData			; decode
	bsr.s	SectorDone
	move.w	dl_found(a6),d0
	cmp.w	dl_todo(a6),d0
	beq.s	.finished			; all of them?
.skip
	addq.w	#1,dl_index(a6)
	cmpi.w	#11,dl_index(a6)
	bne.w	DecodeSectors
.finished
	moveq	#0,d0
	rts
.timeout
	moveq	#-1,d0
	rts

*----------------------------------------------------------------------------
* d1 = offset of sector d3 in the data.
*----------------------------------------------------------------------------
SectorOffset:
	move.l	d3,d1
	sub.w	dl_first(a6),d1
	move.l	#$200,d0
	mulu.w	d0,d1
	rts

*----------------------------------------------------------------------------
* Mark sector d3 as transferred.
*----------------------------------------------------------------------------
SectorDone:
	move.w	dl_done(a6),d0
	bset.l	d3,d0
	move.w	d0,dl_done(a6)
	addq.w	#1,dl_found(a6)
	rts

*----------------------------------------------------------------------------
* Clear the first long word of each sector, to see when the data arrives.
*----------------------------------------------------------------------------
ClearMarks:
	move.l	a5,a0
	moveq	#10,d1
	moveq	#0,d0
.loop
	lea	$440(a0),a0
	move.l	d0,(a0)
	dbf	d1,.loop
	rts

*----------------------------------------------------------------------------
* Decode a sector header: d1 track, d2 sector, d3 sectors to the gap.
*----------------------------------------------------------------------------
GetHeader:
	lea	mfm_head(a5),a0
	bsr.s	GetMFM
	move.w	d0,d3
	andi.w	#$ff,d3
	move.w	d0,d2
	lsr.w	#8,d2
	swap	d0
	move.w	d0,d1
	andi.w	#$ff,d1
	lsr.w	#8,d0
	cmp.b	#$ff,d0				; the format byte must be $ff
	rts

*----------------------------------------------------------------------------
* Decode a long word at (a0)+.
*----------------------------------------------------------------------------
GetMFM:
	move.l	(a0)+,d0
	move.l	(a0)+,d1
	andi.l	#$55555555,d0
	andi.l	#$55555555,d1
	add.l	d0,d0
	or.l	d1,d0
	rts

*----------------------------------------------------------------------------
* Compare the checksum of the header.
*----------------------------------------------------------------------------
CheckHeader:
	bsr.s	HeaderSum
	move.l	d0,-(sp)
	lea	mfm_hsum(a5),a0
	bsr.s	GetMFM
	cmp.l	(sp)+,d0
	rts

HeaderSum:
	lea	8(a5),a0
	moveq	#40,d1

*----------------------------------------------------------------------------
* Checksum of d1 bytes at a0, in d0.
*----------------------------------------------------------------------------
MFMSum:
	move.l	d2,-(sp)
	lsr.w	#2,d1
	subq.w	#1,d1
	moveq	#0,d0
.loop
	move.l	(a0)+,d2
	eor.l	d2,d0
	dbf	d1,.loop
	move.l	(sp)+,d2
	andi.l	#$55555555,d0
	rts

*----------------------------------------------------------------------------
* Fill the gap with $aa.
*----------------------------------------------------------------------------
MakeGap:
	move.l	dl_mfm(a6),a0
	move.l	#$aaaaaaaa,d0
	move.l	d0,d1
	move.l	d0,d2
	move.l	d0,d3
	move.l	d0,d4
	move.l	d0,d5
	move.l	d0,d6
	move.l	d0,d7
	lea	$400(a0),a1
	cmpi.b	#1,dl_mode+1(a6)
	beq.s	.fill
	lea	$32c0(a0),a1			; format: the whole track
.fill
	movem.l	d0-d7,-(a1)
	cmp.l	a1,a0
	bne.s	.fill
	rts

*----------------------------------------------------------------------------
* Decode 512 bytes from a0 to a1.
*----------------------------------------------------------------------------
DecodeData:
	movem.l	d0-d3/a0-a2,-(sp)
	moveq	#127,d0
	lea	$200(a0),a2
	move.l	#$55555555,d3
.loop
	move.l	(a0)+,d1
	move.l	(a2)+,d2
	and.l	d3,d1
	and.l	d3,d2
	add.l	d1,d1
	or.l	d2,d1
	move.l	d1,(a1)+
	dbf	d0,.loop
	movem.l	(sp)+,d0-d3/a0-a2
	rts

*----------------------------------------------------------------------------
* Encode d0 bytes from a0 to a1 (the registers are swapped).
*----------------------------------------------------------------------------
EncodeData:
	movem.l	d0-d5/a0-a1,-(sp)
	exg	a1,a0
	move.l	d0,d3
	lsr.l	#2,d3
	subq.l	#1,d3
	move.l	d0,d5
.loop
	move.l	(a1),d0				; odd bits
	lsr.l	#1,d0
	bsr.s	EncodeBits
	move.l	(a1)+,d0
	lea	-4(a0,d5.l),a0			; even bits
	bsr.s	EncodeBits
	sub.l	d5,a0
	dbf	d3,.loop
	bsr.s	FixClock			; repair the clock bits at the seams
	add.l	d5,a0
	bsr.s	FixClock
	movem.l	(sp)+,d0-d5/a0-a1
	rts

*----------------------------------------------------------------------------
* Encode the long word d0 at a0.
*----------------------------------------------------------------------------
PutMFM:
	move.l	d0,-(sp)
	lsr.l	#1,d0
	bsr.s	EncodeBits
	move.l	(sp)+,d0
	bsr.s	EncodeBits

*----------------------------------------------------------------------------
* Correct the clock bit of the first bit at a0.
*----------------------------------------------------------------------------
FixClock:
	move.b	(a0),d0
	btst.b	#0,-1(a0)
	bne.s	.clear
	btst.l	#6,d0
	bne.s	.ok
	bset.l	#7,d0
	bra.s	.store
.clear
	bclr.l	#7,d0
.store
	move.b	d0,(a0)
.ok
	rts

*----------------------------------------------------------------------------
* Encode the even bits of d0: a clock bit is set between two zeros.
*----------------------------------------------------------------------------
EncodeBits:
	andi.l	#$55555555,d0
	move.l	d0,d2
	eori.l	#$55555555,d2
	move.l	d2,d1
	add.l	d2,d2
	lsr.l	#1,d1
	bset.l	#31,d1
	and.l	d2,d1
	or.l	d1,d0
	btst.b	#0,-1(a0)
	beq.s	.store
	bclr.l	#31,d0
.store
	move.l	d0,(a0)+
	rts

*----------------------------------------------------------------------------
* Start to read d0 bytes at a0, synchronised on $4489.
*----------------------------------------------------------------------------
StartRead:
	lea	CUSTOM,a1
	move.w	#$4000,DSKLEN(a1)
	move.w	#$8010,DMACON(a1)
	move.w	#$6600,ADKCON(a1)
	move.w	#$9500,ADKCON(a1)
	move.w	#$4489,DSKSYNC(a1)		; the usual sync word
	move.l	a0,DSKPT(a1)
	move.w	#2,INTREQ(a1)
	lsr.w	#1,d0
	ori.w	#$8000,d0
	move.w	d0,DSKLEN(a1)
	move.w	d0,DSKLEN(a1)			; written twice: DMA starts
	rts

*----------------------------------------------------------------------------
* Wait for the end of the disk DMA, with a timeout.
*----------------------------------------------------------------------------
WaitDisk:
	lea	CUSTOM,a1
	move.l	#2500,d0
	bsr.w	StartTimer
.wait
	btst.b	#1,INTREQR+1(a1)
	bne.s	.done
	bsr.w	Timeout
	bne.s	.wait
	moveq	#-1,d0
	bra.s	StopDisk
.done
	moveq	#0,d0

StopDisk:
	move.w	#2,CUSTOM+INTREQ		; clear requests DSKBLK
	move.w	#$4000,CUSTOM+DSKLEN		; DMA off
	tst.l	d0
	rts

*----------------------------------------------------------------------------
* Motor off.
*----------------------------------------------------------------------------
MotorOff:
	move.w	#$400,CUSTOM+ADKCON
	tst.w	dl_mode(a6)
	bpl.s	NoMotorOff			; keep it running
	moveq	#-1,d1

SelectDrive:
	move.b	d1,CIABPRB			; deselect, with the new motor bit
	move.w	dl_drive(a6),d0
	addq.l	#3,d0
	bclr.l	d0,d1
	move.b	d1,CIABPRB			; select: the drive latches it
	bset.l	d0,d1
	move.b	d1,CIABPRB

NoMotorOff:
	rts

*----------------------------------------------------------------------------
* Motor on, then give it 200 ms.
*----------------------------------------------------------------------------
MotorOn:
	moveq	#-1,d1
	move.b	d1,CIABPRB
	bclr.l	#7,d1
	bsr.s	SelectDrive
	move.l	#200,d0
	bra.w	Delay

*----------------------------------------------------------------------------
* Move the head to track d2 (side in bit 0).
*----------------------------------------------------------------------------
Seek:
	movem.l	d2-d3,-(sp)
	move.l	d2,d3
	bsr.w	SelectSide
	move.w	dl_drive(a6),d0
	add.w	d0,d0
	lea	DriveTrack(pc),a0
	move.w	0(a0,d0.w),d0			; current track of that drive
	bpl.s	.known				; not known yet: look for track 0
	bsr.s	FindTrack0
	bne.s	.exit
.known
	lsr.w	#1,d0
	lsr.w	#1,d2
	moveq	#1,d1				; d1 = direction
	sub.w	d0,d2
	beq.s	.side				; already there
	bpl.s	.step
	moveq	#-1,d1
	neg.w	d2
.step
	moveq	#3,d0
	bsr.s	StepHead
	subq.w	#1,d2
	bne.s	.step
.side
	move.w	dl_drive(a6),d0
	add.w	d0,d0
	lea	DriveTrack(pc),a0
	move.w	d3,0(a0,d0.w)			; remember the new position
	bsr.s	SelectSide
	moveq	#0,d0
.exit
	movem.l	(sp)+,d2-d3
	rts

*----------------------------------------------------------------------------
* Step outwards until the drive signals track 0.
*----------------------------------------------------------------------------
FindTrack0:
	movem.l	d2,-(sp)
	moveq	#85,d2
.loop
	btst.b	#4,CIAAPRA
	beq.s	.found
	moveq	#3,d0
	moveq	#-1,d1
	bsr.s	StepHead
	dbf	d2,.loop
	moveq	#30,d0				; no drive
	bra.s	.exit
.found
	move.w	dl_drive(a6),d0
	add.w	d0,d0
	lea	DriveTrack(pc),a0
	clr.w	0(a0,d0.w)
	moveq	#0,d0
.exit
	movem.l	(sp)+,d2
	rts

*----------------------------------------------------------------------------
* One step, d1 < 0: outwards.
*----------------------------------------------------------------------------
StepHead:
	move.l	d0,-(sp)
	bsr.s	DriveBits
	tst.b	d1
	bmi.s	.dir
	bclr.l	#1,d0
.dir
	bclr.l	#0,d0
	move.b	d0,CIABPRB
	bset.l	#0,d0
	move.b	d0,CIABPRB
	move.l	(sp)+,d0
	bra.s	Delay				; 3 ms

*----------------------------------------------------------------------------
* Select the drive and the side.
*----------------------------------------------------------------------------
SelectSide:
	bsr.s	DriveBits
	move.b	d0,CIABPRB
	rts

*----------------------------------------------------------------------------
* d0 = value for CIA B port B: drive, motor, side.
*----------------------------------------------------------------------------
DriveBits:
	movem.w	d1-d2,-(sp)
	move.w	dl_drive(a6),d0
	move.b	CIABPRB,d2
	ori.b	#$7f,d2
	addq.b	#3,d0
	bclr.l	d0,d2
	subq.b	#3,d0
	add.w	d0,d0
	move.w	DriveTrack(pc,d0.w),d1
	btst.l	#0,d1				; side
	beq.s	.side0
	bclr.l	#2,d2				; the other side
.side0
	move.b	d2,d0
	movem.w	(sp)+,d1-d2
	rts

*----------------------------------------------------------------------------
* Wait d0 milliseconds, with timer A of CIA B.
*----------------------------------------------------------------------------
Delay:
	bsr.s	StartTimer
.wait
	btst.b	#0,CIABCRA
	bne.s	.wait
	subq.l	#1,d0
	bne.s	Delay
	rts

*----------------------------------------------------------------------------
* Zero flag: d0 milliseconds are over.
*----------------------------------------------------------------------------
Timeout:
	btst.b	#0,CIABCRA
	bne.s	TimerRuns
	subq.l	#1,d0
	beq.s	TimerRuns

*----------------------------------------------------------------------------
* Start a one shot timer of 1 ms (716 ticks).
*----------------------------------------------------------------------------
StartTimer:
	move.b	#8,CIABCRA			; one shot
	move.b	#$cc,CIABTALO			; $2cc = 716
	move.b	#2,CIABTAHI			; starts it

TimerRuns:
	rts
DriveTrack:					; current track of the four drives, -1: unknown
	dc.w	$ffff,$ffff,$ffff,$ffff

*----------------------------------------------------------------------------
* Wait for the top of the frame: clear the request, then poll it.
*----------------------------------------------------------------------------
WaitVBL:
	move.w	#$20,INTREQ(a6)			; clear requests VERTB
.loop
	btst.b	#5,INTREQR+1(a6)		; wait for the vertical blank
	beq.s	.loop
	rts

*----------------------------------------------------------------------------
* Copper interrupt: one per frame, from line 46.
*----------------------------------------------------------------------------
FrameInt:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	CUSTOM,a6
	addq.l	#1,FrameCount
	jsr	PlayMusic
	move.w	#$10,INTREQ(a6)			; clear requests COPER
	movem.l	(sp)+,d0-d7/a0-a6
	rte
CL_Logos:					; no bitplanes: these colours are never seen
	dc.w	DIWSTRT,$2871
	dc.w	DIWSTOP,$28d1
	dc.w	DDFSTRT,$0038
	dc.w	DDFSTOP,$00d0
	dc.w	BPL1MOD,$00a0
	dc.w	BPL2MOD,$00a0
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0024
	dc.w	COLOR00,$0000
	dc.w	SPR0PTH,NoSprite>>16,SPR0PTL,NoSprite&$ffff
	dc.w	SPR1PTH,NoSprite>>16,SPR1PTL,NoSprite&$ffff
	dc.w	SPR2PTH,NoSprite>>16,SPR2PTL,NoSprite&$ffff
	dc.w	SPR3PTH,NoSprite>>16,SPR3PTL,NoSprite&$ffff
	dc.w	SPR4PTH,NoSprite>>16,SPR4PTL,NoSprite&$ffff
	dc.w	SPR5PTH,NoSprite>>16,SPR5PTL,NoSprite&$ffff
	dc.w	SPR6PTH,NoSprite>>16,SPR6PTL,NoSprite&$ffff
	dc.w	SPR7PTH,NoSprite>>16,SPR7PTL,NoSprite&$ffff
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0ffc
	dc.w	COLOR02,$0efb
	dc.w	COLOR03,$0ef7
	dc.w	COLOR04,$0ee2
	dc.w	COLOR05,$0ed1
	dc.w	COLOR06,$0dc0
	dc.w	COLOR07,$0cb0
	dc.w	COLOR08,$0ba0
	dc.w	COLOR09,$0a90
	dc.w	COLOR10,$0980
	dc.w	COLOR11,$0780
	dc.w	COLOR12,$0670
	dc.w	COLOR13,$0560
	dc.w	COLOR14,$0360
	dc.w	COLOR15,$0150
	dc.w	COLOR16,$0040
	dc.w	COLOR17,$0030
	dc.w	COLOR18,$0eff
	dc.w	COLOR19,$0def
	dc.w	COLOR20,$0cde
	dc.w	COLOR21,$0bcd
	dc.w	COLOR22,$0abc
	dc.w	COLOR23,$09ab
	dc.w	COLOR24,$089a
	dc.w	COLOR25,$0789
	dc.w	COLOR26,$0678
	dc.w	COLOR27,$0567
	dc.w	COLOR28,$0456
	dc.w	COLOR29,$0345
	dc.w	COLOR30,$0234
	dc.w	COLOR31,$0123
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$ffff,$fffe			; end of list
CL_Black:
	dc.w	DIWSTRT,$2871
	dc.w	DIWSTOP,$28d1
	dc.w	DDFSTRT,$0038
	dc.w	DDFSTOP,$00d0
	dc.w	BPL1MOD,$0000
	dc.w	BPL2MOD,$0000
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0024
	dc.w	COLOR00,$0000
	dc.w	SPR0PTH,NoSprite>>16,SPR0PTL,NoSprite&$ffff
	dc.w	SPR1PTH,NoSprite>>16,SPR1PTL,NoSprite&$ffff
	dc.w	SPR2PTH,NoSprite>>16,SPR2PTL,NoSprite&$ffff
	dc.w	SPR3PTH,NoSprite>>16,SPR3PTL,NoSprite&$ffff
	dc.w	SPR4PTH,NoSprite>>16,SPR4PTL,NoSprite&$ffff
	dc.w	SPR5PTH,NoSprite>>16,SPR5PTL,NoSprite&$ffff
	dc.w	SPR6PTH,NoSprite>>16,SPR6PTL,NoSprite&$ffff
	dc.w	SPR7PTH,NoSprite>>16,SPR7PTL,NoSprite&$ffff
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00
BlackLine:					; $253: colour 0 at line 37, see above
	dc.w	$0000				; $253: colour 0 at line 37, see above
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list
NoSprite:
	dc.l	0
ExtMem:						; $c00000: my own machine, the loader sets it
	dc.l	$00c00000
FrameCount:
	dc.l	0
	ds.w	1536
MFMBuffer:					; track buffer, the stack is right below
	ds.w	6528

*============================================================================
* Music.  A ProTracker module squeezed by a packer (the layout is the one of the
* Pha Packer): 31 instruments of 14 bytes, the player's variables, the offsets of
* 128 patterns.  A row of a pattern is 4 bytes per channel, and a negative word
* -n behind it means "the same for the n next rows".
*
* The replay routine does not waste any time in waiting for the sound DMA: timer A
* of CIA A gives a level 2 interrupt that switches the channels on, and a second
* one that sets the loop pointers.
*============================================================================
StartMusic:
	lea	MusicData(pc),a0
	lea	CUSTOM,a6
	move.w	#$c000,INTENA(a6)		; enable INTEN
	move.w	mod_len(a0),SongLength		; the song length goes right into
	move.w	#0,mod_pos(a0)			; the replay code
	lea	mod_song(a0),a1
	move.l	(a1),d0
	lea	0(a0,d0.l),a1			; first pattern
	move.l	a1,mod_ptr(a0)
	clr.w	mod_timer(a0)
	move.l	VEC_LEVEL2.w,OldLevel2		; keep the old level 2 vector
	move.l	#MusicInt1,VEC_LEVEL2.w		; our own instead
	move.w	#8,INTENA(a6)			; all CIA A interrupts off
	move.b	#$7f,CIAAICR
	move.b	#8,CIAACRA			; timer A: one shot, stopped
	move.b	#$80,CIAATALO			; $180 = 384 ticks, 0.5 ms
	move.b	#1,CIAATAHI
.pending
	btst.b	#0,CIAAICR
	beq.s	.pending
	move.b	#$81,CIAAICR			; timer A only
	move.w	#$8008,INTENA(a6)		; enable PORTS
	bset.b	#1,CIAAPRA			; filter (and power LED) dark
	rts

*----------------------------------------------------------------------------
* Not used: the music never stops in this demo.
*----------------------------------------------------------------------------
StopMusic:
	bclr.b	#1,CIAAPRA
	move.w	#8,CUSTOM+INTENA		; interrupts PORTS
OldLevel2	equ	*+2			; the old vector is patched in here
	move.l	#0,VEC_LEVEL2.w
	move.w	#$f,CUSTOM+DMACON		; disable AUD0+AUD1+AUD2+AUD3
	rts

*----------------------------------------------------------------------------
* Called once per frame.
*----------------------------------------------------------------------------
PlayMusic:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	MusicData(pc),a0
	lea	CUSTOM,a6
	bsr.s	PlayRow
	movem.l	(sp)+,d0-d7/a0-a6
	rts

PlayRow:
	subq.b	#1,mod_tick(a0)
	bhi.w	PlayEffects			; not yet: effects only
	move.l	mod_ptr(a0),a2			; a new row
	move.w	#$8000,DmaBits			; DMA bits, with the SET bit
	lea	Channel1(pc),a1
	lea	AUD0LC(a6),a5
	bsr.w	PlayNote
	lea	Channel2(pc),a1
	lea	AUD1LC(a6),a5
	bsr.w	PlayNote
	lea	Channel3(pc),a1
	lea	AUD2LC(a6),a5
	bsr.w	PlayNote
	lea	Channel4(pc),a1
	lea	AUD3LC(a6),a5
	bsr.w	PlayNote
	move.l	a2,mod_ptr(a0)
	move.b	#$19,CIAACRA			; DMA on in 0.1 ms or so
	subq.w	#1,mod_rows(a0)			; 64 rows per pattern
	bgt.s	.samepat
	move.w	#64,mod_rows(a0)
	clr.w	Channel1+40
	clr.w	Channel2+40
	clr.w	Channel3+40
	clr.w	Channel4+40
	addq.w	#4,mod_pos(a0)
SongLength	equ	*+2			; length of the song, patched
	cmpi.w	#0,mod_pos(a0)			; end of the song?
	bcs.s	.samepos
	clr.w	mod_pos(a0)			; yes: from the beginning
.samepos
	lea	mod_song(a0),a1			; pointer to the next pattern
	add.w	mod_pos(a0),a1
	move.l	(a1),d0
	lea	0(a0,d0.l),a1
	move.l	a1,mod_ptr(a0)
.samepat
	move.b	mod_speed(a0),mod_tick(a0)
	rts

PlayEffects:
	lea	Channel1(pc),a1
	lea	AUD0LC(a6),a5
	moveq	#3,d7
.channel
	move.b	ch_fx(a1),d0			; effect number
	andi.w	#$f,d0
	add.w	d0,d0
	move.w	EffectTable(pc,d0.w),d0
	moveq	#0,d1
	move.b	ch_param(a1),d1			; parameter in d1
	jsr	EffectTable(pc,d0.w)
	add.w	#44,a1
	add.w	#16,a5
	dbf	d7,.channel
	move.b	mod_timer(a0),CIAACRA		; a note was triggered?
	clr.w	mod_timer(a0)
	rts

*----------------------------------------------------------------------------
* Offsets of the routines for the effects 0-F, between the rows.
*----------------------------------------------------------------------------
EffectTable:
	dc.w	Arpeggio-EffectTable,SlideUp-EffectTable
	dc.w	SlideDown-EffectTable,Portamento-EffectTable
	dc.w	Vibrato-EffectTable,PortaVolume-EffectTable
	dc.w	VibratoVolume-EffectTable,Tremolo-EffectTable
	dc.w	NoEffect-EffectTable,NoEffect-EffectTable
	dc.w	VolumeSlide-EffectTable,NoEffect-EffectTable
	dc.w	NoEffect-EffectTable,NoEffect-EffectTable
	dc.w	Extended-EffectTable,NoEffect-EffectTable

*----------------------------------------------------------------------------
* Level 2 interrupt, first time: sound DMA on.
*----------------------------------------------------------------------------
MusicInt1:
	tst.b	CIAAICR
	move.b	#$19,CIAACRA			; again a bit later
	addi.l	#40,VEC_LEVEL2.w		; the vector: next time MusicInt2
	move.w	DmaBits(pc),CUSTOM+DMACON	; DMA on
	move.w	#8,CUSTOM+INTREQ		; clear requests PORTS
	rte

*----------------------------------------------------------------------------
* Second time: the samples have started, now set the loops.
*----------------------------------------------------------------------------
MusicInt2:
	tst.b	CIAAICR
	subi.l	#40,VEC_LEVEL2.w		; back to MusicInt1
	move.l	Channel1+ch_loop(pc),CUSTOM+AUD0LC
	move.l	Channel2+ch_loop(pc),CUSTOM+AUD1LC
	move.l	Channel3+ch_loop(pc),CUSTOM+AUD2LC
	move.l	Channel4+ch_loop(pc),CUSTOM+AUD3LC
	move.w	Channel1+ch_looplen(pc),CUSTOM+AUD0LEN
	move.w	Channel2+ch_looplen(pc),CUSTOM+AUD1LEN
	move.w	Channel3+ch_looplen(pc),CUSTOM+AUD2LEN
	move.w	Channel4+ch_looplen(pc),CUSTOM+AUD3LEN
	move.w	#8,CUSTOM+INTREQ		; clear requests PORTS
	rte
DmaBits:
	dc.w	$0000
Channel1:
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0001
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
Channel2:
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0002
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
Channel3:
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0004
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
Channel4:
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0008
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
InstrumentTable:				; offset of the 31 headers, from 14
	dc.w	$0000,$000e,$001c,$002a,$0038,$0046,$0054,$0062
	dc.w	$0070,$007e,$008c,$009a,$00a8,$00b6,$00c4,$00d2
	dc.w	$00e0,$00ee,$00fc,$010a,$0118,$0126,$0134,$0142
	dc.w	$0150,$015e,$016c,$017a,$0188,$0196,$01a4,$01b2

*----------------------------------------------------------------------------
* One channel: a1 = its variables, a5 = its audio registers, a2 = pattern data.
*----------------------------------------------------------------------------
PlayNote:
	addq.w	#1,ch_repeat(a1)
	blt.s	.data				; same data as before?
	move.l	(a2)+,ch_note(a1)
	tst.w	(a2)				; a repeat counter?
	bge.s	.data
	move.w	(a2)+,ch_repeat(a1)
.data
	move.b	ch_note(a1),d0			; instrument
	beq.w	.noinstr
	ext.w	d0
	add.w	d0,d0
	move.w	InstrumentTable(pc,d0.w),d0
	lea	-$e(a0,d0.w),a3
	move.l	8(a3),d1			; start
	lea	0(a0,d1.l),a4
	move.l	a4,ch_start(a1)
	move.w	0(a3),ch_length(a1)		; length
	move.w	$c(a3),ch_tuning(a1)		; finetune
	move.b	3(a3),ch_volume(a1)		; volume
	move.w	4(a3),d0			; loop
	beq.s	.noloop
	add.w	d0,a4
	add.w	d0,a4
	add.w	6(a3),d0
	move.w	d0,ch_length(a1)
.noloop
	move.l	a4,ch_loop(a1)
	move.w	6(a3),ch_looplen(a1)
	move.b	ch_volume(a1),9(a5)
.noinstr
	move.b	ch_note+1(a1),d2		; note
	beq.s	.nonote
	ext.w	d2
	add.w	ch_tuning(a1),d2
	move.b	ch_fx(a1),d0			; effect
	andi.b	#$f,d0
	move.w	Periods-2(pc,d2.w),d2		; period
	subq.b	#3,d0
	beq.w	SetTarget			; 3 and 5: tone portamento, do not
	subq.b	#2,d0				; start the note
	beq.w	SetTarget
	move.w	d2,ch_period(a1)
	subq.b	#4,d0				; 9: sample offset
	bne.s	.start
	bsr.w	SampleOffset
.start
	move.w	ch_fx(a1),d0
	andi.w	#$ff0,d0
	cmpi.w	#$ed0,d0			; ED: delayed note
	beq.s	NoteDone
	move.w	ch_dma(a1),d0
	or.w	d0,DmaBits			; collect the DMA bits
	move.w	d0,DMACON(a6)			; stop the channel,
	move.l	ch_start(a1),(a5)		; set the start and the length
	move.w	ch_length(a1),4(a5)
.nonote
	move.w	ch_period(a1),6(a5)
	move.b	ch_fx(a1),d0			; effects that work on the first tick
	andi.w	#$f,d0
	add.w	d0,d0
	move.w	RowTable(pc,d0.w),d0
	moveq	#0,d1
	move.b	ch_param(a1),d1
	jmp	RowTable(pc,d0.w)

*----------------------------------------------------------------------------
* The same for the row itself.
*----------------------------------------------------------------------------
RowTable:
	dc.w	NoEffect-RowTable,NoEffect-RowTable
	dc.w	NoEffect-RowTable,Portamento-RowTable
	dc.w	NoEffect-RowTable,Portamento-RowTable
	dc.w	VibratoVolume-RowTable,NoEffect-RowTable
	dc.w	NoEffect-RowTable,NoEffect-RowTable
	dc.w	NoEffect-RowTable,PositionJump-RowTable
	dc.w	SetVolume-RowTable,PatternBreak-RowTable
	dc.w	RowExtended-RowTable,SetSpeed-RowTable

NoteDone:
	rts
Periods:					; 16 finetunes * 36 notes
	dc.w	$0358,$0328,$02fa,$02d0,$02a6,$0280,$025c,$023a,$021a,$01fc,$01e0,$01c5
	dc.w	$01ac,$0194,$017d,$0168,$0153,$0140,$012e,$011d,$010d,$00fe,$00f0,$00e2
	dc.w	$00d6,$00ca,$00be,$00b4,$00aa,$00a0,$0097,$008f,$0087,$007f,$0078,$0071
	dc.w	$0352,$0322,$02f5,$02cb,$02a2,$027d,$0259,$0237,$0217,$01f9,$01dd,$01c2
	dc.w	$01a9,$0191,$017b,$0165,$0151,$013e,$012c,$011c,$010c,$00fd,$00ef,$00e1
	dc.w	$00d5,$00c9,$00bd,$00b3,$00a9,$009f,$0096,$008e,$0086,$007e,$0077,$0071
	dc.w	$034c,$031c,$02f0,$02c5,$029e,$0278,$0255,$0233,$0214,$01f6,$01da,$01bf
	dc.w	$01a6,$018e,$0178,$0163,$014f,$013c,$012a,$011a,$010a,$00fb,$00ed,$00e0
	dc.w	$00d3,$00c7,$00bc,$00b1,$00a7,$009e,$0095,$008d,$0085,$007d,$0076,$0070
	dc.w	$0346,$0317,$02ea,$02c0,$0299,$0274,$0250,$022f,$0210,$01f2,$01d6,$01bc
	dc.w	$01a3,$018b,$0175,$0160,$014c,$013a,$0128,$0118,$0108,$00f9,$00eb,$00de
	dc.w	$00d1,$00c6,$00bb,$00b0,$00a6,$009d,$0094,$008c,$0084,$007d,$0076,$006f
	dc.w	$0340,$0311,$02e5,$02bb,$0294,$026f,$024c,$022b,$020c,$01ef,$01d3,$01b9
	dc.w	$01a0,$0188,$0172,$015e,$014a,$0138,$0126,$0116,$0106,$00f7,$00e9,$00dc
	dc.w	$00d0,$00c4,$00b9,$00af,$00a5,$009c,$0093,$008b,$0083,$007c,$0075,$006e
	dc.w	$033a,$030b,$02e0,$02b6,$028f,$026b,$0248,$0227,$0208,$01eb,$01cf,$01b5
	dc.w	$019d,$0186,$0170,$015b,$0148,$0135,$0124,$0114,$0104,$00f5,$00e8,$00db
	dc.w	$00ce,$00c3,$00b8,$00ae,$00a4,$009b,$0092,$008a,$0082,$007b,$0074,$006d
	dc.w	$0334,$0306,$02da,$02b1,$028b,$0266,$0244,$0223,$0204,$01e7,$01cc,$01b2
	dc.w	$019a,$0183,$016d,$0159,$0145,$0133,$0122,$0112,$0102,$00f4,$00e6,$00d9
	dc.w	$00cd,$00c1,$00b7,$00ac,$00a3,$009a,$0091,$0089,$0081,$007a,$0073,$006d
	dc.w	$032e,$0300,$02d5,$02ac,$0286,$0262,$023f,$021f,$0201,$01e4,$01c9,$01af
	dc.w	$0197,$0180,$016b,$0156,$0143,$0131,$0120,$0110,$0100,$00f2,$00e4,$00d8
	dc.w	$00cc,$00c0,$00b5,$00ab,$00a1,$0098,$0090,$0088,$0080,$0079,$0072,$006c
	dc.w	$038b,$0358,$0328,$02fa,$02d0,$02a6,$0280,$025c,$023a,$021a,$01fc,$01e0
	dc.w	$01c5,$01ac,$0194,$017d,$0168,$0153,$0140,$012e,$011d,$010d,$00fe,$00f0
	dc.w	$00e2,$00d6,$00ca,$00be,$00b4,$00aa,$00a0,$0097,$008f,$0087,$007f,$0078
	dc.w	$0384,$0352,$0322,$02f5,$02cb,$02a3,$027c,$0259,$0237,$0217,$01f9,$01dd
	dc.w	$01c2,$01a9,$0191,$017b,$0165,$0151,$013e,$012c,$011c,$010c,$00fd,$00ee
	dc.w	$00e1,$00d4,$00c8,$00bd,$00b3,$00a9,$009f,$0096,$008e,$0086,$007e,$0077
	dc.w	$037e,$034c,$031c,$02f0,$02c5,$029e,$0278,$0255,$0233,$0214,$01f6,$01da
	dc.w	$01bf,$01a6,$018e,$0178,$0163,$014f,$013c,$012a,$011a,$010a,$00fb,$00ed
	dc.w	$00df,$00d3,$00c7,$00bc,$00b1,$00a7,$009e,$0095,$008d,$0085,$007d,$0076
	dc.w	$0377,$0346,$0317,$02ea,$02c0,$0299,$0274,$0250,$022f,$0210,$01f2,$01d6
	dc.w	$01bc,$01a3,$018b,$0175,$0160,$014c,$013a,$0128,$0118,$0108,$00f9,$00eb
	dc.w	$00de,$00d1,$00c6,$00bb,$00b0,$00a6,$009d,$0094,$008c,$0084,$007d,$0076
	dc.w	$0371,$0340,$0311,$02e5,$02bb,$0294,$026f,$024c,$022b,$020c,$01ee,$01d3
	dc.w	$01b9,$01a0,$0188,$0172,$015e,$014a,$0138,$0126,$0116,$0106,$00f7,$00e9
	dc.w	$00dc,$00d0,$00c4,$00b9,$00af,$00a5,$009c,$0093,$008b,$0083,$007b,$0075
	dc.w	$036b,$033a,$030b,$02e0,$02b6,$028f,$026b,$0248,$0227,$0208,$01eb,$01cf
	dc.w	$01b5,$019d,$0186,$0170,$015b,$0148,$0135,$0124,$0114,$0104,$00f5,$00e8
	dc.w	$00db,$00ce,$00c3,$00b8,$00ae,$00a4,$009b,$0092,$008a,$0082,$007b,$0074
	dc.w	$0364,$0334,$0306,$02da,$02b1,$028b,$0266,$0244,$0223,$0204,$01e7,$01cc
	dc.w	$01b2,$019a,$0183,$016d,$0159,$0145,$0133,$0122,$0112,$0102,$00f4,$00e6
	dc.w	$00d9,$00cd,$00c1,$00b7,$00ac,$00a3,$009a,$0091,$0089,$0081,$007a,$0073
	dc.w	$035e,$032e,$0300,$02d5,$02ac,$0286,$0262,$023f,$021f,$0201,$01e4,$01c9
	dc.w	$01af,$0197,$0180,$016b,$0156,$0143,$0131,$0120,$0110,$0100,$00f2,$00e4
	dc.w	$00d8,$00cb,$00c0,$00b5,$00ab,$00a1,$0098,$0090,$0088,$0080,$0079,$0072

*----------------------------------------------------------------------------
* 0xy: arpeggio.
*----------------------------------------------------------------------------
Arpeggio:
	beq.w	.none
	moveq	#0,d0
	move.b	mod_speed(a0),d0
	subq.b	#1,d0
	sub.b	mod_tick(a0),d0
	divs.w	#3,d0
	swap	d0
	tst.w	d0				; which one of the 3 notes?
	beq.s	.first
	cmpi.w	#2,d0
	beq.s	.second
	moveq	#0,d0
	move.b	d1,d0
	lsr.b	#4,d0
	bra.s	.search
.second
	moveq	#0,d0
	move.b	d1,d0
	andi.b	#$f,d0
	bra.s	.search
.first
	move.w	ch_period(a1),d2
	bra.s	.set
.search
	add.w	d0,d0
	moveq	#0,d1
	move.b	ch_finetune(a1),d1
	mulu.w	#72,d1
	lea	Periods(pc),a4
	add.l	d1,a4
	moveq	#0,d1
	move.w	ch_period(a1),d1
	moveq	#35,d6
.loop
	move.w	0(a4,d0.w),d2
	cmp.w	(a4),d1
	bcc.s	.set
	addq.w	#2,a4
	dbf	d6,.loop
.none
	rts
.set
	move.w	d2,6(a5)
	rts

*----------------------------------------------------------------------------
* 1xx: slide up.
*----------------------------------------------------------------------------
SlideUp:
	sub.w	d1,ch_period(a1)
	cmpi.w	#113,ch_period(a1)
	bpl.s	.ok
	move.w	#113,ch_period(a1)
.ok
	move.w	ch_period(a1),6(a5)
	rts

*----------------------------------------------------------------------------
* 2xx: slide down.
*----------------------------------------------------------------------------
SlideDown:
	add.w	d1,ch_period(a1)
	cmpi.w	#$358,ch_period(a1)
	bmi.s	.ok
	move.w	#$358,ch_period(a1)
.ok
	move.w	ch_period(a1),6(a5)
	rts

SetTarget:
	move.w	d2,ch_target(a1)		; new note for a tone portamento
	rts

*----------------------------------------------------------------------------
* 5xy: tone portamento and volume slide.
*----------------------------------------------------------------------------
PortaVolume:
	bsr.w	VolumeSlide
	tst.b	d1

*----------------------------------------------------------------------------
* 3xx: tone portamento.
*----------------------------------------------------------------------------
Portamento:
	beq.s	.same
	move.w	d1,ch_portspeed(a1)
.same
	move.w	ch_portspeed(a1),d0
	move.w	ch_target(a1),d2
	sub.w	ch_period(a1),d2
	beq.s	.done
	bgt.s	.up
	neg.w	d2
	sub.w	d0,ch_period(a1)
	bra.s	.check
.up
	add.w	d0,ch_period(a1)
.check
	cmp.w	d0,d2
	bge.s	.set
	move.w	ch_target(a1),ch_period(a1)
.set
	move.w	ch_period(a1),6(a5)
.done
	rts

*----------------------------------------------------------------------------
* 4xy: vibrato.
*----------------------------------------------------------------------------
Vibrato:
	beq.s	VibratoOn
	move.b	d1,ch_vibrato(a1)

VibratoOn:
	move.b	ch_vibpos(a1),d0
	lsr.w	#2,d0
	andi.w	#$1f,d0
	moveq	#0,d2
	move.b	VibratoSine(pc,d0.w),d2
	move.b	ch_vibrato(a1),d3
	move.w	d3,d4
	andi.w	#$f,d3
	mulu.w	d3,d2
	lsr.w	#7,d2
	tst.b	ch_vibpos(a1)
	bpl.s	.positive
	neg.w	d2
.positive
	add.w	ch_period(a1),d2
	move.w	d2,6(a5)
	lsr.b	#2,d4
	andi.w	#$3c,d4
	add.b	d4,ch_vibpos(a1)
	rts

*----------------------------------------------------------------------------
* 7xy: tremolo.
*----------------------------------------------------------------------------
Tremolo:
	beq.s	.same
	move.b	d1,ch_tremolo(a1)
.same
	move.b	ch_trempos(a1),d0
	lsr.w	#2,d0
	andi.w	#$1f,d0
	moveq	#0,d2
	move.b	VibratoSine(pc,d0.w),d2
	move.b	ch_tremolo(a1),d3
	move.w	d3,d4
	andi.w	#$f,d3
	mulu.w	d3,d2
	lsr.w	#7,d2
	tst.b	ch_trempos(a1)
	bmi.s	.positive
	neg.w	d2
.positive
	neg.w	d2
	add.b	ch_volume(a1),d2
	bge.s	.max
	clr.w	d2
.max
	cmpi.b	#64,d2
	ble.s	.set
	moveq	#64,d2
.set
	move.w	d2,8(a5)
	lsr.b	#2,d4
	andi.w	#$3c,d4
	add.b	d4,ch_trempos(a1)
	rts
VibratoSine:					; half a period
	dc.b	$00,$18,$31,$4a,$61,$78,$8d,$a1
	dc.b	$b4,$c5,$d4,$e0,$eb,$f4,$fa,$fd
	dc.b	$ff,$fd,$fa,$f4,$eb,$e0,$d4,$c5
	dc.b	$b4,$a1,$8d,$78,$61,$4a,$31,$18

*----------------------------------------------------------------------------
* 6xy: vibrato and volume slide.
*----------------------------------------------------------------------------
VibratoVolume:
	bsr.w	VibratoOn

*----------------------------------------------------------------------------
* Axy: volume slide.
*----------------------------------------------------------------------------
VolumeSlide:
	move.b	d1,d0
	lsr.b	#4,d1
	beq.s	VolumeDown

VolumeUp:
	add.b	d1,ch_volume(a1)		; (EAx: fine slide up)
	cmpi.b	#64,ch_volume(a1)
	bmi.s	VolumeSet
	move.b	#64,ch_volume(a1)
	bra.s	VolumeSet

VolumeDown:
	andi.b	#$f,d0
	sub.b	d0,ch_volume(a1)
	bpl.s	VolumeSet
	clr.b	ch_volume(a1)

VolumeSet:
	move.b	ch_volume(a1),8(a5)
	rts

*----------------------------------------------------------------------------
* Cxx: set the volume.
*----------------------------------------------------------------------------
SetVolume:
	move.b	d1,ch_volume(a1)
	move.w	d1,8(a5)
	rts

*----------------------------------------------------------------------------
* Bxx: jump to another position.
*----------------------------------------------------------------------------
PositionJump:
	add.w	d1,d1
	add.w	d1,d1
	move.w	d1,mod_pos(a0)

*----------------------------------------------------------------------------
* Dxx: pattern break.  The parameter is ignored: always to row 0.
*----------------------------------------------------------------------------
PatternBreak:
	clr.w	mod_rows(a0)
	rts

*----------------------------------------------------------------------------
* Fxx: speed, in frames.
*----------------------------------------------------------------------------
SetSpeed:
	move.b	d1,mod_speed(a0)
	rts

*----------------------------------------------------------------------------
* 9xx: start further in the sample.
*----------------------------------------------------------------------------
SampleOffset:
	move.b	ch_param(a1),d1
	beq.w	.same
	move.b	d1,ch_offset(a1)
.same
	moveq	#0,d1
	move.b	ch_offset(a1),d1
	lsl.w	#7,d1
	sub.w	d1,ch_length(a1)
	add.w	d1,d1
	add.l	d1,ch_start(a1)
	rts

*----------------------------------------------------------------------------
* Exy: extended effects, between the rows.
*----------------------------------------------------------------------------
Extended:
	move.w	d1,d0
	lsr.w	#4,d0
	add.w	d0,d0
	move.w	ExtendedTable(pc,d0.w),d0
	andi.w	#$f,d1
	jmp	ExtendedTable(pc,d0.w)
ExtendedTable:
	dc.w	SetFilter-ExtendedTable,NoEffect-ExtendedTable
	dc.w	NoEffect-ExtendedTable,NoEffect-ExtendedTable
	dc.w	NoEffect-ExtendedTable,SetFinetune-ExtendedTable
	dc.w	NoEffect-ExtendedTable,NoEffect-ExtendedTable
	dc.w	NoEffect-ExtendedTable,Retrigger-ExtendedTable
	dc.w	NoEffect-ExtendedTable,NoEffect-ExtendedTable
	dc.w	NoteCut-ExtendedTable,NoteDelay-ExtendedTable
	dc.w	NoEffect-ExtendedTable,NoEffect-ExtendedTable

*----------------------------------------------------------------------------
* Exy on the row itself.
*----------------------------------------------------------------------------
RowExtended:
	move.w	d1,d0
	lsr.w	#4,d0
	add.w	d0,d0
	move.w	RowExtTable(pc,d0.w),d0
	andi.w	#$f,d1
	jmp	RowExtTable(pc,d0.w)
RowExtTable:
	dc.w	SetFilter-RowExtTable,SlideUp-RowExtTable
	dc.w	SlideDown-RowExtTable,NoEffect-RowExtTable
	dc.w	NoEffect-RowExtTable,SetFinetune-RowExtTable
	dc.w	NoEffect-RowExtTable,NoEffect-RowExtTable
	dc.w	NoEffect-RowExtTable,Retrigger-RowExtTable
	dc.w	VolumeUp-RowExtTable,FineVolDown-RowExtTable
	dc.w	NoteCut-RowExtTable,NoteDelay-RowExtTable
	dc.w	NoEffect-RowExtTable,NoEffect-RowExtTable

*----------------------------------------------------------------------------
* E0x: filter on or off.
*----------------------------------------------------------------------------
SetFilter:
	add.b	d1,d1
	andi.b	#$fd,CIAAPRA
	or.b	d1,CIAAPRA
	rts

*----------------------------------------------------------------------------
* E5x: finetune.
*----------------------------------------------------------------------------
SetFinetune:
	move.w	d1,d0
	lsl.w	#6,d0
	lsl.w	#3,d1
	add.w	d0,d1
	move.w	d1,ch_tuning(a1)
	rts

*----------------------------------------------------------------------------
* EBx: fine volume slide down.
*----------------------------------------------------------------------------
FineVolDown:
	move.w	d1,d0
	bra.w	VolumeDown

*----------------------------------------------------------------------------
* ECx: cut the note.
*----------------------------------------------------------------------------
NoteCut:
	move.b	mod_speed(a0),d0
	sub.b	mod_tick(a0),d0
	cmp.b	d0,d1
	bne.s	.done
	clr.b	ch_volume(a1)
	move.w	#0,8(a5)
.done
	rts

*----------------------------------------------------------------------------
* E9x: play the note again and again.
*----------------------------------------------------------------------------
Retrigger:
	beq.s	.done
	moveq	#0,d0
	move.b	mod_speed(a0),d0
	sub.b	mod_tick(a0),d0
	divu.w	d1,d0				; time for it?
	swap	d0
	tst.w	d0
	bne.s	.done
	move.w	ch_dma(a1),d1
	move.w	d1,DMACON(a6)
	or.w	d1,DmaBits
	move.l	ch_start(a1),(a5)
	move.w	ch_length(a1),4(a5)
	move.w	ch_period(a1),6(a5)
	move.b	#25,mod_timer(a0)		; the timer interrupt sets the DMA
.done
	rts

*----------------------------------------------------------------------------
* EDx: delay the note.
*----------------------------------------------------------------------------
NoteDelay:
	move.b	mod_speed(a0),d0
	sub.b	mod_tick(a0),d0
	cmp.b	d0,d1
	bne.w	.done
	move.w	ch_dma(a1),d1
	move.w	d1,DMACON(a6)
	or.w	d1,DmaBits
	move.l	ch_start(a1),(a5)
	move.w	ch_length(a1),4(a5)
	move.w	ch_period(a1),6(a5)
	move.b	#25,mod_timer(a0)
.done
	rts

NoEffect:
	rts
MusicData:					; by Nuke
	incbin	"data/music_main.bin"		; 216184 bytes
