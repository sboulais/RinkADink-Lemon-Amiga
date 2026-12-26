*----------------------------------------------------------------------------
* loader.s - Disk loader, machine checks and picture display
* The boot block reads this file to $68000 and jumps to it with the address of
* the extra memory in d0 (0: none was found).
*
* It checks the machine, shows the title picture, and loads the whole demo behind
* that picture.  A mouse button held down at boot time starts another intro...
*----------------------------------------------------------------------------

	include	"hardware.i"

MAINPROG	equ	$00800		; main program and music
SECRETPART	equ	$10000		; the hidden intro
TITLEPART	equ	$30000		; title picture part
LOGOPART	equ	$3c000		; logo part
EXTMEM_LOGOS	equ	$00000		; vector animation of the logo part
EXTMEM_PLASMA	equ	$2b000		; packed plasma part
EXTMEM_ZOOM	equ	$30000		; packed rotozoomer
EXTMEM_TEXT	equ	$3a000		; packed text part
EXTMEM_GREETS	equ	$40000		; packed greetings
EXTMEM_VECTOR	equ	$42000		; packed credits and vectors
EXTMEM_END	equ	$50000		; packed end part
EXTMEM_ANIMS	equ	$58000		; three vector animations, not packed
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

	org	$68000


*============================================================================
*============================================================================
Loader:
	move.l	d0,ExtMem			; extra memory, from the boot block
	move.w	#$2700,sr
	lea	CUSTOM,a6
	lea	BlackPalette,sp
	move.w	#$7fff,INTENA(a6)		; everything off
	move.w	#$7fff,INTREQ(a6)		; clear requests all
	move.w	#$7fff,DMACON(a6)		; disable all
	move.w	#$7fff,ADKCON(a6)
	lea	VEC_LEVEL1.w,a1
	moveq	#6,d0
	move.l	#NoInterrupt,d1
.vector
	move.l	d1,(a1)+			; level 1-7 interrupts: do nothing
	dbf	d0,.vector
	move.w	#$2000,sr
	bsr.w	SetVectors
	jmp	Start

NoInterrupt:
	rte

*----------------------------------------------------------------------------
* Precalculate a colour fade.  The three guns are treated one after the other:
* each has its own step in 8.8 fixed point, and is ORed into the table, which
* therefore must be clear when this is called.
*   a0  destination: d0 palettes of d1 colours
*   a1  first palette      a2  last palette
*   d0  number of steps    d1  number of colours
*----------------------------------------------------------------------------
MakeFade:
	movem.l	d0-d7/a0-a6,-(sp)
	move.w	d1,d7				; d7 = size of one palette
	add.w	d7,d7
	subq.w	#1,d0
	subq.w	#1,d1
.colour
	move.w	(a1),d2				; red ------------------------
	move.w	(a2),d3
	andi.w	#$f00,d2
	andi.w	#$f00,d3
	move.w	d2,d4
	sub.w	d3,d4
	ext.l	d4
	divs.w	d0,d4
	neg.w	d4
	move.l	a0,usp
	move.w	d0,d6
	subq.w	#2,d6
	or.w	d2,(a0)
	lea	0(a0,d7.w),a0
.red
	add.w	d4,d2
	move.w	d2,d5
	andi.w	#$f00,d5
	or.w	d5,(a0)
	lea	0(a0,d7.w),a0
	dbf	d6,.red
	or.w	d3,(a0)
	move.l	usp,a0				; back to the first palette
	move.w	(a1),d2
	move.w	(a2),d3
	andi.w	#$f0,d2				; green ----------------------
	andi.w	#$f0,d3
	asl.w	#4,d2
	asl.w	#4,d3
	move.w	d2,d4
	sub.w	d3,d4
	ext.l	d4
	divs.w	d0,d4
	neg.w	d4
	move.l	a0,usp
	move.w	d0,d6
	subq.w	#2,d6
	asr.w	#4,d2
	or.w	d2,(a0)
	lea	0(a0,d7.w),a0
	asl.w	#4,d2
.green
	add.w	d4,d2
	move.w	d2,d5
	andi.w	#$f00,d5
	asr.w	#4,d5
	or.w	d5,(a0)
	lea	0(a0,d7.w),a0
	dbf	d6,.green
	asr.w	#4,d3
	or.w	d3,(a0)
	move.l	usp,a0
	move.w	(a1),d2
	move.w	(a2),d3
	andi.w	#$f,d2
	andi.w	#$f,d3
	asl.w	#8,d2				; blue -----------------------
	asl.w	#8,d3
	move.w	d2,d4
	sub.w	d3,d4
	ext.l	d4
	divs.w	d0,d4
	neg.w	d4
	move.l	a0,usp
	move.w	d0,d6
	subq.w	#2,d6
	asr.w	#8,d2
	or.w	d2,(a0)
	lea	0(a0,d7.w),a0
	asl.w	#8,d2
.blue
	add.w	d4,d2
	move.w	d2,d5
	andi.w	#$f00,d5
	asr.w	#8,d5
	or.w	d5,(a0)
	lea	0(a0,d7.w),a0
	dbf	d6,.blue
	asr.w	#8,d3
	or.w	d3,(a0)
	move.l	usp,a0				; next colour
	addq.l	#2,a0
	addq.l	#2,a1
	addq.l	#2,a2
	dbf	d1,.colour
	movem.l	(sp)+,d0-d7/a0-a6
	rts

*----------------------------------------------------------------------------
* Wait for the top of the frame: clear the request, then poll it.
*----------------------------------------------------------------------------
WaitVBL:
	move.w	#$20,INTREQ(a6)			; clear requests VERTB
.loop
	btst.b	#5,INTREQR+1(a6)		; wait for the vertical blank
	beq.s	.loop
	rts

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
*   a0  data                        a1  MFM buffer (part of the loader)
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

*============================================================================
* Error screens.  Each has its own background colour: $804 unpack error,
* $084 read error, $048 exception.  A tiny pattern is shown and the machine
* hangs, with everything switched off.
*============================================================================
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
ErrorPic:					; 16 pixels wide, 2 bitplanes interleaved by longs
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
* The machine is quiet, start the show.
*============================================================================
Start:
	move.l	#CL_Black,COP1LC(a6)		; black screen
	move.w	d0,COPJMP1(a6)
	move.w	#$c000,INTENA(a6)		; enable INTEN
	move.w	#$87e0,DMACON(a6)		; enable SPRITE+BLITTER+COPPER+BITPLANE+MASTER+BLITHOG
	btst.b	#6,CIAAPRA			; any mouse button held down?
	beq.w	HiddenIntro			; yes: the hidden intro!
	btst.b	#2,CUSTOM+POTGOR		; right mouse button pressed?
	beq.w	HiddenIntro
	bsr.w	WaitVBL
	move.l	#CL_Text,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	tst.l	ExtMem				; extra memory?
	beq.w	NoExtraMem			; none: complain
	bsr.w	WaitVBL

*----------------------------------------------------------------------------
* How many lines does the beam move during 110 NOPs?  One on a plain 68000; it
* still is on the same one if the CPU is faster.
*----------------------------------------------------------------------------
.line128
	move.l	VPOSR(a6),d0
	andi.l	#$1ff00,d0
	cmpi.l	#$8000,d0
	bne.s	.line128
	rept	110
	nop
	endr
	move.l	VPOSR(a6),d0
	andi.l	#$1ff00,d0
	cmpi.l	#$8100,d0
	bcs.w	TooFast				; not even one line: accelerated
; And the lowest bits of $dff07c tell Denise and Lisa apart: the old Denise has
; no such register and gives back the noise on the data bus.  Bit 2 has to be set
; at least once in 256 reads.
	moveq	#0,d0
	move.w	#255,d1
.aga
	btst.b	#2,DENISEID+1(a6)
	bne.s	.noaga
	addq.w	#1,d0
.noaga
	dbf	d1,.aga
	cmpi.w	#$100,d0
	beq.w	TooFast				; always clear: AGA
	bsr.w	PrintLine			; blank line
; the title part: sectors 1170-1249
	moveq	#0,d0
	move.w	#$8000,d3
	move.w	#$492,d1
	move.w	#80,d2
	move.l	#TITLEPART,a0
	jsr	DiskLoad
	moveq	#0,d0
	lea	TITLEPART,a0
	lea	TITLEPART,a1
	bsr.w	Unpack
	subq.l	#1,d0
	bmi.w	UnpackError			; unpack error
	jsr	TITLEPART			; returns picture (d0), palette (d1)
	move.l	d1,a0
	lea	PicColours(pc),a1
	move.w	#31,d7
.colour
	move.w	(a0)+,(a1)			; palette into the copper list
	addq.l	#4,a1
	dbf	d7,.colour
; keep a copy of the picture in our own memory, all the rest gets loaded over
	move.w	#$31ff,d7
	move.l	d0,a0
	lea	Picture,a1
.copy
	move.l	(a0)+,(a1)+
	dbf	d7,.copy			; 5 planes of 256 lines
	move.b	#82,PicControl			; high byte of BPLCON0: 5 planes on
	bsr.w	WaitVBL
	move.l	#CL_Picture,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
; prepare the fade from the picture to black for later
	lea	PictureFade(pc),a0
	move.l	d1,a1
	lea	BlackPalette(pc),a2
	moveq	#16,d0
	moveq	#32,d1
	bsr.w	MakeFade
; animation for the logo part, sectors 52-143, unpacked straight away
	moveq	#0,d0
	move.w	#$8000,d3
	move.w	#52,d1
	move.w	#92,d2
	move.l	#EXTMEM_LOGOS,a0
	add.l	ExtMem,a0
	lea	MFMBuffer,a1
	bsr.w	DiskLoad
	tst.l	d0
	bne.w	ReadError
	moveq	#0,d0
	lea	$0,a0
	add.l	ExtMem,a0
	lea	$0,a1
	add.l	ExtMem,a1
	bsr.w	Unpack
	subq.l	#1,d0
	bmi.w	UnpackError
; logo part, sectors 144-195
	moveq	#0,d0
	move.w	#$8000,d3
	move.w	#144,d1
	move.w	#52,d2
	move.l	#LOGOPART,a0
	jsr	DiskLoad
	moveq	#0,d0
	lea	LOGOPART,a0
	lea	LOGOPART,a1
	bsr.w	Unpack
	subq.l	#1,d0
	bmi.w	UnpackError
; plasma, sectors 196-227
	moveq	#0,d0
	move.w	#$8000,d3
	move.w	#196,d1
	move.w	#32,d2
	move.l	#EXTMEM_PLASMA,a0
	add.l	ExtMem,a0
	lea	MFMBuffer,a1
	bsr.w	DiskLoad
	tst.l	d0
	bne.w	ReadError
; text part, sectors 228-237
	moveq	#0,d0
	move.w	#$8000,d3
	move.w	#228,d1
	move.w	#10,d2
	move.l	#EXTMEM_TEXT,a0
	add.l	ExtMem,a0
	lea	MFMBuffer,a1
	bsr.w	DiskLoad
	tst.l	d0
	bne.w	ReadError
; rotozoomer, sectors 238-303
	moveq	#0,d0
	move.w	#$8000,d3
	move.w	#238,d1
	move.w	#66,d2
	move.l	#EXTMEM_ZOOM,a0
	add.l	ExtMem,a0
	lea	MFMBuffer,a1
	bsr.w	DiskLoad
	tst.l	d0
	bne.w	ReadError
; greetings, sectors 304-313
	moveq	#0,d0
	move.w	#$8000,d3
	move.w	#$130,d1
	move.w	#10,d2
	move.l	#EXTMEM_GREETS,a0
	add.l	ExtMem,a0
	lea	MFMBuffer,a1
	bsr.w	DiskLoad
	tst.l	d0
	bne.w	ReadError
; credits and vectors, sectors 314-343
	moveq	#0,d0
	move.w	#$8000,d3
	move.w	#$13a,d1
	move.w	#30,d2
	move.l	#EXTMEM_VECTOR,a0
	add.l	ExtMem,a0
	lea	MFMBuffer,a1
	bsr.w	DiskLoad
	tst.l	d0
	bne.w	ReadError
; end part, sectors 656-693
	moveq	#0,d0
	move.w	#$8000,d3
	move.w	#$290,d1
	move.w	#38,d2
	move.l	#EXTMEM_END,a0
	add.l	ExtMem,a0
	lea	MFMBuffer,a1
	bsr.w	DiskLoad
	tst.l	d0
	bne.w	ReadError
; 158720 bytes of vector animations, sectors 344-655
	moveq	#0,d0
	move.w	#$8000,d3
	move.w	#$158,d1
	move.w	#$138,d2
	move.l	#EXTMEM_ANIMS,a0
	add.l	ExtMem,a0
	lea	MFMBuffer,a1
	bsr.w	DiskLoad
	tst.l	d0
	bne.w	ReadError
; main program and music, sectors 1250-1549
	moveq	#0,d0
	move.w	#$8000,d3
	move.w	#$4e2,d1
	move.w	#300,d2
	move.l	#MAINPROG,a0
	jsr	DiskLoad
	moveq	#0,d0
	lea	MAINPROG,a0
	lea	MAINPROG,a1
	bsr.w	Unpack
	subq.l	#1,d0
	bmi.w	UnpackError
; fade the picture out and start the demo
	lea	PictureFade(pc),a0
.step
	moveq	#1,d7
.wait
	bsr.w	WaitVBL				; two frames per step
	dbf	d7,.wait
	lea	PicColours(pc),a1
	move.w	#31,d7
.colour2
	move.w	(a0)+,(a1)
	addq.l	#4,a1
	dbf	d7,.colour2
	tst.w	(a0)				; end mark of the table: "ffff"
	bpl.s	.step
	move.l	ExtMem(pc),d0			; extra memory
	jmp	MAINPROG			; the demo starts here

*============================================================================
* LEMON-POINT: the hidden intro on sectors 1550-1749, for those who hold down a
* mouse button while the disk boots.
*============================================================================
HiddenIntro:
	moveq	#0,d0
	move.w	#$8000,d3
	move.w	#$60e,d1
	move.w	#200,d2
	move.l	#SECRETPART,a0
	jsr	DiskLoad
	moveq	#0,d0
	lea	SECRETPART,a0
	lea	SECRETPART,a1
	bsr.w	Unpack
	subq.l	#1,d0
	bmi.w	UnpackError
	jmp	SECRETPART

*----------------------------------------------------------------------------
* Fade the text in: the table is read backwards.
*----------------------------------------------------------------------------
FadeTextIn:
	lea	TextColoursEnd(pc),a0
.step
	bsr.w	WaitVBL
	bsr.w	WaitVBL
	move.w	-(a0),TextColour3
	move.w	-(a0),TextColour2
	move.w	-(a0),TextColour1
	tst.w	-2(a0)
	bpl.s	.step
	rts

*----------------------------------------------------------------------------
* Fade the text out: same table, forwards.  Not used: the machine hangs
* with the text on the screen anyway.
*----------------------------------------------------------------------------
FadeTextOut:
	lea	TextColours(pc),a0
.step
	bsr.w	WaitVBL
	bsr.w	WaitVBL
	move.w	(a0)+,TextColour1
	move.w	(a0)+,TextColour2
	move.w	(a0)+,TextColour3
	tst.w	(a0)
	bpl.s	.step
	rts
	dc.w	$ffff
TextColours:					; colours 1, 2, 3 of each step
	dc.w	$0eee,$0ccc,$0333
	dc.w	$0ddd,$0bbb,$0333
	dc.w	$0ccc,$0aaa,$0333
	dc.w	$0bbb,$0999,$0333
	dc.w	$0aaa,$0888,$0222
	dc.w	$0999,$0888,$0222
	dc.w	$0888,$0777,$0222
	dc.w	$0777,$0666,$0222
	dc.w	$0666,$0555,$0111
	dc.w	$0555,$0444,$0111
	dc.w	$0444,$0444,$0111
	dc.w	$0333,$0333,$0111
	dc.w	$0222,$0222,$0000
	dc.w	$0111,$0111,$0000
	dc.w	$0000,$0000,$0000
TextColoursEnd:
	dc.w	$ffff

NoExtraMem:
	move.l	#T_NoExtra,TextPtr
	bsr.w	PrintLine
	bsr.w	FadeTextIn
.hang
	bra.s	.hang

TooFast:
	move.l	#T_TooFast,TextPtr
	bsr.w	PrintLine
	bsr.w	FadeTextIn
.hang
	bra.s	.hang

*----------------------------------------------------------------------------
* Print one line of 40 characters in the 8*14 character set, on one plane.
*----------------------------------------------------------------------------
PrintLine:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	TextPtr(pc),a0
	lea	Picture(pc),a1
	lea	Font(pc),a2
	moveq	#0,d0
	move.w	#39,d7
.char
	move.b	(a0)+,d0
	lea	0(a2,d0.w),a3
	move.b	0(a3),0(a1)
	move.b	$3a(a3),$28(a1)
	move.b	$74(a3),$50(a1)
	move.b	$ae(a3),$78(a1)
	move.b	$e8(a3),$a0(a1)
	move.b	$122(a3),$c8(a1)
	move.b	$15c(a3),$f0(a1)
	move.b	$196(a3),$118(a1)
	move.b	$1d0(a3),$140(a1)
	move.b	$20a(a3),$168(a1)
	move.b	$244(a3),$190(a1)
	move.b	$27e(a3),$1b8(a1)
	move.b	$2b8(a3),$1e0(a1)
	move.b	$2f2(a3),$208(a1)
	addq.l	#1,a1
	dbf	d7,.char
	cmpi.b	#$fe,(a0)
	bne.s	.exit				; $fe: the text has an odd length,
	move.b	#68,TextScroll+1		; centre it with the scroll register
.exit
	movem.l	(sp)+,d0-d7/a0-a6
	rts
TextPtr:
	dc.l	T_Blank
CL_Black:
	dc.w	COLOR00,$0000
	dc.w	FMODE,$0000
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0000
	dc.w	BPLCON3,$0c00
	dc.w	BPLCON4,$0011
	dc.w	SPR0PTH,NoSprite>>16,SPR0PTL,NoSprite&$ffff
	dc.w	SPR1PTH,NoSprite>>16,SPR1PTL,NoSprite&$ffff
	dc.w	SPR2PTH,NoSprite>>16,SPR2PTL,NoSprite&$ffff
	dc.w	SPR3PTH,NoSprite>>16,SPR3PTL,NoSprite&$ffff
	dc.w	SPR4PTH,NoSprite>>16,SPR4PTL,NoSprite&$ffff
	dc.w	SPR5PTH,NoSprite>>16,SPR5PTL,NoSprite&$ffff
	dc.w	SPR6PTH,NoSprite>>16,SPR6PTL,NoSprite&$ffff
	dc.w	SPR7PTH,NoSprite>>16,SPR7PTL,NoSprite&$ffff
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	COLOR03,$0000
	dc.w	COLOR04,$0000
	dc.w	COLOR05,$0000
	dc.w	COLOR06,$0000
	dc.w	COLOR07,$0000
	dc.w	COLOR08,$0000
	dc.w	COLOR09,$0000
	dc.w	COLOR10,$0000
	dc.w	COLOR11,$0000
	dc.w	COLOR12,$0000
	dc.w	COLOR13,$0000
	dc.w	COLOR14,$0000
	dc.w	COLOR15,$0000
	dc.w	COLOR16,$0000
	dc.w	COLOR17,$0000
	dc.w	COLOR18,$0000
	dc.w	COLOR19,$0000
	dc.w	COLOR20,$0000
	dc.w	COLOR21,$0000
	dc.w	COLOR22,$0000
	dc.w	COLOR23,$0000
	dc.w	COLOR24,$0000
	dc.w	COLOR25,$0000
	dc.w	COLOR26,$0000
	dc.w	COLOR27,$0000
	dc.w	COLOR28,$0000
	dc.w	COLOR29,$0000
	dc.w	COLOR30,$0000
	dc.w	COLOR31,$0000
	dc.w	$ffff,$fffe			; end of list
CL_Picture:
	dc.w	DIWSTRT,$2881
	dc.w	DIWSTOP,$28c1
	dc.w	DDFSTRT,$0038
	dc.w	DDFSTOP,$00d0
	dc.w	BPL1MOD,$00a0
	dc.w	BPL2MOD,$00a0
	dc.w	BPLCON0
PicControl:
	dc.w	$0200
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0000
	dc.w	BPLCON3,$0c00
	dc.w	BPLCON4,$0011
	dc.w	FMODE,$0000
	dc.w	SPR0PTH,NoSprite>>16,SPR0PTL,NoSprite&$ffff
	dc.w	SPR1PTH,NoSprite>>16,SPR1PTL,NoSprite&$ffff
	dc.w	SPR2PTH,NoSprite>>16,SPR2PTL,NoSprite&$ffff
	dc.w	SPR3PTH,NoSprite>>16,SPR3PTL,NoSprite&$ffff
	dc.w	SPR4PTH,NoSprite>>16,SPR4PTL,NoSprite&$ffff
	dc.w	SPR5PTH,NoSprite>>16,SPR5PTL,NoSprite&$ffff
	dc.w	SPR6PTH,NoSprite>>16,SPR6PTL,NoSprite&$ffff
	dc.w	SPR7PTH,NoSprite>>16,SPR7PTL,NoSprite&$ffff
	dc.w	COLOR00
PicColours:
	dc.w	$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	COLOR03,$0000
	dc.w	COLOR04,$0000
	dc.w	COLOR05,$0000
	dc.w	COLOR06,$0000
	dc.w	COLOR07,$0000
	dc.w	COLOR08,$0000
	dc.w	COLOR09,$0000
	dc.w	COLOR10,$0000
	dc.w	COLOR11,$0000
	dc.w	COLOR12,$0000
	dc.w	COLOR13,$0000
	dc.w	COLOR14,$0000
	dc.w	COLOR15,$0000
	dc.w	COLOR16,$0000
	dc.w	COLOR17,$0000
	dc.w	COLOR18,$0000
	dc.w	COLOR19,$0000
	dc.w	COLOR20,$0000
	dc.w	COLOR21,$0000
	dc.w	COLOR22,$0000
	dc.w	COLOR23,$0000
	dc.w	COLOR24,$0000
	dc.w	COLOR25,$0000
	dc.w	COLOR26,$0000
	dc.w	COLOR27,$0000
	dc.w	COLOR28,$0000
	dc.w	COLOR29,$0000
	dc.w	COLOR30,$0000
	dc.w	COLOR31,$0000
	dc.w	BPL1PTH,Picture>>16,BPL1PTL,Picture&$ffff
	dc.w	BPL2PTH,(Picture+40)>>16,BPL2PTL,(Picture+40)&$ffff
	dc.w	BPL3PTH,(Picture+80)>>16,BPL3PTL,(Picture+80)&$ffff
	dc.w	BPL4PTH,(Picture+120)>>16,BPL4PTL,(Picture+120)&$ffff
	dc.w	BPL5PTH,(Picture+160)>>16,BPL5PTL,(Picture+160)&$ffff
	dc.w	$ffff,$fffe			; end of list
CL_Text:
	dc.w	DIWSTRT,$ff81
	dc.w	DIWSTOP,$06c1
	dc.w	DDFSTRT,$0038
	dc.w	DDFSTOP,$00d0
	dc.w	BPL1MOD,$0028
	dc.w	BPL2MOD,$0028
	dc.w	BPLCON0,$2200			; 2 bitplanes
	dc.w	BPLCON1
TextScroll:
	dc.w	$0000
	dc.w	BPLCON2,$0000
	dc.w	BPLCON3,$0c00
	dc.w	BPLCON4,$0011
	dc.w	FMODE,$0000
	dc.w	SPR0PTH,NoSprite>>16,SPR0PTL,NoSprite&$ffff
	dc.w	SPR1PTH,NoSprite>>16,SPR1PTL,NoSprite&$ffff
	dc.w	SPR2PTH,NoSprite>>16,SPR2PTL,NoSprite&$ffff
	dc.w	SPR3PTH,NoSprite>>16,SPR3PTL,NoSprite&$ffff
	dc.w	SPR4PTH,NoSprite>>16,SPR4PTL,NoSprite&$ffff
	dc.w	SPR5PTH,NoSprite>>16,SPR5PTL,NoSprite&$ffff
	dc.w	SPR6PTH,NoSprite>>16,SPR6PTL,NoSprite&$ffff
	dc.w	SPR7PTH,NoSprite>>16,SPR7PTL,NoSprite&$ffff
	dc.w	$270f,$fffe			; wait line 39
	dc.w	COLOR00,$0000
	dc.w	COLOR01
TextColour1:
	dc.w	$0000
	dc.w	COLOR02
TextColour2:
	dc.w	$0000
	dc.w	COLOR03
TextColour3:
	dc.w	$0000
	dc.w	BPL1PTH,Picture>>16,BPL1PTL,Picture&$ffff
	dc.w	BPL2PTH,(Picture+40)>>16,BPL2PTL,(Picture+40)&$ffff
	dc.w	$ffff,$fffe			; end of list
T_Blank:
	dc.b	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00	; "            "
	dc.b	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00	; "            "
	dc.b	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00	; "            "
	dc.b	$00,$00,$00,$00			; "    "
	dc.b	$fe				; end of line
T_TooFast:
	dc.b	$0e,$0f,$00,$06,$01,$13,$14,$00,$10,$12,$0f,$03	; "NO FAST PROC"
	dc.b	$05,$13,$13,$0f,$12,$13,$00,$0f,$12,$00,$01,$07	; "ESSORS OR AG"
	dc.b	$01,$00,$03,$08,$09,$10,$13,$00,$01,$0c,$0c,$0f	; "A CHIPS ALLO"
	dc.b	$17,$05,$04,$27,$00		; "WED! "
T_NoExtra:
	dc.b	$39
	dc.b	$39
	dc.b	$39
	dc.b	$00,$09,$00,$03,$01,$0e,$00,$0e,$0f,$14,$00,$06	; " I CAN NOT F"
	dc.b	$09,$0e,$04,$00,$19,$0f,$15,$12,$00,$05,$18,$14	; "IND YOUR EXT"
	dc.b	$12,$01,$00,$0d,$05,$0d,$0f,$12,$19,$00	; "RA MEMORY "
	dc.b	$39
	dc.b	$39
	dc.b	$39
	dc.b	$00				; " "
	dc.b	$ff				; end of text
ExtMem:						; address of the extra memory
	dc.l	0
NoSprite:
	dc.l	0
Font:						; 58 characters side by side, 14 lines
	incbin	"data/loader_font.bin"		; 812 bytes
MFMBuffer:					; track buffer, and the stack behind it
	ds.w	8055

*----------------------------------------------------------------------------
* What the last test run left on the stack, as I saved this file from memory after
* starting the demo: there is an exception frame with SR = $2700 and PC = $00000826,
* which is in the initialisation of the main program, and the address of my extra
* memory, $c00000 ("slow" memory).
*----------------------------------------------------------------------------
	dc.w	$00c0,$0000,$00df,$f000,$00e9,$1196,$2700,$0000
	dc.w	$0826
BlackPalette:					; also the top of the stack
	ds.w	32
PictureFade:					; 16 palettes, calculated
	ds.w	512
PictureFadeEnd:
	dc.w	$ffff
Picture:					; 5 planes of 320*256, and the text screen
	ds.w	1106
