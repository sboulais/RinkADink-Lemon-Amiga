*----------------------------------------------------------------------------
* logos.s - Logos: LEMON. presents RINK A DINK
*----------------------------------------------------------------------------

	include	"hardware.i"

SCREEN		equ	$54d2c		; free memory behind this part, used by all of the effects
BLINDLINE	equ	$5653c		; the wide line of the blinds
LOGO		equ	$60000		; LEMON. logo, 4 planes: 8 sizes of 100 lines
LOGO2		equ	$68000
LOGO3		equ	$70000
LOGO4		equ	$78000

	org	$3c000


*----------------------------------------------------------------------------
* Seven small effects in a row, one routine each.  The loader has unpacked this part
* itself, and the main program calls it as soon as the tables and the logo have been
* loaded.
*----------------------------------------------------------------------------
Logos:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	d0,ExtMem			; where to find everything
	move.l	d1,FrameRoutine
	move.l	d2,FramePtr
	move.l	d3,UnpackPtr
	move.l	d4,DiskPtr
	bsr.w	WaitVBL				; start with the empty logo screen
	move.l	#CL_Logo,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.l	FramePtr,a5
	clr.l	(a5)
; All the colour fades are calculated in advance.
	lea	FadeBlackGrey,a0		; black -> grey logo
	lea	LogoBlack,a1
	lea	LogoGrey,a2
	moveq	#16,d0
	moveq	#15,d1
	bsr.w	MakeFade
	lea	FadeBrownPurple,a0		; brown logo -> flat purple
	lea	LogoBrown0,a1
	lea	LogoPurple,a2
	moveq	#32,d0
	moveq	#16,d1
	bsr.w	MakeFade
	lea	FadeGreyBrown,a0		; grey logo -> brown logo
	lea	LogoGrey,a1
	lea	LogoBrown,a2
	moveq	#16,d0
	moveq	#15,d1
	bsr.w	MakeFade
	lea	FadeOut,a0			; RINK A DINK -> black, all of it
	lea	NameColours,a1
	lea	NamesBlack,a2
	move.w	#15,d0
	move.w	#46,d1
	bsr.w	MakeFade
	lea	FadeRink,a0			; purple -> "RINK"
	lea	NamesPurple,a1
	lea	RinkColours,a2
	move.w	#13,d0
	move.w	#15,d1
	bsr.w	MakeFade
	lea	FadeA,a0			; purple -> "A"
	lea	NamesPurple,a1
	lea	AColours,a2
	move.w	#13,d0
	move.w	#15,d1
	bsr.w	MakeFade
	lea	FadeDink,a0			; purple -> "DINK"
	lea	NamesPurple,a1
	lea	DinkColours,a2
	move.w	#13,d0
	move.w	#15,d1
	bsr.w	MakeFade
	lea	FadeUnused,a0			; (this one is never used)
	lea	UnusedColours1,a1
	lea	UnusedColours2,a2
	move.w	#16,d0
	move.w	#32,d1
	bsr.w	MakeFade
.wait25
	cmpi.l	#25,(a5)
	blt.s	.wait25
	beq.s	.intime				; exactly in time
.toolate
	clr.w	CUSTOM+COLOR00			; too slow: black flash until the
	btst.b	#6,CIAAPRA			; left button is pressed
	bne.s	.toolate
.intime
	bsr.w	ShowLogo			; the logo appears
	move.l	FramePtr,a5
	clr.l	(a5)
.wait75
	cmpi.l	#75,(a5)
	bne.s	.wait75
	bsr.w	LeaveLogo			; it turns away
	bsr.w	ShowStar			; rotating star
	bsr.w	ShowPresents			; "PRESENTS"
	bsr.w	LeaveBorders			; the green borders leave
	bsr.w	ShowBlocks			; coloured blocks
	bsr.w	CloseBlinds			; blinds
	bsr.w	ShowNames			; RINK A DINK
	movem.l	(sp)+,d0-d7/a0-a6
	rts
ExtMem:						; extra memory: animation of "PRESENTS"
	dc.l	0
FrameRoutine:
	dc.l	0
FramePtr:					; pointer to the frame counter
	dc.l	0
UnpackPtr:					; (not used here)
	dc.l	0
DiskPtr:					; (nor this one)
	dc.l	0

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
* Random numbers.  A 32-bit shift register with feedback, shifted as many times as
* the wanted number has bits.
*   d0 = maximum -> d0 = 0 to maximum
*----------------------------------------------------------------------------
Random:
	movem.l	d4-d5,-(sp)
	move.w	d0,d5
	move.w	d5,d4
	addq.w	#1,d5
	move.l	Seed(pc),d0
.shift
	add.l	d0,d0
	bhi.s	.next
	eori.l	#$1d872b41,d0			; feedback
.next
	lsr.w	#1,d4
	bne.s	.shift
	move.l	d0,Seed
	tst.w	d5
	bne.s	.scale
	swap	d0				; maximum $ffff: all the 16 bits
	bra.s	.done
.scale
	mulu.w	d5,d0				; 0 to 65535 -> 0 to maximum
.done
	swap	d0
	movem.l	(sp)+,d4-d5
	rts
Seed:
	dc.l	$b42e37ca

*----------------------------------------------------------------------------
* A line with a pattern into the mask of the LEMON. logo.  One dot per scanline, as
* the blitter fills the mask afterwards.   d0,d1 - d2,d3
*----------------------------------------------------------------------------
PatternLine:
	cmp.w	d1,d3
	bgt.s	.down
	exg	d0,d2
	exg	d1,d3
.down
	cmp.w	d0,d2
	bne.s	.notpoint
	cmp.w	d1,d3
	beq.w	.none
.notpoint
	move.w	d1,d4
	muls.w	#40,d4				; 40 bytes per line
	ext.l	d4
	move.w	d0,d5
	asr.w	#3,d5
	add.w	d5,d4
	moveq	#0,d5
	sub.w	d1,d3
	sub.w	d0,d2
	bpl.s	.right
	moveq	#1,d5
	neg.w	d2
.right
	move.w	d3,d1
	sub.w	d2,d1
	bpl.s	.flat
	exg	d2,d3
.flat
	addx.b	d5,d5
	add.w	d2,d2
	move.w	d2,d1
	sub.w	d3,d2
	addx.b	d5,d5
	andi.w	#$f,d0
	add.b	d0,d0
	addi.l	#LogoMask,d4			; screen
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	Texture(pc),BLTBDAT(a6)		; random texture for the line
	move.w	d2,BLTAPTL(a6)
	sub.w	d3,d2
	addq.w	#1,d3				; (d3 + 1) lines, two words
	lsl.w	#6,d3
	ori.b	#2,d3
	movem.w	d1-d2,BLTBMOD(a6)		; Bresham constants
	move.b	#0,BLTCON1(a6)
	move.b	MaskOctants(pc,d5.w),BLTCON1+1(a6)	; octant
	move.w	MaskShifts(pc,d0.w),BLTCON0(a6)	; shift
	move.l	d4,BLTCPT(a6)
	move.l	d4,BLTDPT(a6)
	move.w	d3,BLTSIZE(a6)			; go
.none
	rts
MaskOctants:
	dc.b	$01,$41,$11,$51,$09,$49,$15,$55
MaskShifts:
	dc.w	$0aea,$1aea,$2aea,$3aea,$4aea,$5aea,$6aea,$7aea
	dc.w	$8aea,$9aea,$aaea,$baea,$caea,$daea,$eaea,$faea

*----------------------------------------------------------------------------
* A new mask for the logo: six random lines, filled by the blitter with random texture.
* The mask is the fifth plane of the logo.  It is 32 lines high.
*----------------------------------------------------------------------------
RandomMask:
	movem.l	d0-d7/a0-a6,-(sp)
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	#0,BLTCON1(a6)
	move.w	#$28,BLTCMOD(a6)		; 40 bytes per line
	move.w	#$28,BLTDMOD(a6)
	move.l	#$ffff8000,BLTBDAT(a6)
	move.l	#$ffffffff,BLTAFWM(a6)
	moveq	#0,d1				; one line near the right edge,
	move.w	#31,d3
	move.w	#-1,d0
	bsr.w	Random
	move.w	d0,Texture
	move.w	#5,d0
	bsr.w	Random
	move.w	d0,d2
	move.w	#5,d0
	bsr.w	Random
	addi.w	#$13a,d0
	addi.w	#$13a,d2
	bsr.w	PatternLine
	moveq	#4,d7				; and five lines everywhere
.line
	moveq	#0,d1
	move.w	#31,d3
	move.w	#-1,d0
	bsr.w	Random
	move.w	d0,Texture
	move.w	#$13f,d0
	bsr.w	Random
	move.w	d0,d2
	move.w	#$13f,d0
	bsr.w	Random
	bsr.w	PatternLine
	dbf	d7,.line
.waitfill
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.waitfill
	move.l	#$9f00012,BLTCON0(a6)		; A -> D, exclusive fill, descending
	move.l	#$ffffffff,BLTAFWM(a6)
	move.l	#0,BLTAMOD(a6)
	move.l	#LogoMaskEnd,BLTAPT(a6)
	move.l	#LogoMaskEnd,BLTDPT(a6)
	move.w	#$814,BLTSIZE(a6)		; 32 lines * 40 bytes
	movem.l	(sp)+,d0-d7/a0-a6
	rts
Texture:					; line pattern
	dc.w	$3456

*----------------------------------------------------------------------------
* Make the single line of graphics for the blinds: 37 pieces of 32 pixels, and every
* one is one step further than its neighbour.
*----------------------------------------------------------------------------
MakeBlinds:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	BlindSteps(pc),a0		; step of each piece
	lea	BLINDLINE,a1
	lea	BlindGfx,a2
	move.l	#$9f00000,BLTCON0(a6)		; plain copy
	move.l	#$ffffffff,BLTAFWM(a6)
	move.l	#$90,BLTAMOD(a6)		; 5 planes, 148 bytes per line
.piece
	moveq	#0,d0
	move.w	(a0)+,d0
	muls.w	#20,d0				; 5 planes * 4 bytes
	lea	0(a2,d0.w),a3
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.l	a3,BLTAPT(a6)
	move.l	a1,BLTDPT(a6)
	move.w	#$142,BLTSIZE(a6)		; 5 lines = planes, 2 words
	addq.l	#4,a1				; next piece
	tst.w	(a0)
	bpl.s	.piece
	movem.l	(sp)+,d0-d7/a0-a6
	rts
BlindSteps:
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0001,$0002,$0003,$0004,$0005
	dc.w	$0006,$0007,$0008,$0009,$000a,$000b,$000c,$000d
	dc.w	$000e,$000f,$0010,$0010,$0010,$0010,$0010,$0010
	dc.w	$0010,$0010,$0010,$0010,$0010,$ffff

*----------------------------------------------------------------------------
* A wall of 44 * 18 blocks in 16 colours.  Nice: the random number goes straight into the
* condition codes, and every Scc instruction then makes one byte, that is a block
* of 8 pixels in one plane.
*----------------------------------------------------------------------------
RandomBlocks:
	movem.l	d0-d7/a0-a6,-(sp)
	moveq	#17,d7
	lea	SCREEN,a0
.row
	moveq	#21,d6
	move.l	a0,usp
.two
	moveq	#15,d0
	bsr.w	Random
	move.w	d0,ccr				; 4 random bits: C, V, Z and N
	scs	0(a0)				; plane 1: C
	svs	$2c(a0)				; plane 2: V
	seq	$58(a0)				; plane 3: Z
	smi	$84(a0)				; plane 4: N
	scs	1(a0)				; and again for the next byte: and again for the next block:
	svs	$2d(a0)				; the same bits, so 16 pixels wide
	seq	$59(a0)
	smi	$85(a0)
	addq.l	#2,a0
	dbf	d6,.two
	move.l	usp,a0
	lea	$b0(a0),a0			; 4 planes * 44 bytes
	dbf	d7,.row
	movem.l	(sp)+,d0-d7/a0-a6
	rts

*----------------------------------------------------------------------------
* One frame of the LEMON. logo turning away.
*
* HOW: the height is made with the bitplane pointers: every display line shows any line
* of the logo.  The width is made with BPLCON1: when the scroll value changes in the
* middle of a line, pixels are left out or doubled.  This needs a whole list of
* MOVEs for each line, and it is the same in all the lines.  The copper calls it as
* a SUBROUTINE: COP1LC is the return address, COP2LC the list for the current width,
* COPJMP2 calls it and the COPJMP1 at its end returns.  There are 64 of these
* lists, with 8 sizes of the logo drawn by hand for the big steps.
*----------------------------------------------------------------------------
TurnLogo:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	PathPtr(pc),a5			; next position
	tst.w	(a5)
	bmi.w	.end				; end of the path
	move.w	(a5)+,Width			; width
	move.w	(a5),d0				; lines to be left out at the top
	moveq	#0,d1
	moveq	#100,d2
	add.w	d0,d1
	sub.w	d0,d2				; and at the bottom
	lea	LineNumbers(pc),a0		; fill LineNumbers from there
	add.l	d1,a0
	add.l	d1,a0
	move.w	#10,d5				; step = height * 1024 / 100
	move.w	d2,d3
	sub.w	d1,d3
	ext.l	d3
	asl.l	d5,d3
	divs.w	#100,d3
	ext.l	d3
	moveq	#0,d0
	moveq	#0,d6
.scale
	move.l	d0,d4
	asr.l	d5,d4
	add.w	d4,d4
	move.w	d6,0(a0,d4.w)			; display line -> line of the logo
	add.l	d3,d0
	addq.w	#1,d6
	cmpi.w	#100,d6
	bne.s	.scale
	lea	LineNumbers(pc),a0
	lea	CL_TurnLines(pc),a1
	lea	Widths(pc),a2			; offset and list for this width
	lea	Mul40(pc),a3
	move.w	#$8000,d4
	moveq	#99,d7
	move.w	Width(pc),d0
	add.w	d0,d0				; 4 bytes each
	add.w	d0,d0
	lea	0(a2,d0.w),a2
	move.w	2(a2),d5			; low word of COP2LC
.line
	move.w	(a0)+,d1			; line of the logo
	add.w	d1,d1
	move.w	0(a3,d1.w),d1			; * 40
	add.w	0(a2),d1			; + the right size
	move.w	d1,$c(a1)			; BPL1PTL
	move.w	d1,$14(a1)			; BPL3PTL
	or.w	d4,d1				; planes 2 and 4: $8000 higher
	move.w	d1,$10(a1)
	move.w	d1,$18(a1)
	move.w	d5,$1c(a1)			; COP2LCL: the subroutine
	lea	$24(a1),a1			; 9 copper instructions per line
	dbf	d7,.line
	move.w	(a5)+,d0
	move.w	#118,d1
	move.w	#218,d2
	add.w	d0,d1				; the window gets smaller, too
	sub.w	d0,d2
	move.b	d1,CL_TurnTop
	move.b	d2,CL_TurnBottom
.end
	move.l	a5,PathPtr
	movem.l	(sp)+,d0-d7/a0-a6
	rts
	dc.l	0
PathPtr:
	dc.l	PathFast
Width:
	dc.w	0
LineNumbers:					; for every display line
	dc.w	$0000,$0001,$0002,$0003,$0004,$0005,$0006,$0007,$0008,$0009
	dc.w	$000a,$000b,$000c,$000d,$000e,$000f,$0010,$0011,$0012,$0013
	dc.w	$0014,$0015,$0016,$0017,$0018,$0019,$001a,$001b,$001c,$001d
	dc.w	$001e,$001f,$0020,$0021,$0022,$0023,$0024,$0025,$0026,$0027
	dc.w	$0028,$0029,$002a,$002b,$002c,$002d,$002e,$002f,$0030,$0031
	dc.w	$0032,$0033,$0034,$0035,$0036,$0037,$0038,$0039,$003a,$003b
	dc.w	$003c,$003d,$003e,$003f,$0040,$0041,$0042,$0043,$0044,$0045
	dc.w	$0046,$0047,$0048,$0049,$004a,$004b,$004c,$004d,$004e,$004f
	dc.w	$0050,$0051,$0052,$0053,$0054,$0055,$0056,$0057,$0058,$0059
	dc.w	$005a,$005b,$005c,$005d,$005e,$005f,$0060,$0061,$0062,$0063
Mul40:						; offset of a line, and 0 for the rest
	dc.w	$0000,$0028,$0050,$0078,$00a0,$00c8,$00f0,$0118
	dc.w	$0140,$0168,$0190,$01b8,$01e0,$0208,$0230,$0258
	dc.w	$0280,$02a8,$02d0,$02f8,$0320,$0348,$0370,$0398
	dc.w	$03c0,$03e8,$0410,$0438,$0460,$0488,$04b0,$04d8
	dc.w	$0500,$0528,$0550,$0578,$05a0,$05c8,$05f0,$0618
	dc.w	$0640,$0668,$0690,$06b8,$06e0,$0708,$0730,$0758
	dc.w	$0780,$07a8,$07d0,$07f8,$0820,$0848,$0870,$0898
	dc.w	$08c0,$08e8,$0910,$0938,$0960,$0988,$09b0,$09d8
	dc.w	$0a00,$0a28,$0a50,$0a78,$0aa0,$0ac8,$0af0,$0b18
	dc.w	$0b40,$0b68,$0b90,$0bb8,$0be0,$0c08,$0c30,$0c58
	dc.w	$0c80,$0ca8,$0cd0,$0cf8,$0d20,$0d48,$0d70,$0d98
	dc.w	$0dc0,$0de8,$0e10,$0e38,$0e60,$0e88,$0eb0,$0ed8
	dc.w	$0f00,$0f28,$0f50,$0f78,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000

*----------------------------------------------------------------------------
* Three paths for the logo: width, lines to be left out at each side.  -1 = end.  The first
* two are slower versions which were not used in the end.
*----------------------------------------------------------------------------
PathSlow:
	dc.w	$0000,$0000
	dc.w	$0002,$0001
	dc.w	$0004,$0002
	dc.w	$0005,$0002
	dc.w	$0007,$0003
	dc.w	$0008,$0003
	dc.w	$000a,$0004
	dc.w	$000b,$0004
	dc.w	$000d,$0005
	dc.w	$000e,$0005
	dc.w	$0010,$0006
	dc.w	$0011,$0006
	dc.w	$0012,$0007
	dc.w	$0014,$0007
	dc.w	$0015,$0008
	dc.w	$0016,$0008
	dc.w	$0017,$0008
	dc.w	$0018,$0009
	dc.w	$001a,$0009
	dc.w	$001b,$000a
	dc.w	$001c,$000a
	dc.w	$001d,$000a
	dc.w	$001e,$000b
	dc.w	$001f,$000b
	dc.w	$0020,$000b
	dc.w	$0021,$000c
	dc.w	$0022,$000c
	dc.w	$0023,$000d
	dc.w	$0024,$000d
	dc.w	$0025,$000d
	dc.w	$0026,$000e
	dc.w	$0027,$000e
	dc.w	$0028,$000e
	dc.w	$0029,$000e
	dc.w	$002a,$000f
	dc.w	$002a,$000f
	dc.w	$002b,$000f
	dc.w	$002c,$0010
	dc.w	$002d,$0010
	dc.w	$002e,$0010
	dc.w	$002e,$0010
	dc.w	$002f,$0011
	dc.w	$0030,$0011
	dc.w	$0031,$0011
	dc.w	$0031,$0012
	dc.w	$0032,$0012
	dc.w	$0033,$0012
	dc.w	$0034,$0012
	dc.w	$0034,$0012
	dc.w	$0035,$0013
	dc.w	$0036,$0013
	dc.w	$0036,$0013
	dc.w	$0037,$0013
	dc.w	$0038,$0014
	dc.w	$0038,$0014
	dc.w	$0039,$0014
	dc.w	$003a,$0014
	dc.w	$003a,$0015
	dc.w	$003b,$0015
	dc.w	$003b,$0015
	dc.w	$003c,$0015
	dc.w	$003d,$0015
	dc.w	$003d,$0016
	dc.w	$003e,$0016
	dc.w	$003e,$0016
	dc.w	$003f,$0016
	dc.w	$003f,$0016
	dc.w	$ffff
PathMedium:
	dc.w	$0000,$0000
	dc.w	$0004,$0002
	dc.w	$0007,$0003
	dc.w	$000a,$0004
	dc.w	$000d,$0005
	dc.w	$0010,$0006
	dc.w	$0012,$0007
	dc.w	$0015,$0008
	dc.w	$0017,$0008
	dc.w	$001a,$0009
	dc.w	$001c,$000a
	dc.w	$001e,$000b
	dc.w	$0020,$000b
	dc.w	$0022,$000c
	dc.w	$0024,$000d
	dc.w	$0026,$000e
	dc.w	$0028,$000e
	dc.w	$002a,$000f
	dc.w	$002b,$000f
	dc.w	$002d,$0010
	dc.w	$002e,$0010
	dc.w	$0030,$0011
	dc.w	$0031,$0012
	dc.w	$0033,$0012
	dc.w	$0034,$0012
	dc.w	$0036,$0013
	dc.w	$0037,$0013
	dc.w	$0038,$0014
	dc.w	$003a,$0014
	dc.w	$003b,$0015
	dc.w	$003c,$0015
	dc.w	$003d,$0016
	dc.w	$003e,$0016
	dc.w	$003f,$0016
	dc.w	$ffff
PathFast:
	dc.w	$0002,$0001
	dc.w	$0005,$0002
	dc.w	$0008,$0003
	dc.w	$000b,$0004
	dc.w	$000e,$0005
	dc.w	$0011,$0006
	dc.w	$0014,$0007
	dc.w	$0016,$0008
	dc.w	$0018,$0009
	dc.w	$001b,$000a
	dc.w	$001d,$000a
	dc.w	$001f,$000b
	dc.w	$0021,$000c
	dc.w	$0023,$000d
	dc.w	$0025,$000d
	dc.w	$0027,$000e
	dc.w	$0029,$000e
	dc.w	$002a,$000f
	dc.w	$002c,$0010
	dc.w	$002e,$0010
	dc.w	$002f,$0011
	dc.w	$0031,$0011
	dc.w	$0032,$0012
	dc.w	$0034,$0012
	dc.w	$0035,$0013
	dc.w	$0036,$0013
	dc.w	$0038,$0014
	dc.w	$0039,$0014
	dc.w	$003a,$0015
	dc.w	$003b,$0015
	dc.w	$003d,$0015
	dc.w	$003e,$0016
	dc.w	$003f,$0016
	dc.w	$ffff

*----------------------------------------------------------------------------
* 64 widths: offset of the best size of the logo, copper list.
*----------------------------------------------------------------------------
Widths:
	dc.w	$0000,$d000
	dc.w	$0000,$d0a8
	dc.w	$0000,$d150
	dc.w	$0000,$d1f8
	dc.w	$0000,$d2a0
	dc.w	$0000,$d348
	dc.w	$0000,$d3f0
	dc.w	$0000,$d498
	dc.w	$0fa0,$d540
	dc.w	$0fa0,$d5e8
	dc.w	$0fa0,$d690
	dc.w	$0fa0,$d738
	dc.w	$0fa0,$d7e0
	dc.w	$0fa0,$d888
	dc.w	$0fa0,$d930
	dc.w	$0fa0,$d9d8
	dc.w	$1f40,$da80
	dc.w	$1f40,$db28
	dc.w	$1f40,$dbd0
	dc.w	$1f40,$dc78
	dc.w	$1f40,$dd20
	dc.w	$1f40,$ddc8
	dc.w	$1f40,$de70
	dc.w	$1f40,$df18
	dc.w	$2ee0,$dfc0
	dc.w	$2ee0,$e068
	dc.w	$2ee0,$e110
	dc.w	$2ee0,$e1b8
	dc.w	$2ee0,$e260
	dc.w	$2ee0,$e308
	dc.w	$2ee0,$e3b0
	dc.w	$2ee0,$e458
	dc.w	$3e80,$e500
	dc.w	$3e80,$e5a8
	dc.w	$3e80,$e650
	dc.w	$3e80,$e6f8
	dc.w	$3e80,$e7a0
	dc.w	$3e80,$e848
	dc.w	$3e80,$e8f0
	dc.w	$3e80,$e998
	dc.w	$4e20,$ea40
	dc.w	$4e20,$eae8
	dc.w	$4e20,$eb90
	dc.w	$4e20,$ec38
	dc.w	$4e20,$ece0
	dc.w	$4e20,$ed88
	dc.w	$4e20,$ee30
	dc.w	$4e20,$eed8
	dc.w	$5dc0,$ef80
	dc.w	$5dc0,$f028
	dc.w	$5dc0,$f0d0
	dc.w	$5dc0,$f178
	dc.w	$5dc0,$f220
	dc.w	$5dc0,$f2c8
	dc.w	$5dc0,$f370
	dc.w	$5dc0,$f418
	dc.w	$6d60,$f4c0
	dc.w	$6d60,$f568
	dc.w	$6d60,$f610
	dc.w	$6d60,$f6b8
	dc.w	$6d60,$f760
	dc.w	$6d60,$f808
	dc.w	$6d60,$f8b0
	dc.w	$6d60,$f958

*----------------------------------------------------------------------------
* One frame of the star.
*----------------------------------------------------------------------------
DrawStar:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	Screen2(pc),d0			; swap the two screens
	move.l	Screen1(pc),Screen2
	move.l	d0,Screen1
	move.w	d0,CL_StarLo			; new plane pointer
	swap	d0
	move.w	d0,CL_StarHi
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	#0,BLTDMOD(a6)
	move.l	#$1000000,BLTCON0(a6)		; clear the hidden screen
	move.l	Screen2(pc),BLTDPT(a6)
	move.w	#$4616,BLTSIZE(a6)		; 280 lines x 22 words
	bsr.w	RotatePoints			; rotate the 12 points
	bsr.w	DrawPolygon			; outline
	bsr.w	FillScreen			; fill
	movem.l	(sp)+,d0-d7/a0-a6
	rts

*----------------------------------------------------------------------------
* Rotate the points around the Z axis and project them.  In the original version
* all three angles were wanted: they are still counted and looked up, but only the
* third one is used.
*   Points: x,y,z    NumPoints    result: x,y in Points2D
*----------------------------------------------------------------------------
RotatePoints:
	lea	Cosine(pc),a0			; cosine = sine + 90 degrees
	lea	Sine(pc),a1
	lea	Points(pc),a2
	lea	Points2D(pc),a3
	move.w	NumPoints(pc),d7
	subq.w	#1,d7
	movem.w	AngleSteps(pc),d1-d3		; angles = angles + steps
	add.w	d1,AngleX
	add.w	d2,AngleY
	add.w	d3,AngleZ
	andi.b	#3,AngleX			; modulo 512 steps
	andi.b	#3,AngleY
	andi.b	#3,AngleZ
	movem.w	AngleX(pc),d0-d2		; look all of them up
	move.w	0(a0,d0.w),CosX
	move.w	0(a1,d0.w),SinX
	move.w	0(a0,d1.w),CosY
	move.w	0(a1,d1.w),SinY
	move.w	0(a0,d2.w),CosZ
	move.w	0(a1,d2.w),SinZ
.point
	movem.w	(a2)+,d0-d2
	move.w	d0,d3
	move.w	d1,d4
	movem.w	CosZ(pc),d5-d6			; the only angle that matters
	muls.w	d5,d0				; x' = x*cos - y*sin
	muls.w	d6,d4
	muls.w	d5,d1				; y' = y*cos + x*sin
	muls.w	d6,d3
	sub.l	d4,d0
	add.l	d3,d1
	add.l	d0,d0				; 2.14 -> integer
	add.l	d1,d1
	swap	d0
	swap	d1
	ext.l	d0
	ext.l	d1
	move.w	#9,d3				; perspective: *512,
	asl.l	d3,d0
	asl.l	d3,d1
	add.w	Distance(pc),d2			; / (z + distance)
	beq.s	.behind
	divs.w	d2,d0				; (never divide by zero)
	divs.w	d2,d1
.behind
	add.w	CentreX(pc),d0			; centre
	add.w	CentreY(pc),d1
	move.w	d0,(a3)+
	move.w	d1,(a3)+
	dbf	d7,.point
	rts

*----------------------------------------------------------------------------
* Lookup results of the three angles: cosine and sine.
*----------------------------------------------------------------------------
CosX:
	dc.w	0
SinX:
	dc.w	0
CosY:
	dc.w	0
SinY:
	dc.w	0
CosZ:
	dc.w	0
SinZ:
	dc.w	0

*----------------------------------------------------------------------------
* A quarter of sine, and then 512 steps of cosine: with the overlap one table does
* both.  1.15 format.
*----------------------------------------------------------------------------
Sine:
	dc.w	$0000,$0192,$0324,$04b6,$0647,$07d9,$096a,$0afb
	dc.w	$0c8b,$0e1b,$0fab,$1139,$12c7,$1455,$15e1,$176d
	dc.w	$18f8,$1a82,$1c0b,$1d93,$1f19,$209f,$2223,$23a6
	dc.w	$2527,$26a7,$2826,$29a3,$2b1e,$2c98,$2e10,$2f86
	dc.w	$30fb,$326d,$33de,$354d,$36b9,$3824,$398c,$3af2
	dc.w	$3c56,$3db7,$3f16,$4073,$41cd,$4325,$447a,$45cc
	dc.w	$471c,$4869,$49b3,$4afa,$4c3f,$4d80,$4ebf,$4ffa
	dc.w	$5133,$5268,$539a,$54c9,$55f4,$571d,$5842,$5963
	dc.w	$5a81,$5b9c,$5cb3,$5dc6,$5ed6,$5fe2,$60eb,$61f0
	dc.w	$62f1,$63ee,$64e7,$65dd,$66ce,$67bc,$68a5,$698b
	dc.w	$6a6c,$6b4a,$6c23,$6cf8,$6dc9,$6e95,$6f5e,$7022
	dc.w	$70e1,$719d,$7254,$7306,$73b5,$745e,$7503,$75a4
	dc.w	$7640,$76d8,$776b,$77f9,$7883,$7908,$7989,$7a04
	dc.w	$7a7c,$7aee,$7b5c,$7bc4,$7c29,$7c88,$7ce2,$7d38
	dc.w	$7d89,$7dd5,$7e1c,$7e5e,$7e9c,$7ed4,$7f08,$7f37
	dc.w	$7f61,$7f86,$7fa6,$7fc1,$7fd7,$7fe8,$7ff5,$7ffc
Cosine:
	dc.w	$7fff,$7ffc,$7ff5,$7fe8,$7fd7,$7fc1,$7fa6,$7f86
	dc.w	$7f61,$7f37,$7f08,$7ed4,$7e9c,$7e5e,$7e1c,$7dd5
	dc.w	$7d89,$7d38,$7ce2,$7c88,$7c29,$7bc4,$7b5c,$7aee
	dc.w	$7a7c,$7a04,$7989,$7908,$7883,$77f9,$776b,$76d8
	dc.w	$7640,$75a4,$7503,$745e,$73b5,$7306,$7254,$719d
	dc.w	$70e1,$7022,$6f5e,$6e95,$6dc9,$6cf8,$6c23,$6b4a
	dc.w	$6a6c,$698b,$68a5,$67bc,$66ce,$65dd,$64e7,$63ee
	dc.w	$62f1,$61f0,$60eb,$5fe2,$5ed6,$5dc6,$5cb3,$5b9c
	dc.w	$5a81,$5963,$5842,$571d,$55f4,$54c9,$539a,$5268
	dc.w	$5133,$4ffa,$4ebf,$4d80,$4c3f,$4afa,$49b3,$4869
	dc.w	$471c,$45cc,$447a,$4325,$41cd,$4073,$3f16,$3db7
	dc.w	$3c56,$3af2,$398c,$3824,$36b9,$354d,$33de,$326d
	dc.w	$30fb,$2f86,$2e10,$2c98,$2b1e,$29a3,$2826,$26a7
	dc.w	$2527,$23a6,$2223,$209f,$1f19,$1d93,$1c0b,$1a82
	dc.w	$18f8,$176d,$15e1,$1455,$12c7,$1139,$0fab,$0e1b
	dc.w	$0c8b,$0afb,$096a,$07d9,$0647,$04b6,$0324,$0192
	dc.w	$0000,$fe6d,$fcdb,$fb49,$f9b8,$f826,$f695,$f504
	dc.w	$f374,$f1e4,$f054,$eec6,$ed38,$ebaa,$ea1e,$e892
	dc.w	$e707,$e57d,$e3f4,$e26c,$e0e6,$df60,$dddc,$dc59
	dc.w	$dad8,$d958,$d7d9,$d65c,$d4e1,$d367,$d1ef,$d079
	dc.w	$cf04,$cd92,$cc21,$cab2,$c946,$c7db,$c673,$c50d
	dc.w	$c3a9,$c248,$c0e9,$bf8c,$be32,$bcda,$bb85,$ba33
	dc.w	$b8e3,$b796,$b64c,$b505,$b3c0,$b27f,$b140,$b005
	dc.w	$aecc,$ad97,$ac65,$ab36,$aa0b,$a8e2,$a7bd,$a69c
	dc.w	$a57e,$a463,$a34c,$a239,$a129,$a01d,$9f14,$9e0f
	dc.w	$9d0e,$9c11,$9b18,$9a22,$9931,$9843,$975a,$9674
	dc.w	$9593,$94b5,$93dc,$9307,$9236,$916a,$90a1,$8fdd
	dc.w	$8f1e,$8e62,$8dab,$8cf9,$8c4a,$8ba1,$8afc,$8a5b
	dc.w	$89bf,$8927,$8894,$8806,$877c,$86f7,$8676,$85fb
	dc.w	$8583,$8511,$84a3,$843b,$83d6,$8377,$831d,$82c7
	dc.w	$8276,$822a,$81e3,$81a1,$8163,$812b,$80f7,$80c8
	dc.w	$809e,$8079,$8059,$803e,$8028,$8017,$800a,$8003
	dc.w	$8001,$8003,$800a,$8017,$8028,$803e,$8059,$8079
	dc.w	$809e,$80c8,$80f7,$812b,$8163,$81a1,$81e3,$822a
	dc.w	$8276,$82c7,$831d,$8377,$83d6,$843b,$84a3,$8511
	dc.w	$8583,$85fb,$8676,$86f7,$877c,$8806,$8894,$8927
	dc.w	$89bf,$8a5b,$8afc,$8ba1,$8c4a,$8cf9,$8dab,$8e62
	dc.w	$8f1e,$8fdd,$90a1,$916a,$9236,$9307,$93dc,$94b5
	dc.w	$9593,$9674,$975a,$9843,$9931,$9a22,$9b18,$9c11
	dc.w	$9d0e,$9e0f,$9f14,$a01d,$a129,$a239,$a34c,$a463
	dc.w	$a57e,$a69c,$a7bd,$a8e2,$aa0b,$ab36,$ac65,$ad97
	dc.w	$aecc,$b005,$b140,$b27f,$b3c0,$b505,$b64c,$b796
	dc.w	$b8e3,$ba33,$bb85,$bcda,$be32,$bf8c,$c0e9,$c248
	dc.w	$c3a9,$c50d,$c673,$c7db,$c946,$cab2,$cc21,$cd92
	dc.w	$cf04,$d079,$d1ef,$d367,$d4e1,$d65c,$d7d9,$d958
	dc.w	$dad8,$dc59,$dddc,$df60,$e0e6,$e26c,$e3f4,$e57d
	dc.w	$e707,$e892,$ea1e,$ebaa,$ed38,$eec6,$f054,$f1e4
	dc.w	$f374,$f504,$f695,$f826,$f9b8,$fb49,$fcdb,$fe6d
	dc.w	$0000,$0192,$0324,$04b6,$0647,$07d9,$096a,$0afb
	dc.w	$0c8b,$0e1b,$0fab,$1139,$12c7,$1455,$15e1,$176d
	dc.w	$18f8,$1a82,$1c0b,$1d93,$1f19,$209f,$2223,$23a6
	dc.w	$2527,$26a7,$2826,$29a3,$2b1e,$2c98,$2e10,$2f86
	dc.w	$30fb,$326d,$33de,$354d,$36b9,$3824,$398c,$3af2
	dc.w	$3c56,$3db7,$3f16,$4073,$41cd,$4325,$447a,$45cc
	dc.w	$471c,$4869,$49b3,$4afa,$4c3f,$4d80,$4ebf,$4ffa
	dc.w	$5133,$5268,$539a,$54c9,$55f4,$571d,$5842,$5963
	dc.w	$5a81,$5b9c,$5cb3,$5dc6,$5ed6,$5fe2,$60eb,$61f0
	dc.w	$62f1,$63ee,$64e7,$65dd,$66ce,$67bc,$68a5,$698b
	dc.w	$6a6c,$6b4a,$6c23,$6cf8,$6dc9,$6e95,$6f5e,$7022
	dc.w	$70e1,$719d,$7254,$7306,$73b5,$745e,$7503,$75a4
	dc.w	$7640,$76d8,$776b,$77f9,$7883,$7908,$7989,$7a04
	dc.w	$7a7c,$7aee,$7b5c,$7bc4,$7c29,$7c88,$7ce2,$7d38
	dc.w	$7d89,$7dd5,$7e1c,$7e5e,$7e9c,$7ed4,$7f08,$7f37
	dc.w	$7f61,$7f86,$7fa6,$7fc1,$7fd7,$7fe8,$7ff5,$7ffc

*----------------------------------------------------------------------------
* Draw the outline of a polygon into the hidden screen, for the blitter to fill.
*----------------------------------------------------------------------------
DrawPolygon:
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	DrawPolygon
	move.w	#0,BLTCON1(a6)			; no fill mode
	move.w	#$2c,BLTCMOD(a6)		; 44 bytes per line
	move.w	#$2c,BLTDMOD(a6)
	move.l	#$ffff8000,BLTBDAT(a6)		; textured lines: solid
	move.l	#$ffffffff,BLTAFWM(a6)
	lea	Points2D(pc),a0
	lea	PointPairs(pc),a1		; (left over: not used)
	lea	Polygon(pc),a2
	lea	LineTable(pc),a5
	move.l	(a0)+,d0			; first point = last point: close it
	move.l	d0,(a2)+
	rept	11
	move.l	(a0)+,(a2)+
	endr
	move.l	d0,(a2)+			; the first point again
	moveq	#11,d7
	lea	Polygon(pc),a0
	bsr.w	ClipPolygon
	rts

*----------------------------------------------------------------------------
* Clip the lines of the polygon (a0 = points, d7 = lines - 1) one after the other
* and draw them.  Where a line leaves the screen on the right the fill would
* not stop: such crossings are put onto the stack, and always two of them are
* joined with a vertical line along the edge.
*----------------------------------------------------------------------------
ClipPolygon:
	movem.l	d0-d3/d5-d7/a0-a1,-(sp)
	lea	ClipFlags(pc),a1		; outcodes
	clr.w	(a1)
	move.w	#$15f,d5			; right edge
	move.w	#280,d6				; and bottom
	move.w	(a0)+,d0			; first point: outside of what?
	move.w	(a0)+,d1
	tst.w	d0
	slt	2(a1)
	cmp.w	d5,d0
	sgt	3(a1)
	tst.w	d1
	slt	4(a1)
	cmp.w	d6,d1
	sgt	5(a1)
.line
	movem.w	(a0),d2-d3			; second point
	clr.l	6(a1)
	cmp.w	d5,d2				; right: --------------------
	ble.s	.firstright
	move.b	#$ff,7(a1)
	tst.b	3(a1)
	bne.w	.skipped
	movem.w	d0-d1,-(sp)			; both points are outside: gone
	sub.w	d5,d0
	sub.w	d5,d2
	muls.w	d0,d3
	muls.w	d2,d1
	sub.l	d3,d1
	sub.l	d0,d2
	divs.w	d2,d1				; y = (x1-e)*y2 - (x2-e)*y1 / ..
	move.w	d1,d3
	move.w	d5,d2
	move.w	(sp)+,d0
	move.w	(sp)+,d1
	move.w	d3,-(sp)
	addq.w	#1,(a1)
	bra.s	.left
.firstright
	tst.b	3(a1)
	beq.s	.left				; the first point is outside
	movem.w	d2-d3,-(sp)
	sub.w	d5,d0
	sub.w	d5,d2
	muls.w	d0,d3
	muls.w	d2,d1
	sub.l	d3,d1
	sub.l	d0,d2
	divs.w	d2,d1
	move.w	d5,d0
	move.w	(sp)+,d2
	move.w	(sp)+,d3
	move.w	d1,-(sp)
	tst.w	d1				; a new y needs new outcodes
	slt	4(a1)
	cmp.w	d6,d1
	sgt	5(a1)
.left
	tst.w	d2				; left: ---------------------
	bge.s	.firstleft
	move.b	#$ff,6(a1)
	tst.b	2(a1)
	bne.w	.skipped
	movem.w	d0-d1,-(sp)
	muls.w	d0,d3
	muls.w	d2,d1
	sub.l	d3,d1
	sub.l	d0,d2
	divs.w	d2,d1
	move.w	d1,d3
	moveq	#0,d2
	move.w	(sp)+,d0
	move.w	(sp)+,d1
	bra.s	.top
.firstleft
	tst.b	2(a1)
	beq.s	.top
	movem.w	d2-d3,-(sp)
	muls.w	d0,d3
	muls.w	d2,d1
	sub.l	d3,d1
	sub.l	d0,d2
	divs.w	d2,d1
	moveq	#0,d0
	move.w	(sp)+,d2
	move.w	(sp)+,d3
	tst.w	d1
	slt	4(a1)
	cmp.w	d6,d1
	sgt	5(a1)
.top
	tst.w	d3				; top: ----------------------
	bge.s	.firsttop
	move.b	#$ff,8(a1)
	tst.b	4(a1)
	bne.w	.skipped
	movem.w	d0-d1,-(sp)
	muls.w	d3,d0
	muls.w	d1,d2
	sub.l	d2,d0
	sub.l	d1,d3
	divs.w	d3,d0
	move.w	d0,d2
	moveq	#0,d3
	move.w	(sp)+,d0
	move.w	(sp)+,d1
	bra.s	.bottom
.firsttop
	tst.b	4(a1)
	beq.s	.bottom
	movem.w	d2-d3,-(sp)
	muls.w	d3,d0
	muls.w	d1,d2
	sub.l	d2,d0
	sub.l	d1,d3
	divs.w	d3,d0
	moveq	#0,d1
	move.w	(sp)+,d2
	move.w	(sp)+,d3
.bottom
	cmp.w	d6,d3				; bottom: -------------------
	ble.s	.firstbottom
	move.b	#$ff,9(a1)
	tst.b	5(a1)
	bne.s	.skipped
	movem.w	d0-d1,-(sp)
	sub.w	d6,d1
	sub.w	d6,d3
	muls.w	d3,d0
	muls.w	d1,d2
	sub.l	d2,d0
	sub.l	d1,d3
	divs.w	d3,d0
	move.w	d0,d2
	move.w	d6,d3
	move.w	(sp)+,d0
	move.w	(sp)+,d1
	bra.s	.draw
.firstbottom
	tst.b	5(a1)
	beq.s	.draw
	movem.w	d2-d3,-(sp)
	sub.w	d6,d1
	sub.w	d6,d3
	muls.w	d3,d0
	muls.w	d1,d2
	sub.l	d2,d0
	sub.l	d1,d3
	divs.w	d3,d0
	move.w	d6,d1
	move.w	(sp)+,d2
	move.w	(sp)+,d3
.draw
	bsr.w	DrawLine
	move.w	#$15f,d5
.skipped
	move.l	6(a1),2(a1)			; second point -> first point
	move.w	(a0)+,d0
	move.w	(a0)+,d1
	dbf	d7,.line
	move.w	(a1),d7				; crossings at the right edge?
	beq.s	.noborder
	subq.w	#1,d7
.border
	move.w	(sp)+,d1			; clip them, too
	tst.w	d1
	bge.s	.ok1
	moveq	#0,d1
.ok1
	cmp.w	d6,d1
	ble.s	.ok2
	move.w	d6,d1
.ok2
	move.w	(sp)+,d3
	tst.w	d3
	bge.s	.ok3
	moveq	#0,d3
.ok3
	cmp.w	d6,d3
	ble.s	.ok4
	move.w	d6,d3
.ok4
	bsr.w	DrawBorder
	dbf	d7,.border
.noborder
	movem.l	(sp)+,d0-d3/d5-d7/a0-a1
	rts
ClipFlags:					; crossings.w, first point.4b, second point.4b
	ds.w	5

*----------------------------------------------------------------------------
* A line for the blitter fill: one dot per scanline only (SING), exclusive or.
*   d0,d1 - d2,d3    a5 = table of the line addresses
*----------------------------------------------------------------------------
DrawLine:
	movem.l	d0-d7/a0-a6,-(sp)
	cmp.w	d1,d3
	bgt.s	.down				; always from top to bottom
	exg	d0,d2
	exg	d1,d3
	beq.s	.none				; horizontal: not needed at all
.down
	move.w	d1,d4				; address = line table + x/8
	add.w	d4,d4
	move.w	0(a5,d4.w),d4
	ext.l	d4
	move.w	d0,d5
	asr.w	#3,d5
	add.w	d5,d4
	moveq	#0,d5				; now the octant
	sub.w	d1,d3
	sub.w	d0,d2
	bpl.s	.right
	moveq	#1,d5
	neg.w	d2
.right
	move.w	d3,d1
	add.w	d1,d1
	cmp.w	d2,d1				; steep enough: leave out the last
	dbhi	d3,.steep			; dot, the next line starts there
.steep
	move.w	d3,d1
	sub.w	d2,d1
	bpl.s	.flat
	exg	d2,d3
.flat
	addx.b	d5,d5
	add.w	d2,d2				; 4*dy
	move.w	d2,d1
	sub.w	d3,d2				; 4*dy - 2*dx
	addx.b	d5,d5
	andi.w	#$f,d0
	add.b	d0,d0
	add.l	Screen2(pc),d4			; + screen
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	d2,BLTAPTL(a6)			; Bresham: start value,
	sub.w	d3,d2
	lsl.w	#6,d3				; length,
	ori.b	#2,d3
	move.w	LineShifts(pc,d0.w),BLTCON0(a6)
	move.b	LineOctants(pc,d5.w),BLTCON1+1(a6)	; octant, address,
	move.l	d4,BLTCPT(a6)
	move.l	d4,BLTDPT(a6)
	movem.w	d1-d2,BLTBMOD(a6)		; and the two steps
	move.w	d3,BLTSIZE(a6)			; go
.none
	movem.l	(sp)+,d0-d7/a0-a6
	rts
LineOctants:					; BLTCON1: octant + SING + LINE
	dc.b	$03,$43,$13,$53,$0b,$4b,$17,$57
LineShifts:					; BLTCON0: x & 15, A+C+D, exclusive or
	dc.w	$0a4a,$1a4a,$2a4a,$3a4a,$4a4a,$5a4a,$6a4a,$7a4a
	dc.w	$8a4a,$9a4a,$aa4a,$ba4a,$ca4a,$da4a,$ea4a,$fa4a

*----------------------------------------------------------------------------
* A vertical line in the very last column, from d1 to d3.
*----------------------------------------------------------------------------
DrawBorder:
	cmp.w	d1,d3
	bgt.s	.down
	exg	d1,d3
	beq.s	.none
.down
	sub.w	d1,d3
	add.w	d1,d1
	move.w	0(a5,d1.w),d1
	ext.l	d1
	add.l	Screen2(pc),d1
	addi.l	#42,d1				; last word of the line
	move.w	d3,d0
	neg.w	d0				; vertical: that is simple
	lsl.w	#6,d3
	ori.b	#2,d3
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.l	#$fa4a0043,BLTCON0(a6)		; channels AC, line, XOR A>>15
	move.w	#0,BLTBMOD(a6)
	move.l	d1,BLTCPT(a6)
	move.l	d1,BLTDPT(a6)
	move.w	d0,BLTAPTL(a6)
	add.w	d0,d0
	move.w	d0,BLTAMOD(a6)
	move.w	d3,BLTSIZE(a6)
.none
	rts

*----------------------------------------------------------------------------
* Fill the hidden screen: descending, so from the last word upwards.
*----------------------------------------------------------------------------
FillScreen:
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	FillScreen
	move.l	#$9f0001a,BLTCON0(a6)		; A -> D, exclusive fill, descending
	move.l	#0,BLTAMOD(a6)
	move.l	#$ffffffff,BLTAFWM(a6)
	move.l	Screen2(pc),d0
	addi.l	#$301e,d0			; last word of the screen
	move.l	d0,BLTDPT(a6)
	move.l	d0,BLTAPT(a6)
	move.w	#$4616,BLTSIZE(a6)		; 280 lines x 22 words
	rts
NumPoints:
	dc.w	$000c
AngleSteps:					; per frame
	dc.w	$0000,$0000,$fffc
Distance:
	dc.w	$0100
CentreX:
	dc.w	$00b0
CentreY:
	dc.w	$008c
Screen1:
	dc.l	SCREEN
Screen2:
	dc.l	SCREEN+$3020
AngleX:
	dc.w	0
AngleY:
	dc.w	0
AngleZ:
	dc.w	$0060
Points2D:					; x,y of 100 points
	ds.w	200
Polygon:					; the same, closed
	ds.w	200
Points:						; x,y,z
	dc.w	$0000,$00c8,$0000
	dc.w	$003c,$0068,$0000
	dc.w	$00ad,$0064,$0000
	dc.w	$0078,$0000,$0000
	dc.w	$00ad,$ff9c,$0000
	dc.w	$003c,$ff98,$0000
	dc.w	$0000,$ff38,$0000
	dc.w	$ffc4,$ff98,$0000
	dc.w	$ff53,$ff9c,$0000
	dc.w	$ff88,$0000,$0000
	dc.w	$ff53,$0064,$0000
	dc.w	$ffc4,$0068,$0000
PointPairs:					; lines as pairs of points: not used
	dc.w	$0000,$0004
	dc.w	$0004,$0008
	dc.w	$0008,$000c
	dc.w	$000c,$0010
	dc.w	$0010,$0014
	dc.w	$0014,$0018
	dc.w	$0018,$001c
	dc.w	$001c,$0020
	dc.w	$0020,$0024
	dc.w	$0024,$0028
	dc.w	$0028,$002c
	dc.w	$002c,$0000
LineTable:					; offsets of the lines
	dc.w	$0000,$002c,$0058,$0084,$00b0,$00dc,$0108,$0134
	dc.w	$0160,$018c,$01b8,$01e4,$0210,$023c,$0268,$0294
	dc.w	$02c0,$02ec,$0318,$0344,$0370,$039c,$03c8,$03f4
	dc.w	$0420,$044c,$0478,$04a4,$04d0,$04fc,$0528,$0554
	dc.w	$0580,$05ac,$05d8,$0604,$0630,$065c,$0688,$06b4
	dc.w	$06e0,$070c,$0738,$0764,$0790,$07bc,$07e8,$0814
	dc.w	$0840,$086c,$0898,$08c4,$08f0,$091c,$0948,$0974
	dc.w	$09a0,$09cc,$09f8,$0a24,$0a50,$0a7c,$0aa8,$0ad4
	dc.w	$0b00,$0b2c,$0b58,$0b84,$0bb0,$0bdc,$0c08,$0c34
	dc.w	$0c60,$0c8c,$0cb8,$0ce4,$0d10,$0d3c,$0d68,$0d94
	dc.w	$0dc0,$0dec,$0e18,$0e44,$0e70,$0e9c,$0ec8,$0ef4
	dc.w	$0f20,$0f4c,$0f78,$0fa4,$0fd0,$0ffc,$1028,$1054
	dc.w	$1080,$10ac,$10d8,$1104,$1130,$115c,$1188,$11b4
	dc.w	$11e0,$120c,$1238,$1264,$1290,$12bc,$12e8,$1314
	dc.w	$1340,$136c,$1398,$13c4,$13f0,$141c,$1448,$1474
	dc.w	$14a0,$14cc,$14f8,$1524,$1550,$157c,$15a8,$15d4
	dc.w	$1600,$162c,$1658,$1684,$16b0,$16dc,$1708,$1734
	dc.w	$1760,$178c,$17b8,$17e4,$1810,$183c,$1868,$1894
	dc.w	$18c0,$18ec,$1918,$1944,$1970,$199c,$19c8,$19f4
	dc.w	$1a20,$1a4c,$1a78,$1aa4,$1ad0,$1afc,$1b28,$1b54
	dc.w	$1b80,$1bac,$1bd8,$1c04,$1c30,$1c5c,$1c88,$1cb4
	dc.w	$1ce0,$1d0c,$1d38,$1d64,$1d90,$1dbc,$1de8,$1e14
	dc.w	$1e40,$1e6c,$1e98,$1ec4,$1ef0,$1f1c,$1f48,$1f74
	dc.w	$1fa0,$1fcc,$1ff8,$2024,$2050,$207c,$20a8,$20d4
	dc.w	$2100,$212c,$2158,$2184,$21b0,$21dc,$2208,$2234
	dc.w	$2260,$228c,$22b8,$22e4,$2310,$233c,$2368,$2394
	dc.w	$23c0,$23ec,$2418,$2444,$2470,$249c,$24c8,$24f4
	dc.w	$2520,$254c,$2578,$25a4,$25d0,$25fc,$2628,$2654
	dc.w	$2680,$26ac,$26d8,$2704,$2730,$275c,$2788,$27b4
	dc.w	$27e0,$280c,$2838,$2864,$2890,$28bc,$28e8,$2914
	dc.w	$2940,$296c,$2998,$29c4,$29f0,$2a1c,$2a48,$2a74
	dc.w	$2aa0,$2acc,$2af8,$2b24,$2b50,$2b7c,$2ba8,$2bd4
	dc.w	$2c00,$2c2c,$2c58,$2c84,$2cb0,$2cdc,$2d08,$2d34
	dc.w	$2d60,$2d8c,$2db8,$2de4,$2e10,$2e3c,$2e68,$2e94
	dc.w	$2ec0,$2eec,$2f18,$2f44,$2f70,$2f9c,$2fc8,$2ff4

*----------------------------------------------------------------------------
* One frame of the big twisted "PRESENTS".
*
* HOW: the animation is stored as changes: for each column of the picture a counter and
* the lines at which it changes between set and clear.  The CPU only flips one dot
* for each of them, and then the blitter runs down the screen, line = line EOR
* line above, and fills the columns.
*----------------------------------------------------------------------------
DrawPresents:
	movem.l	d0-d7/a0-a6,-(sp)
	movem.l	PresentsVisible(pc),d0-d7	; rotate the buffers
	movem.l	d1-d3,PresentsVisible		; three screens
	movem.l	d5-d7,PresentsLists		; show the next list
	move.l	d0,PresentsClear		; four copper lists
	move.l	d4,PresentsShow
	move.w	d5,CL_PresentsLo
	swap	d5
	move.w	d5,CL_PresentsHi
	move.w	#$400,DMACON(a6)		; BLTPRI off: the CPU needs the bus
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	#0,BLTBMOD(a6)
	move.l	#$d3c0000,BLTCON0(a6)		; D = A eor B
	move.l	#$ffffffff,BLTAFWM(a6)
	move.l	#0,BLTAMOD(a6)
	move.l	PresentsFill(pc),d0		; the screen drawn last:
	move.l	d0,BLTBPT(a6)			; B = this screen
	move.l	d0,BLTDPT(a6)			; D = the same
	subi.l	#44,d0
	move.l	d0,BLTAPT(a6)			; A = one line above
	move.w	#$1c96,BLTSIZE(a6)		; 114 lines x 22 words
	move.l	PresentsDraw(pc),a0		; the CPU draws the next screen
	move.l	PresentsPtr(pc),a1		; animation data
	lea	Mul44(pc),a2			; lines * 44
	moveq	#0,d0
	moveq	#0,d5
	move.w	#43,d7
.byte
	moveq	#7,d6				; 44 bytes
.column
	move.b	(a1)+,d5			; dots in this column - 1
	bmi.s	.empty
.dot
	move.b	(a1)+,d0			; line
	move.w	0(a2,d0.w),d1
	bchg.b	d6,0(a0,d1.w)			; flip it
	dbf	d5,.dot
	moveq	#0,d5
.empty
	dbf	d6,.column
	addq.l	#1,a0
	dbf	d7,.byte
	move.l	a1,PresentsPtr
	move.w	#$8400,DMACON(a6)		; BLTPRI on again
.waitclear
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.waitclear
	move.l	PresentsClear(pc),BLTDPT(a6)	; and clear the one after that
	move.w	#0,BLTDMOD(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	#$1d56,BLTSIZE(a6)		; 117 lines x 22 words
	movem.l	(sp)+,d0-d7/a0-a6
	rts
PresentsPtr:					; next frame of the animation
	dc.l	0
PresentsVisible:				; four screens, rotated from frame to frame
	dc.l	SCREEN+44
PresentsFill:
	dc.l	SCREEN+44+1*118*44
PresentsDraw:
	dc.l	SCREEN+44+2*118*44
PresentsClear:
	dc.l	SCREEN+44+3*118*44
PresentsLists:
	dc.l	CL_Letters1
	dc.l	CL_Letters2
	dc.l	CL_Letters3
PresentsShow:
	dc.l	CL_Letters4
Mul44:
	dc.w	$0000,$002c,$0058,$0084,$00b0,$00dc,$0108,$0134
	dc.w	$0160,$018c,$01b8,$01e4,$0210,$023c,$0268,$0294
	dc.w	$02c0,$02ec,$0318,$0344,$0370,$039c,$03c8,$03f4
	dc.w	$0420,$044c,$0478,$04a4,$04d0,$04fc,$0528,$0554
	dc.w	$0580,$05ac,$05d8,$0604,$0630,$065c,$0688,$06b4
	dc.w	$06e0,$070c,$0738,$0764,$0790,$07bc,$07e8,$0814
	dc.w	$0840,$086c,$0898,$08c4,$08f0,$091c,$0948,$0974
	dc.w	$09a0,$09cc,$09f8,$0a24,$0a50,$0a7c,$0aa8,$0ad4
	dc.w	$0b00,$0b2c,$0b58,$0b84,$0bb0,$0bdc,$0c08,$0c34
	dc.w	$0c60,$0c8c,$0cb8,$0ce4,$0d10,$0d3c,$0d68,$0d94
	dc.w	$0dc0,$0dec,$0e18,$0e44,$0e70,$0e9c,$0ec8,$0ef4
	dc.w	$0f20,$0f4c,$0f78,$0fa4,$0fd0,$0ffc,$1028,$1054
	dc.w	$1080,$10ac,$10d8,$1104,$1130,$115c,$1188,$11b4
	dc.w	$11e0,$120c,$1238,$1264,$1290,$12bc,$12e8,$1314
	dc.w	$1340

*----------------------------------------------------------------------------
* The colours of "PRESENTS": one single line in four planes, shown again and again
* (modulo -44) behind the letters.  Two waves are added for each dot, and a jump
* table leads to the right combination of BSETs: 16 routines, no test at all.
*----------------------------------------------------------------------------
DrawColours:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	PresentsDraw(pc),a0
	lea	$136c(a0),a0			; 4 planes, below the picture
	lea	$2c(a0),a1
	lea	$2c(a1),a2
	lea	$2c(a2),a3
	movem.w	WavePos1(pc),d0-d1
	addi.w	#-24,d0				; move the two waves
	addi.w	#-16,d1
	andi.w	#$7ff,d0
	andi.w	#$7ff,d1
	movem.w	d0-d1,WavePos1
	lea	Wave(pc),a4
	lea	Wave(pc),a5
	lea	0(a4,d0.w),a4			; both read the same table
	lea	0(a5,d1.w),a5
	move.w	#43,d7				; 44 bytes

NextByte:
	moveq	#7,d6

NextDot:
	move.w	(a4)+,d0			; colour * 4
	add.w	(a5)+,d0
	move.l	ColourTable(pc,d0.w),a6		; the routine for this colour
	jmp	(a6)

DotDone:
	dbf	d6,NextDot
	addq.l	#1,a0
	addq.l	#1,a1
	addq.l	#1,a2
	addq.l	#1,a3
	dbf	d7,NextByte
	movem.l	(sp)+,d0-d7/a0-a6
	rts
	dc.l	Colour9
	dc.l	Colour9
	dc.l	Colour9
	dc.l	Colour9
	dc.l	Colour10
	dc.l	Colour10
	dc.l	Colour10
	dc.l	Colour10
	dc.l	Colour11
	dc.l	Colour11
	dc.l	Colour11
	dc.l	Colour12
	dc.l	Colour12
	dc.l	Colour13
	dc.l	Colour14
	dc.l	Colour15
ColourTable:					; -8 to 7
	dc.l	DotDone
	dc.l	Colour7
	dc.l	Colour6
	dc.l	Colour5
	dc.l	Colour4
	dc.l	Colour4
	dc.l	Colour3
	dc.l	Colour3
	dc.l	Colour3
	dc.l	Colour2
	dc.l	Colour2
	dc.l	Colour2
	dc.l	Colour2
	dc.l	Colour1
	dc.l	Colour1
	dc.l	Colour1
	dc.l	Colour1

Colour1:
	bset.b	d6,(a0)
	bra.w	DotDone

Colour2:
	bset.b	d6,(a1)
	bra.w	DotDone

Colour3:
	bset.b	d6,(a0)
	bset.b	d6,(a1)
	bra.w	DotDone

Colour4:
	bset.b	d6,(a2)
	bra.w	DotDone

Colour5:
	bset.b	d6,(a0)
	bset.b	d6,(a2)
	bra.w	DotDone

Colour6:
	bset.b	d6,(a1)
	bset.b	d6,(a2)
	bra.w	DotDone

Colour7:
	bset.b	d6,(a0)
	bset.b	d6,(a1)
	bset.b	d6,(a2)
	bra.w	DotDone
	dc.w	$0dd3,$6000,$ff2e

Colour9:
	bset.b	d6,(a0)
	bset.b	d6,(a3)
	bra.w	DotDone

Colour10:
	bset.b	d6,(a1)
	bset.b	d6,(a3)
	bra.w	DotDone

Colour11:
	bset.b	d6,(a0)
	bset.b	d6,(a1)
	bset.b	d6,(a3)
	bra.w	DotDone

Colour12:
	bset.b	d6,(a2)
	bset.b	d6,(a3)
	bra.w	DotDone

Colour13:
	bset.b	d6,(a0)
	bset.b	d6,(a2)
	bset.b	d6,(a3)
	bra.w	DotDone

Colour14:
	bset.b	d6,(a1)
	bset.b	d6,(a2)
	bset.b	d6,(a3)
	bra.w	DotDone

Colour15:
	bset.b	d6,(a0)
	bset.b	d6,(a1)
	bset.b	d6,(a2)
	bset.b	d6,(a3)
	bra.w	DotDone
WavePos1:
	dc.w	$0100
WavePos2:
	dc.w	$0500
Wave:						; 2048 steps
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0008,$0008,$0008,$0008,$0008,$0008
	dc.w	$0008,$0008,$0008,$0008,$0008,$0008,$0008,$0008
	dc.w	$0008,$0008,$0008,$0008,$0008,$0008,$0008,$0008
	dc.w	$000c,$000c,$000c,$000c,$000c,$000c,$000c,$000c
	dc.w	$000c,$000c,$000c,$000c,$000c,$000c,$000c,$000c
	dc.w	$000c,$000c,$000c,$000c,$000c,$000c,$0010,$0010
	dc.w	$0010,$0010,$0010,$0010,$0010,$0010,$0010,$0010
	dc.w	$0010,$0010,$0010,$0010,$0010,$0010,$0010,$0010
	dc.w	$0010,$0010,$0010,$0010,$0010,$0010,$0010,$0010
	dc.w	$0014,$0014,$0014,$0014,$0014,$0014,$0014,$0014
	dc.w	$0014,$0014,$0014,$0014,$0014,$0014,$0014,$0014
	dc.w	$0014,$0014,$0014,$0014,$0014,$0014,$0014,$0014
	dc.w	$0014,$0014,$0014,$0014,$0018,$0018,$0018,$0018
	dc.w	$0018,$0018,$0018,$0018,$0018,$0018,$0018,$0018
	dc.w	$0018,$0018,$0018,$0018,$0018,$0018,$0018,$0018
	dc.w	$0018,$0018,$0018,$0018,$0018,$0018,$0018,$0018
	dc.w	$0018,$0018,$0018,$0018,$0018,$0018,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$0018,$0018,$0018,$0018
	dc.w	$0018,$0018,$0018,$0018,$0018,$0018,$0018,$0018
	dc.w	$0018,$0018,$0018,$0018,$0018,$0018,$0018,$0018
	dc.w	$0018,$0018,$0018,$0018,$0018,$0018,$0018,$0018
	dc.w	$0018,$0018,$0018,$0018,$0018,$0018,$0014,$0014
	dc.w	$0014,$0014,$0014,$0014,$0014,$0014,$0014,$0014
	dc.w	$0014,$0014,$0014,$0014,$0014,$0014,$0014,$0014
	dc.w	$0014,$0014,$0014,$0014,$0014,$0014,$0014,$0014
	dc.w	$0014,$0014,$0010,$0010,$0010,$0010,$0010,$0010
	dc.w	$0010,$0010,$0010,$0010,$0010,$0010,$0010,$0010
	dc.w	$0010,$0010,$0010,$0010,$0010,$0010,$0010,$0010
	dc.w	$0010,$0010,$0010,$0010,$000c,$000c,$000c,$000c
	dc.w	$000c,$000c,$000c,$000c,$000c,$000c,$000c,$000c
	dc.w	$000c,$000c,$000c,$000c,$000c,$000c,$000c,$000c
	dc.w	$000c,$000c,$0008,$0008,$0008,$0008,$0008,$0008
	dc.w	$0008,$0008,$0008,$0008,$0008,$0008,$0008,$0008
	dc.w	$0008,$0008,$0008,$0008,$0008,$0008,$0008,$0008
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8
	dc.w	$fff8,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8
	dc.w	$fff8,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8
	dc.w	$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff4
	dc.w	$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff4
	dc.w	$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff0,$fff0
	dc.w	$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0
	dc.w	$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0
	dc.w	$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0
	dc.w	$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec
	dc.w	$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec
	dc.w	$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec
	dc.w	$ffec,$ffec,$ffec,$ffec,$ffe8,$ffe8,$ffe8,$ffe8
	dc.w	$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8
	dc.w	$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8
	dc.w	$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8
	dc.w	$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe8,$ffe8,$ffe8,$ffe8
	dc.w	$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8
	dc.w	$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8
	dc.w	$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8
	dc.w	$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffec,$ffec
	dc.w	$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec
	dc.w	$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec
	dc.w	$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec
	dc.w	$ffec,$ffec,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0
	dc.w	$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0
	dc.w	$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0
	dc.w	$fff0,$fff0,$fff0,$fff0,$fff4,$fff4,$fff4,$fff4
	dc.w	$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff4
	dc.w	$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff4
	dc.w	$fff4,$fff4,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8
	dc.w	$fff8,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8
	dc.w	$fff8,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0008,$0008,$0008,$0008,$0008,$0008
	dc.w	$0008,$0008,$0008,$0008,$0008,$0008,$0008,$0008
	dc.w	$0008,$0008,$0008,$0008,$0008,$0008,$0008,$0008
	dc.w	$000c,$000c,$000c,$000c,$000c,$000c,$000c,$000c
	dc.w	$000c,$000c,$000c,$000c,$000c,$000c,$000c,$000c
	dc.w	$000c,$000c,$000c,$000c,$000c,$000c,$0010,$0010
	dc.w	$0010,$0010,$0010,$0010,$0010,$0010,$0010,$0010
	dc.w	$0010,$0010,$0010,$0010,$0010,$0010,$0010,$0010
	dc.w	$0010,$0010,$0010,$0010,$0010,$0010,$0010,$0010
	dc.w	$0014,$0014,$0014,$0014,$0014,$0014,$0014,$0014
	dc.w	$0014,$0014,$0014,$0014,$0014,$0014,$0014,$0014
	dc.w	$0014,$0014,$0014,$0014,$0014,$0014,$0014,$0014
	dc.w	$0014,$0014,$0014,$0014,$0018,$0018,$0018,$0018
	dc.w	$0018,$0018,$0018,$0018,$0018,$0018,$0018,$0018
	dc.w	$0018,$0018,$0018,$0018,$0018,$0018,$0018,$0018
	dc.w	$0018,$0018,$0018,$0018,$0018,$0018,$0018,$0018
	dc.w	$0018,$0018,$0018,$0018,$0018,$0018,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$001c,$001c,$001c,$001c
	dc.w	$001c,$001c,$001c,$001c,$0018,$0018,$0018,$0018
	dc.w	$0018,$0018,$0018,$0018,$0018,$0018,$0018,$0018
	dc.w	$0018,$0018,$0018,$0018,$0018,$0018,$0018,$0018
	dc.w	$0018,$0018,$0018,$0018,$0018,$0018,$0018,$0018
	dc.w	$0018,$0018,$0018,$0018,$0018,$0018,$0014,$0014
	dc.w	$0014,$0014,$0014,$0014,$0014,$0014,$0014,$0014
	dc.w	$0014,$0014,$0014,$0014,$0014,$0014,$0014,$0014
	dc.w	$0014,$0014,$0014,$0014,$0014,$0014,$0014,$0014
	dc.w	$0014,$0014,$0010,$0010,$0010,$0010,$0010,$0010
	dc.w	$0010,$0010,$0010,$0010,$0010,$0010,$0010,$0010
	dc.w	$0010,$0010,$0010,$0010,$0010,$0010,$0010,$0010
	dc.w	$0010,$0010,$0010,$0010,$000c,$000c,$000c,$000c
	dc.w	$000c,$000c,$000c,$000c,$000c,$000c,$000c,$000c
	dc.w	$000c,$000c,$000c,$000c,$000c,$000c,$000c,$000c
	dc.w	$000c,$000c,$0008,$0008,$0008,$0008,$0008,$0008
	dc.w	$0008,$0008,$0008,$0008,$0008,$0008,$0008,$0008
	dc.w	$0008,$0008,$0008,$0008,$0008,$0008,$0008,$0008
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$0004,$0004,$0004,$0004,$0004,$0004,$0004,$0004
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8
	dc.w	$fff8,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8
	dc.w	$fff8,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8
	dc.w	$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff4
	dc.w	$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff4
	dc.w	$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff0,$fff0
	dc.w	$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0
	dc.w	$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0
	dc.w	$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0
	dc.w	$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec
	dc.w	$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec
	dc.w	$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec
	dc.w	$ffec,$ffec,$ffec,$ffec,$ffe8,$ffe8,$ffe8,$ffe8
	dc.w	$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8
	dc.w	$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8
	dc.w	$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8
	dc.w	$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4,$ffe4
	dc.w	$ffe4,$ffe4,$ffe4,$ffe4,$ffe8,$ffe8,$ffe8,$ffe8
	dc.w	$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8
	dc.w	$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8
	dc.w	$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8
	dc.w	$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffe8,$ffec,$ffec
	dc.w	$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec
	dc.w	$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec
	dc.w	$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec,$ffec
	dc.w	$ffec,$ffec,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0
	dc.w	$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0
	dc.w	$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0,$fff0
	dc.w	$fff0,$fff0,$fff0,$fff0,$fff4,$fff4,$fff4,$fff4
	dc.w	$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff4
	dc.w	$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff4,$fff4
	dc.w	$fff4,$fff4,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8
	dc.w	$fff8,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8
	dc.w	$fff8,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8,$fff8
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc
	dc.w	$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc,$fffc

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
* "PRESENTS" passes by from the right to the left.
*----------------------------------------------------------------------------
ShowPresents:
	bsr.s	WaitVBL
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	#0,BLTDMOD(a6)
	move.l	#SCREEN,BLTDPT(a6)		; clear the three screens
	move.w	#$a250,BLTSIZE(a6)		; 649 lines x 16 words
	moveq	#19,d7				; the green borders for 20 frames
.border
	bsr.w	WaitVBL
	move.l	#CL_Presents,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	dbf	d7,.border
	move.w	#173,d7				; 174 frames of animation
	move.l	ExtMem,PresentsPtr		; from the start
	move.w	#166,WavePos1			; wave positions
	move.w	#$fd8e,WavePos2
.frame
	bsr.w	WaitVBL
	bsr.w	DrawPresents			; letters
	bsr.w	DrawColours			; and their colours
	dbf	d7,.frame
	rts

*----------------------------------------------------------------------------
* The borders leave: two lines per frame, and their colour becomes the background.
*----------------------------------------------------------------------------
LeaveBorders:
	moveq	#24,d7
	lea	BorderColours(pc),a1
.frame
	bsr.w	WaitVBL
	move.w	(a1),CL_UpperColour		; colours of the two parts
	move.w	(a1)+,CL_LowerColour
	lea	CL_UpperPtr(pc),a0		; upper border: pointer + 2 lines
	move.w	2(a0),d0
	swap	d0
	move.w	6(a0),d0
	addi.l	#88,d0
	move.w	d0,6(a0)
	swap	d0
	move.w	d0,2(a0)
	lea	CL_LowerPtr(pc),a0		; lower border: - 2 lines
	move.w	2(a0),d0
	swap	d0
	move.w	6(a0),d0
	subi.l	#88,d0
	move.w	d0,6(a0)
	swap	d0
	move.w	d0,2(a0)
	dbf	d7,.frame
	rts
BorderColours:
	dc.w	$0164,$0164,$0164,$0164,$0154,$0154,$0154,$0154
	dc.w	$0144,$0144,$0144,$0144,$0234,$0234,$0234,$0234
	dc.w	$0223,$0223,$0223,$0223,$0213,$0213,$0213,$0213
	dc.w	$0203,$0203,$0203,$0203,$0203,$0203,$0203,$0203
	dc.w	$0203,$0203

*----------------------------------------------------------------------------
* The wall of coloured blocks: from the background colour to many colours to white.
*----------------------------------------------------------------------------
ShowBlocks:
	bsr.w	WaitVBL
	move.l	#CL_Blocks,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.l	FramePtr,a5
	clr.l	(a5)
	bsr.w	RandomBlocks			; draw it behind the scenes
	bsr.w	MakeBlinds			; and prepare the blinds
.wait
	cmpi.l	#4,(a5)
	blt.s	.wait
	lea	BlockColours(pc),a0		; colours
.step
	bsr.w	WaitVBL				; two frames per step
	bsr.w	WaitVBL
	move.l	a0,usp
	moveq	#15,d7
	lea	CL_BlockColours(pc),a1		; COLOR01-15 and COLOR00
.colour
	move.w	(a0)+,(a1)
	addq.l	#4,a1
	dbf	d7,.colour
	move.w	CL_BlockColours(pc),CL_BlockBack
	cmpi.w	#-1,(a0)			; 16 colours ahead: the end
	beq.s	.done
	move.l	usp,a0
	addq.l	#2,a0				; one further in the table
	bra.s	.step
.done
	rts

*----------------------------------------------------------------------------
* The palettes overlap: each step reads 16 colours from one word further on.
*----------------------------------------------------------------------------
BlockColours:
	dc.w	$0203,$0203,$0203,$0203,$0203,$0203,$0203,$0203
	dc.w	$0203,$0203,$0203,$0203,$0203,$0203,$0203,$0203
	dc.w	$0304,$0405,$0516,$0627,$0738,$0849,$095a,$0a7b
	dc.w	$0b9c,$0cbd,$0ede,$0fff,$0fff,$0fff,$0fff,$0fff
	dc.w	$0fff,$0fff,$0fff,$0fff,$0fff,$0fff,$0fff,$0fff
	dc.w	$0fff,$0fff,$0fff,$0fff,$0fff,$0fff,$0fff,$ffff

*----------------------------------------------------------------------------
* The blinds close.  The entire screen is one line of 148 bytes, repeated all the time,
* and going from one step to the next means moving the pointers by 32 pixels.
*----------------------------------------------------------------------------
CloseBlinds:
	bsr.w	WaitVBL
	move.l	#CL_Blinds,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
.step
	bsr.w	WaitVBL				; two frames per step
	bsr.w	WaitVBL
	move.l	BlindPtr(pc),d0
	subq.l	#4,d0				; 4 bytes to the left
	cmpi.l	#BLINDLINE-4,d0
	beq.s	.done
	move.l	d0,BlindPtr
	lea	CL_BlindPtrs,a0			; set the 5 plane pointers
	moveq	#4,d1
.plane
	move.w	d0,6(a0)
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	addi.l	#148,d0
	addq.l	#8,a0
	dbf	d1,.plane
	bra.s	.step
.done
	rts
BlindPtr:
	dc.l	BLINDLINE+108

*----------------------------------------------------------------------------
* RINK A DINK: two pictures and eight sprites, everything swings.  The three
* parts fade in one after the other.
*----------------------------------------------------------------------------
ShowNames:
	bsr.w	WaitVBL
	move.l	#CL_Names,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.b	#3,SwingFlags			; sprites shall swing smaller
	bsr.w	ShowPositions			; show them where they are,
	bsr.w	CalcPositions			; calculate the next position
	moveq	#15,d7
.wait
	bsr.w	WaitVBL
	dbf	d7,.wait
	lea	FadeA,a0			; "A": COLOR17-31
	moveq	#12,d7
.fade1
	moveq	#5,d6
.slow1
	bsr.w	WaitVBL
	bsr.w	ShowPositions
	tst.w	d6				; 6 frames for each step,
	beq.s	.skip1
	bsr.w	CalcPositions			; the last one is done below
.skip1
	dbf	d6,.slow1
	lea	CL_AColours,a1
	moveq	#14,d6
.colour1
	move.w	(a0)+,(a1)
	addq.l	#4,a1
	dbf	d6,.colour1
	bsr.w	CalcPositions
	dbf	d7,.fade1
	moveq	#15,d7
.pause1
	bsr.w	WaitVBL
	bsr.w	ShowPositions
	bsr.w	CalcPositions
	dbf	d7,.pause1
	lea	FadeRink,a0			; "RINK"
	moveq	#12,d7
.fade2
	moveq	#5,d6
.slow2
	bsr.w	WaitVBL
	bsr.w	ShowPositions
	tst.w	d6
	beq.s	.skip2
	bsr.w	CalcPositions
.skip2
	dbf	d6,.slow2
	lea	CL_RinkColours,a1
	moveq	#14,d6
.colour2
	move.w	(a0)+,(a1)
	addq.l	#4,a1
	dbf	d6,.colour2
	bsr.w	CalcPositions
	dbf	d7,.fade2
	moveq	#15,d7
.pause2
	bsr.w	WaitVBL
	bsr.w	ShowPositions
	bsr.w	CalcPositions
	dbf	d7,.pause2
	lea	FadeDink,a0			; "DINK"
	moveq	#12,d7
.fade3
	moveq	#5,d6
.slow3
	bsr.w	WaitVBL
	bsr.w	ShowPositions
	tst.w	d6
	beq.s	.skip3
	bsr.w	CalcPositions
.skip3
	dbf	d6,.slow3
	lea	CL_DinkColours,a1
	moveq	#14,d6
.colour3
	move.w	(a0)+,(a1)
	addq.l	#4,a1
	dbf	d6,.colour3
	bsr.w	CalcPositions
	dbf	d7,.fade3
	move.w	#189,d7				; everything there: 190 frames
.swing
	bsr.w	WaitVBL
	bsr.w	ShowPositions
	bsr.w	CalcPositions
	dbf	d7,.swing
	lea	FadeOut,a0			; then all of it to black
	moveq	#14,d7
.fadeout
	moveq	#1,d6
.slow4
	bsr.w	WaitVBL
	bsr.w	ShowPositions
	tst.w	d6
	beq.s	.skip4
	bsr.w	CalcPositions
.skip4
	dbf	d6,.slow4
	move.w	(a0)+,CL_NamesBack		; background
	lea	CL_RinkColours,a1		; "RINK"
	moveq	#14,d6
.colour4
	move.w	(a0)+,(a1)
	addq.l	#4,a1
	dbf	d6,.colour4
	lea	CL_AColours,a1			; "A"
	moveq	#14,d6
.colour5
	move.w	(a0)+,(a1)
	addq.l	#4,a1
	dbf	d6,.colour5
	lea	CL_DinkColours,a1		; "DINK"
	moveq	#14,d6
.colour6
	move.w	(a0)+,(a1)
	addq.l	#4,a1
	dbf	d6,.colour6
	bsr.w	CalcPositions
	dbf	d7,.fadeout
	rts

*----------------------------------------------------------------------------
* The LEMON. logo appears behind random shapes: where the fifth plane is set the
* palette COLOR17-31 is four steps darker.  Meanwhile it moves up.
*----------------------------------------------------------------------------
ShowLogo:
	lea	LogoWay(pc),a0
.up
	bsr.w	WaitVBL
	bsr.w	RandomMask			; new shapes
	bsr.w	FadeLogo			; next colours
	move.b	(a0)+,d0
	move.b	d0,CL_LogoTop			; DIWSTRT and DIWSTOP: 100 lines
	addi.b	#100,d0
	move.b	d0,CL_LogoBottom
	cmpi.b	#$ff,(a0)
	bne.w	.up
	moveq	#37,d7				; it has arrived
.stay
	bsr.w	WaitVBL
	bsr.w	RandomMask
	bsr.w	FadeLogo
	dbf	d7,.stay
	moveq	#29,d7
.wait
	bsr.w	WaitVBL
	dbf	d7,.wait
	moveq	#15,d7				; from grey to brown
	lea	FadeGreyBrown(pc),a0
.brown
	bsr.w	WaitVBL
	lea	CL_LogoColours1(pc),a1		; COLOR01-15 and 17-31
	lea	CL_LogoColours2(pc),a2
	moveq	#14,d6
.colour
	move.w	(a0)+,d0
	move.w	d0,(a1)
	move.w	d0,(a2)
	addq.l	#4,a1
	addq.l	#4,a2
	dbf	d6,.colour
	dbf	d7,.brown
	rts
LogoWay:					; upper line of the logo
	dc.b	$b6,$b3,$b0,$ad,$aa,$a7,$a4,$a1
	dc.b	$9e,$9c,$99,$97,$94,$92,$90,$8d
	dc.b	$8b,$89,$87,$86,$84,$82,$81,$7f
	dc.b	$7e,$7d,$7c,$7b,$7a,$79,$78,$77
	dc.b	$77,$76,$76,$76,$76,$76,$76,$ff
FadeBlackGrey:					; 16 * 15 colours
	ds.w	240
FadeGreyBrown:
	ds.w	240
LogoBlack:
	ds.w	15
LogoGrey:
	dc.w	$0fff,$0eff,$0dee,$0cdd,$0bcc,$0abb,$09aa,$0899
	dc.w	$0788,$0677,$0566,$0455,$0344,$0233,$0122

*----------------------------------------------------------------------------
* The logo turns away, and then its colours melt into the background.
*----------------------------------------------------------------------------
LeaveLogo:
	bsr.w	WaitVBL
	move.l	#CL_Turn,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	moveq	#0,d7
.once
	bsr.w	WaitVBL
	bsr.w	TurnLogo
	dbf	d7,.once			; a loop for just one frame
	moveq	#31,d7
	lea	FadeBrownPurple,a1
.turn
	bsr.w	WaitVBL
	lea	CL_TurnColours,a0		; COLOR00-15
	moveq	#15,d6
.colour
	move.w	(a1)+,(a0)
	addq.l	#4,a0
	dbf	d6,.colour
	bsr.w	TurnLogo
	dbf	d7,.turn
	rts
LogoBrown0:					; COLOR00 of
	dc.w	0
LogoBrown:
	dc.w	$0ffe,$0eec,$0eda,$0dc8,$0cb7,$0ca6,$0b95,$0b84
	dc.w	$0a83,$0973,$0962,$0852,$0741,$0631,$0521
LogoPurple:
	dc.w	$0614,$0614,$0614,$0614,$0614,$0614,$0614,$0614
	dc.w	$0614,$0614,$0614,$0614,$0614,$0614,$0614,$0614
FadeBrownPurple:				; 32 * 16 colours
	ds.w	512

*----------------------------------------------------------------------------
* The star.  At first it is so near that it fills the whole screen with purple.  Then it
* flies away, and the green borders behind it come into sight.
*----------------------------------------------------------------------------
ShowStar:
	moveq	#19,d7
.prepare
	bsr.w	WaitVBL
	bsr.w	DrawStar			; first behind the old picture
	dbf	d7,.prepare
	bsr.w	WaitVBL
	move.l	#CL_Star,COP1LC(a6)		; now show it
	move.w	d0,COPJMP1(a6)
	bsr.w	DrawStar
	moveq	#29,d7
.spin
	bsr.w	WaitVBL
	bsr.w	DrawStar
	addi.w	#13,Distance			; moving away: smaller
	dbf	d7,.spin
	moveq	#69,d7
.leave
	bsr.w	WaitVBL
	bsr.w	DrawStar
	addi.w	#13,Distance
	move.w	StarSpeed(pc),d0		; to the right, faster and faster
	add.w	d0,CentreX
	addi.l	#$2345,StarSpeed
	dbf	d7,.leave
	rts
StarSpeed:					; pixels per frame, 16.16
	dc.l	0

*----------------------------------------------------------------------------
* Next step of the two palettes of the logo, every third frame.
*----------------------------------------------------------------------------
FadeLogo:
	subq.w	#1,FadeWait
	bne.s	.done
	move.w	#3,FadeWait
	lea	CL_LogoColours1,a1		; COLOR01-15: normal
	lea	CL_LogoColours2,a2		; COLOR17-31: behind the shapes
	move.w	FadeStep1(pc),d1
	bpl.s	.low1
	moveq	#0,d1
.low1
	cmpi.w	#15,d1
	ble.s	.high1
	move.w	#15,d1
.high1
	move.w	FadeStep2(pc),d2
	bpl.s	.low2
	moveq	#0,d2
.low2
	cmpi.w	#15,d2
	ble.s	.high2
	move.w	#15,d2
.high2
	muls.w	#30,d1				; 15 colours of 2 bytes
	muls.w	#30,d2
	lea	FadeBlackGrey,a3
	lea	FadeBlackGrey,a4
	add.l	d1,a3
	add.l	d2,a4
	moveq	#14,d0
.colour
	move.w	(a3)+,(a1)
	move.w	(a4)+,(a2)
	addq.l	#4,a1
	addq.l	#4,a2
	dbf	d0,.colour
	addq.w	#1,FadeStep1
	addq.w	#1,FadeStep2
.done
	rts
FadeWait:
	dc.w	$0001
FadeStep1:
	dc.w	0
FadeStep2:					; starts four steps later
	dc.w	$fffc

*----------------------------------------------------------------------------
* Put the calculated positions into the sprites and the copper list, and let the sprites
* swing less and less, as wanted.
*----------------------------------------------------------------------------
ShowPositions:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	SpriteCtrl(pc),a0
	lea	SpritesA,a1
	moveq	#7,d7
.sprite
	move.l	(a0)+,(a1)			; both control words
	lea	$108(a1),a1
	dbf	d7,.sprite			; "RINK": 4 plane pointers
	move.l	RinkPtr(pc),d0
	lea	CL_RinkPtrs,a0
	moveq	#3,d1
.plane1
	move.w	d0,6(a0)
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	addi.l	#38,d0
	addq.l	#8,a0
	dbf	d1,.plane1
	move.b	RinkScroll(pc),CL_RinkScroll	; and BPLCON1
	move.l	DinkPtr(pc),d0			; the same for "DINK"
	lea	CL_DinkPtrs,a0
	moveq	#3,d1
.plane2
	move.w	d0,6(a0)
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	addi.l	#38,d0
	addq.l	#8,a0
	dbf	d1,.plane2
	move.b	DinkScroll(pc),CL_DinkScroll
	btst.b	#0,SwingFlags			; bit 0: smaller to the side
	beq.s	.nox
	subq.w	#1,SizeAX
.nox
	btst.b	#1,SwingFlags			; bit 1: smaller up and down
	beq.s	.noy
	subq.w	#1,SizeAY

*----------------------------------------------------------------------------
* Lower limits of the six amplitudes.
*----------------------------------------------------------------------------
.noy
	cmpi.w	#0,SizeRinkX
	bge.s	.ok1
	move.w	#0,SizeRinkX
.ok1
	cmpi.w	#0,SizeRinkY
	bge.s	.ok2
	move.w	#0,SizeRinkY
.ok2
	cmpi.w	#80,SizeAX
	bge.s	.ok3
	move.w	#80,SizeAX
.ok3
	cmpi.w	#40,SizeAY
	bge.s	.ok4
	move.w	#40,SizeAY
.ok4
	cmpi.w	#0,SizeDinkX
	bge.s	.ok5
	move.w	#0,SizeDinkX
.ok5
	cmpi.w	#0,SizeDinkY
	bge.s	.ok6
	move.w	#0,SizeDinkY
.ok6
	movem.l	(sp)+,d0-d7/a0-a6
	rts
SwingFlags:
	dc.w	0

*----------------------------------------------------------------------------
* Next positions.  All of them work in the same way: the sum of two sines for x, and
* of two others for y.
*----------------------------------------------------------------------------
CalcPositions:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	SwingSine(pc),a0
	movem.w	AngleA(pc),d1-d2		; "A" ---------------------
	movem.w	AngleA2(pc),d3-d4
	add.w	SpeedAX(pc),d1			; angles + speeds
	add.w	SpeedAY(pc),d2
	add.w	SpeedAX2(pc),d3
	add.w	SpeedAY2(pc),d4
	andi.w	#$3fe,d1
	andi.w	#$3fe,d2
	andi.w	#$3fe,d3
	andi.w	#$3fe,d4
	movem.w	d1-d2,AngleA
	movem.w	d3-d4,AngleA2
	move.w	0(a0,d1.w),d1			; sin(a) + sin(b)
	add.w	0(a0,d3.w),d1
	muls.w	SizeAX(pc),d1			; * amplitude
	swap	d1
	add.w	CentreAX(pc),d1			; + centre
	move.w	0(a0,d2.w),d2
	add.w	0(a0,d4.w),d2
	muls.w	SizeAY(pc),d2
	swap	d2
	add.w	CentreAY(pc),d2
	moveq	#1,d3				; bit 0 of x is on its own
	and.b	d1,d3
	asr.w	#1,d1				; HSTART / 2
	move.w	d2,d4
	addi.w	#64,d4				; VSTOP: 64 lines
	btst.l	#8,d4
	beq.s	.below
	ori.b	#2,d3				; bit 8 of VSTOP
.below
	lea	SpriteCtrl(pc),a1
	moveq	#3,d0				; 4 pairs of attached sprites
.pair
	move.b	d2,(a1)
	move.b	d1,1(a1)
	move.b	d4,2(a1)
	andi.b	#$fc,3(a1)
	or.b	d3,3(a1)
	addq.l	#4,a1
	move.b	d2,(a1)				; the same for the second one
	move.b	d1,1(a1)
	move.b	d4,2(a1)
	andi.b	#$fc,3(a1)
	or.b	d3,3(a1)
	addq.l	#4,a1
	addq.b	#8,d1				; next pair: 16 pixels
	dbf	d0,.pair
	movem.w	AngleRink(pc),d1-d2		; "RINK" ------------------
	movem.w	AngleRink2(pc),d3-d4
	add.w	SpeedRinkX(pc),d1
	add.w	SpeedRinkY(pc),d2
	add.w	SpeedRinkX2(pc),d3
	add.w	SpeedRinkY2(pc),d4
	andi.w	#$3fe,d1
	andi.w	#$3fe,d2
	andi.w	#$3fe,d3
	andi.w	#$3fe,d4
	movem.w	d1-d2,AngleRink
	movem.w	d3-d4,AngleRink2
	move.w	0(a0,d1.w),d1
	add.w	0(a0,d3.w),d1
	muls.w	SizeRinkX(pc),d1
	swap	d1
	add.w	CentreRinkX(pc),d1
	move.w	0(a0,d2.w),d2
	add.w	0(a0,d4.w),d2
	muls.w	SizeRinkY(pc),d2
	swap	d2
	add.w	CentreRinkY(pc),d2
	move.l	#RinkGfx,d0			; picture - y lines - x/16 words
	muls.w	#152,d2
	add.l	d2,d0
	move.w	d1,d2
	asr.w	#4,d2
	add.w	d2,d2
	ext.l	d2
	sub.l	d2,d0
	andi.w	#$f,d1				; the rest for BPLCON1
	muls.w	#17,d1
	move.b	d1,RinkScroll
	move.l	d0,RinkPtr
	movem.w	AngleDink(pc),d1-d2		; "DINK" ------------------
	movem.w	AngleDink2(pc),d3-d4
	add.w	SpeedDinkX(pc),d1
	add.w	SpeedDinkY(pc),d2
	add.w	SpeedDinkX2(pc),d3
	add.w	SpeedDinkY2(pc),d4
	andi.w	#$3fe,d1
	andi.w	#$3fe,d2
	andi.w	#$3fe,d3
	andi.w	#$3fe,d4
	movem.w	d1-d2,AngleDink
	movem.w	d3-d4,AngleDink2
	move.w	0(a0,d1.w),d1
	add.w	0(a0,d3.w),d1
	muls.w	SizeDinkX(pc),d1
	swap	d1
	add.w	CentreDinkX(pc),d1
	move.w	0(a0,d2.w),d2
	add.w	0(a0,d4.w),d2
	muls.w	SizeDinkY(pc),d2
	swap	d2
	add.w	CentreDinkY(pc),d2
	move.l	#DinkGfx,d0
	muls.w	#152,d2
	add.l	d2,d0
	move.w	d1,d2
	asr.w	#4,d2
	add.w	d2,d2
	ext.l	d2
	sub.l	d2,d0
	andi.w	#$f,d1
	muls.w	#17,d1
	move.b	d1,DinkScroll
	move.l	d0,DinkPtr
	movem.l	(sp)+,d0-d7/a0-a6
	rts
AngleRink:
	dc.w	$0234,$0000
AngleA:
	dc.w	$0000,$0200
AngleDink:
	dc.w	$0178,$0272
AngleRink2:
	dc.w	$0128,$0000
AngleA2:
	dc.w	$0100,$0300
AngleDink2:
	dc.w	$0364,$0024
SpeedRinkX:
	dc.w	$ffec
SpeedRinkY:
	dc.w	$fff8
SpeedAX:
	dc.w	$0010
SpeedAY:
	dc.w	$fff8
SpeedDinkX:
	dc.w	$0010
SpeedDinkY:
	dc.w	$000e
SpeedRinkX2:
	dc.w	$000e
SpeedRinkY2:
	dc.w	$0012
SpeedAX2:
	dc.w	$fff8
SpeedAY2:
	dc.w	$0012
SpeedDinkX2:
	dc.w	$ffe8
SpeedDinkY2:
	dc.w	$ffec
SizeRinkX:
	dc.w	$0020
SizeRinkY:
	dc.w	$0020
SizeAX:
	dc.w	$00b0
SizeAY:
	dc.w	$00b0
SizeDinkX:
	dc.w	$0020
SizeDinkY:
	dc.w	$0020
CentreRinkX:
	dc.w	$0010
CentreRinkY:
	dc.w	$0010
CentreAX:
	dc.w	$0100
CentreAY:
	dc.w	$0088
CentreDinkX:
	dc.w	$0010
CentreDinkY:
	dc.w	$fff0
SpriteCtrl:					; for 8 sprites
	dc.w	$0000,$0080
	dc.w	$0000,$0080
	dc.w	$0000,$0080
	dc.w	$0000,$0080
	dc.w	$0000,$0080
	dc.w	$0000,$0080
	dc.w	$0000,$0080
	dc.w	$0000,$0080
RinkScroll:
	ds.b	1
DinkScroll:
	ds.b	1
RinkPtr:
	dc.l	BorderBottom+2968
DinkPtr:
	dc.l	RinkGfx+32526

*----------------------------------------------------------------------------
* "PRESENTS" between the green borders.
*----------------------------------------------------------------------------
CL_Presents:
	dc.w	DIWSTRT,$1c71
	dc.w	DIWSTOP,$34d1
	dc.w	DDFSTRT,$0030
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$0000
	dc.w	BPL2MOD,$0000
	dc.w	BPLCON0,$1200			; 1 bitplanes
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
	dc.w	COLOR00,$0000
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0203
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR01
CL_UpperColour:
	dc.w	$0164
CL_UpperPtr:
	dc.w	BPL1PTH,BorderTop>>16,BPL1PTL,BorderTop&$ffff
	dc.w	$5c0f,$fffe			; wait line 92
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	$6c0f,$fffe			; wait line 108
	dc.w	COLOR01,$0203
	dc.w	COLOR02,$0203
	dc.w	COLOR03,$0203
	dc.w	COLOR04,$0203
	dc.w	COLOR05,$0203
	dc.w	COLOR06,$0203
	dc.w	COLOR07,$0203
	dc.w	COLOR08,$0203
	dc.w	COLOR09,$0203
	dc.w	COLOR10,$0203
	dc.w	COLOR11,$0203
	dc.w	COLOR12,$0203
	dc.w	COLOR13,$0203
	dc.w	COLOR14,$0203
	dc.w	COLOR15,$0203
	dc.w	COLOR16,$0464
	dc.w	COLOR17,$0cef
	dc.w	COLOR18,$08cd
	dc.w	COLOR19,$05bc
	dc.w	COLOR20,$02ab
	dc.w	COLOR21,$019a
	dc.w	COLOR22,$0089
	dc.w	COLOR23,$0078
	dc.w	COLOR24,$0fec
	dc.w	COLOR25,$0dc8
	dc.w	COLOR26,$0cb5
	dc.w	COLOR27,$0ba2
	dc.w	COLOR28,$0a91
	dc.w	COLOR29,$0980
	dc.w	COLOR30,$0870
	dc.w	COLOR31,$0870
	dc.w	$6e0f,$fffe			; wait line 110
	dc.w	COP2LCH
CL_PresentsHi:
	dc.w	$0004
	dc.w	COP2LCL
CL_PresentsLo:
	dc.w	$0030
	dc.w	COPJMP2,$0000
	dc.w	$e00f,$fffe			; wait line 224
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	COLOR01
CL_LowerColour:
	dc.w	$0164
	dc.w	BPL1MOD,$0000
	dc.w	BPL2MOD,$0000
CL_LowerPtr:
	dc.w	BPL1PTH,BorderBottom>>16,BPL1PTL,BorderBottom&$ffff
	dc.w	$f40f,$fffe			; wait line 244
	dc.w	BPLCON0,$1200			; 1 bitplanes
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list

*----------------------------------------------------------------------------
* Four lists for the letters.  The fifth plane needs a new pointer in each line, as the modulo
* of the odd planes is already used for the colours.
*----------------------------------------------------------------------------
CL_Letters1:
	dc.w	BPL1PTH,$0005
	dc.w	BPL1PTL,$60c4
	dc.w	BPL2PTH,$0005
	dc.w	BPL2PTL,$60f0
	dc.w	BPL3PTH,$0005
	dc.w	BPL3PTL,$611c
	dc.w	BPL4PTH,$0005
	dc.w	BPL4PTL,$6148
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$6f07,$fffe			; wait line 111
	dc.w	BPLCON0,$5200			; 5 bitplanes
	dc.w	$6f0f,$fffe			; wait line 111
	dc.w	BPL5PTH,(SCREEN+44)>>16,BPL5PTL,(SCREEN+44)&$ffff
	dc.w	$700f,$fffe			; wait line 112
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$4d84
	dc.w	$710f,$fffe			; wait line 113
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$4db0
	dc.w	$720f,$fffe			; wait line 114
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$4ddc
	dc.w	$730f,$fffe			; wait line 115
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$4e08
	dc.w	$740f,$fffe			; wait line 116
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$4e34
	dc.w	$750f,$fffe			; wait line 117
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$4e60
	dc.w	$760f,$fffe			; wait line 118
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$4e8c
	dc.w	$770f,$fffe			; wait line 119
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$4eb8
	dc.w	$780f,$fffe			; wait line 120
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$4ee4
	dc.w	$790f,$fffe			; wait line 121
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$4f10
	dc.w	$7a0f,$fffe			; wait line 122
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$4f3c
	dc.w	$7b0f,$fffe			; wait line 123
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$4f68
	dc.w	$7c0f,$fffe			; wait line 124
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$4f94
	dc.w	$7d0f,$fffe			; wait line 125
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$4fc0
	dc.w	$7e0f,$fffe			; wait line 126
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$4fec
	dc.w	$7f0f,$fffe			; wait line 127
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5018
	dc.w	$800f,$fffe			; wait line 128
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5044
	dc.w	$810f,$fffe			; wait line 129
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5070
	dc.w	$820f,$fffe			; wait line 130
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$509c
	dc.w	$830f,$fffe			; wait line 131
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$50c8
	dc.w	$840f,$fffe			; wait line 132
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$50f4
	dc.w	$850f,$fffe			; wait line 133
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5120
	dc.w	$860f,$fffe			; wait line 134
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$514c
	dc.w	$870f,$fffe			; wait line 135
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5178
	dc.w	$880f,$fffe			; wait line 136
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$51a4
	dc.w	$890f,$fffe			; wait line 137
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$51d0
	dc.w	$8a0f,$fffe			; wait line 138
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$51fc
	dc.w	$8b0f,$fffe			; wait line 139
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5228
	dc.w	$8c0f,$fffe			; wait line 140
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5254
	dc.w	$8d0f,$fffe			; wait line 141
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5280
	dc.w	$8e0f,$fffe			; wait line 142
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$52ac
	dc.w	$8f0f,$fffe			; wait line 143
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$52d8
	dc.w	$900f,$fffe			; wait line 144
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5304
	dc.w	$910f,$fffe			; wait line 145
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5330
	dc.w	$920f,$fffe			; wait line 146
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$535c
	dc.w	$930f,$fffe			; wait line 147
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5388
	dc.w	$940f,$fffe			; wait line 148
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$53b4
	dc.w	$950f,$fffe			; wait line 149
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$53e0
	dc.w	$960f,$fffe			; wait line 150
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$540c
	dc.w	$970f,$fffe			; wait line 151
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5438
	dc.w	$980f,$fffe			; wait line 152
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5464
	dc.w	$990f,$fffe			; wait line 153
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5490
	dc.w	$9a0f,$fffe			; wait line 154
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$54bc
	dc.w	$9b0f,$fffe			; wait line 155
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$54e8
	dc.w	$9c0f,$fffe			; wait line 156
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5514
	dc.w	$9d0f,$fffe			; wait line 157
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5540
	dc.w	$9e0f,$fffe			; wait line 158
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$556c
	dc.w	$9f0f,$fffe			; wait line 159
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5598
	dc.w	$a00f,$fffe			; wait line 160
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$55c4
	dc.w	$a10f,$fffe			; wait line 161
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$55f0
	dc.w	$a20f,$fffe			; wait line 162
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$561c
	dc.w	$a30f,$fffe			; wait line 163
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5648
	dc.w	$a40f,$fffe			; wait line 164
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5674
	dc.w	$a50f,$fffe			; wait line 165
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$56a0
	dc.w	$a60f,$fffe			; wait line 166
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$56cc
	dc.w	$a70f,$fffe			; wait line 167
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$56f8
	dc.w	$a80f,$fffe			; wait line 168
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5724
	dc.w	$a90f,$fffe			; wait line 169
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5750
	dc.w	$aa0f,$fffe			; wait line 170
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$577c
	dc.w	$ab0f,$fffe			; wait line 171
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$57a8
	dc.w	$ac0f,$fffe			; wait line 172
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$57d4
	dc.w	$ad0f,$fffe			; wait line 173
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5800
	dc.w	$ae0f,$fffe			; wait line 174
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$582c
	dc.w	$af0f,$fffe			; wait line 175
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5858
	dc.w	$b00f,$fffe			; wait line 176
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5884
	dc.w	$b10f,$fffe			; wait line 177
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$58b0
	dc.w	$b20f,$fffe			; wait line 178
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$58dc
	dc.w	$b30f,$fffe			; wait line 179
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5908
	dc.w	$b40f,$fffe			; wait line 180
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5934
	dc.w	$b50f,$fffe			; wait line 181
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5960
	dc.w	$b60f,$fffe			; wait line 182
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$598c
	dc.w	$b70f,$fffe			; wait line 183
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$59b8
	dc.w	$b80f,$fffe			; wait line 184
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$59e4
	dc.w	$b90f,$fffe			; wait line 185
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5a10
	dc.w	$ba0f,$fffe			; wait line 186
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5a3c
	dc.w	$bb0f,$fffe			; wait line 187
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5a68
	dc.w	$bc0f,$fffe			; wait line 188
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5a94
	dc.w	$bd0f,$fffe			; wait line 189
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5ac0
	dc.w	$be0f,$fffe			; wait line 190
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5aec
	dc.w	$bf0f,$fffe			; wait line 191
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5b18
	dc.w	$c00f,$fffe			; wait line 192
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5b44
	dc.w	$c10f,$fffe			; wait line 193
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5b70
	dc.w	$c20f,$fffe			; wait line 194
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5b9c
	dc.w	$c30f,$fffe			; wait line 195
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5bc8
	dc.w	$c40f,$fffe			; wait line 196
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5bf4
	dc.w	$c50f,$fffe			; wait line 197
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5c20
	dc.w	$c60f,$fffe			; wait line 198
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5c4c
	dc.w	$c70f,$fffe			; wait line 199
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5c78
	dc.w	$c80f,$fffe			; wait line 200
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5ca4
	dc.w	$c90f,$fffe			; wait line 201
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5cd0
	dc.w	$ca0f,$fffe			; wait line 202
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5cfc
	dc.w	$cb0f,$fffe			; wait line 203
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5d28
	dc.w	$cc0f,$fffe			; wait line 204
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5d54
	dc.w	$cd0f,$fffe			; wait line 205
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5d80
	dc.w	$ce0f,$fffe			; wait line 206
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5dac
	dc.w	$cf0f,$fffe			; wait line 207
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5dd8
	dc.w	$d00f,$fffe			; wait line 208
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5e04
	dc.w	$d10f,$fffe			; wait line 209
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5e30
	dc.w	$d20f,$fffe			; wait line 210
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5e5c
	dc.w	$d30f,$fffe			; wait line 211
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5e88
	dc.w	$d40f,$fffe			; wait line 212
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5eb4
	dc.w	$d50f,$fffe			; wait line 213
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5ee0
	dc.w	$d60f,$fffe			; wait line 214
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5f0c
	dc.w	$d70f,$fffe			; wait line 215
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5f38
	dc.w	$d80f,$fffe			; wait line 216
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5f64
	dc.w	$d90f,$fffe			; wait line 217
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5f90
	dc.w	$da0f,$fffe			; wait line 218
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5fbc
	dc.w	$db0f,$fffe			; wait line 219
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$5fe8
	dc.w	$dc0f,$fffe			; wait line 220
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6014
	dc.w	$dd0f,$fffe			; wait line 221
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6040
	dc.w	$de0f,$fffe			; wait line 222
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$606c
	dc.w	$df0f,$fffe			; wait line 223
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6098
	dc.w	COP2LCH,(CL_PresentsLo+6)>>16,COP2LCL,(CL_PresentsLo+6)&$ffff
	dc.w	COPJMP2,$0000
CL_Letters2:
	dc.w	BPL1PTH,$0005
	dc.w	BPL1PTL,$750c
	dc.w	BPL2PTH,$0005
	dc.w	BPL2PTL,$7538
	dc.w	BPL3PTH,$0005
	dc.w	BPL3PTL,$7564
	dc.w	BPL4PTH,$0005
	dc.w	BPL4PTL,$7590
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$6f07,$fffe			; wait line 111
	dc.w	BPLCON0,$5200			; 5 bitplanes
	dc.w	$6f0f,$fffe			; wait line 111
	dc.w	BPL5PTH,(SCREEN+44+1*118*44)>>16,BPL5PTL,(SCREEN+44+1*118*44)&$ffff
	dc.w	$700f,$fffe			; wait line 112
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$61cc
	dc.w	$710f,$fffe			; wait line 113
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$61f8
	dc.w	$720f,$fffe			; wait line 114
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6224
	dc.w	$730f,$fffe			; wait line 115
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6250
	dc.w	$740f,$fffe			; wait line 116
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$627c
	dc.w	$750f,$fffe			; wait line 117
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$62a8
	dc.w	$760f,$fffe			; wait line 118
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$62d4
	dc.w	$770f,$fffe			; wait line 119
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6300
	dc.w	$780f,$fffe			; wait line 120
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$632c
	dc.w	$790f,$fffe			; wait line 121
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6358
	dc.w	$7a0f,$fffe			; wait line 122
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6384
	dc.w	$7b0f,$fffe			; wait line 123
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$63b0
	dc.w	$7c0f,$fffe			; wait line 124
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$63dc
	dc.w	$7d0f,$fffe			; wait line 125
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6408
	dc.w	$7e0f,$fffe			; wait line 126
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6434
	dc.w	$7f0f,$fffe			; wait line 127
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6460
	dc.w	$800f,$fffe			; wait line 128
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$648c
	dc.w	$810f,$fffe			; wait line 129
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$64b8
	dc.w	$820f,$fffe			; wait line 130
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$64e4
	dc.w	$830f,$fffe			; wait line 131
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6510
	dc.w	$840f,$fffe			; wait line 132
	dc.w	BPL5PTH,BLINDLINE>>16,BPL5PTL,BLINDLINE&$ffff
	dc.w	$850f,$fffe			; wait line 133
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6568
	dc.w	$860f,$fffe			; wait line 134
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6594
	dc.w	$870f,$fffe			; wait line 135
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$65c0
	dc.w	$880f,$fffe			; wait line 136
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$65ec
	dc.w	$890f,$fffe			; wait line 137
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6618
	dc.w	$8a0f,$fffe			; wait line 138
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6644
	dc.w	$8b0f,$fffe			; wait line 139
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6670
	dc.w	$8c0f,$fffe			; wait line 140
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$669c
	dc.w	$8d0f,$fffe			; wait line 141
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$66c8
	dc.w	$8e0f,$fffe			; wait line 142
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$66f4
	dc.w	$8f0f,$fffe			; wait line 143
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6720
	dc.w	$900f,$fffe			; wait line 144
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$674c
	dc.w	$910f,$fffe			; wait line 145
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6778
	dc.w	$920f,$fffe			; wait line 146
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$67a4
	dc.w	$930f,$fffe			; wait line 147
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$67d0
	dc.w	$940f,$fffe			; wait line 148
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$67fc
	dc.w	$950f,$fffe			; wait line 149
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6828
	dc.w	$960f,$fffe			; wait line 150
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6854
	dc.w	$970f,$fffe			; wait line 151
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6880
	dc.w	$980f,$fffe			; wait line 152
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$68ac
	dc.w	$990f,$fffe			; wait line 153
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$68d8
	dc.w	$9a0f,$fffe			; wait line 154
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6904
	dc.w	$9b0f,$fffe			; wait line 155
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6930
	dc.w	$9c0f,$fffe			; wait line 156
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$695c
	dc.w	$9d0f,$fffe			; wait line 157
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6988
	dc.w	$9e0f,$fffe			; wait line 158
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$69b4
	dc.w	$9f0f,$fffe			; wait line 159
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$69e0
	dc.w	$a00f,$fffe			; wait line 160
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6a0c
	dc.w	$a10f,$fffe			; wait line 161
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6a38
	dc.w	$a20f,$fffe			; wait line 162
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6a64
	dc.w	$a30f,$fffe			; wait line 163
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6a90
	dc.w	$a40f,$fffe			; wait line 164
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6abc
	dc.w	$a50f,$fffe			; wait line 165
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6ae8
	dc.w	$a60f,$fffe			; wait line 166
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6b14
	dc.w	$a70f,$fffe			; wait line 167
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6b40
	dc.w	$a80f,$fffe			; wait line 168
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6b6c
	dc.w	$a90f,$fffe			; wait line 169
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6b98
	dc.w	$aa0f,$fffe			; wait line 170
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6bc4
	dc.w	$ab0f,$fffe			; wait line 171
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6bf0
	dc.w	$ac0f,$fffe			; wait line 172
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6c1c
	dc.w	$ad0f,$fffe			; wait line 173
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6c48
	dc.w	$ae0f,$fffe			; wait line 174
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6c74
	dc.w	$af0f,$fffe			; wait line 175
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6ca0
	dc.w	$b00f,$fffe			; wait line 176
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6ccc
	dc.w	$b10f,$fffe			; wait line 177
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6cf8
	dc.w	$b20f,$fffe			; wait line 178
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6d24
	dc.w	$b30f,$fffe			; wait line 179
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6d50
	dc.w	$b40f,$fffe			; wait line 180
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6d7c
	dc.w	$b50f,$fffe			; wait line 181
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6da8
	dc.w	$b60f,$fffe			; wait line 182
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6dd4
	dc.w	$b70f,$fffe			; wait line 183
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6e00
	dc.w	$b80f,$fffe			; wait line 184
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6e2c
	dc.w	$b90f,$fffe			; wait line 185
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6e58
	dc.w	$ba0f,$fffe			; wait line 186
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6e84
	dc.w	$bb0f,$fffe			; wait line 187
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6eb0
	dc.w	$bc0f,$fffe			; wait line 188
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6edc
	dc.w	$bd0f,$fffe			; wait line 189
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6f08
	dc.w	$be0f,$fffe			; wait line 190
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6f34
	dc.w	$bf0f,$fffe			; wait line 191
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6f60
	dc.w	$c00f,$fffe			; wait line 192
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6f8c
	dc.w	$c10f,$fffe			; wait line 193
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6fb8
	dc.w	$c20f,$fffe			; wait line 194
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$6fe4
	dc.w	$c30f,$fffe			; wait line 195
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7010
	dc.w	$c40f,$fffe			; wait line 196
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$703c
	dc.w	$c50f,$fffe			; wait line 197
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7068
	dc.w	$c60f,$fffe			; wait line 198
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7094
	dc.w	$c70f,$fffe			; wait line 199
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$70c0
	dc.w	$c80f,$fffe			; wait line 200
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$70ec
	dc.w	$c90f,$fffe			; wait line 201
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7118
	dc.w	$ca0f,$fffe			; wait line 202
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7144
	dc.w	$cb0f,$fffe			; wait line 203
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7170
	dc.w	$cc0f,$fffe			; wait line 204
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$719c
	dc.w	$cd0f,$fffe			; wait line 205
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$71c8
	dc.w	$ce0f,$fffe			; wait line 206
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$71f4
	dc.w	$cf0f,$fffe			; wait line 207
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7220
	dc.w	$d00f,$fffe			; wait line 208
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$724c
	dc.w	$d10f,$fffe			; wait line 209
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7278
	dc.w	$d20f,$fffe			; wait line 210
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$72a4
	dc.w	$d30f,$fffe			; wait line 211
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$72d0
	dc.w	$d40f,$fffe			; wait line 212
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$72fc
	dc.w	$d50f,$fffe			; wait line 213
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7328
	dc.w	$d60f,$fffe			; wait line 214
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7354
	dc.w	$d70f,$fffe			; wait line 215
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7380
	dc.w	$d80f,$fffe			; wait line 216
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$73ac
	dc.w	$d90f,$fffe			; wait line 217
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$73d8
	dc.w	$da0f,$fffe			; wait line 218
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7404
	dc.w	$db0f,$fffe			; wait line 219
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7430
	dc.w	$dc0f,$fffe			; wait line 220
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$745c
	dc.w	$dd0f,$fffe			; wait line 221
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7488
	dc.w	$de0f,$fffe			; wait line 222
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$74b4
	dc.w	$df0f,$fffe			; wait line 223
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$74e0
	dc.w	COP2LCH,(CL_PresentsLo+6)>>16,COP2LCL,(CL_PresentsLo+6)&$ffff
	dc.w	COPJMP2,$0000
CL_Letters3:
	dc.w	BPL1PTH,$0005
	dc.w	BPL1PTL,$8954
	dc.w	BPL2PTH,$0005
	dc.w	BPL2PTL,$8980
	dc.w	BPL3PTH,$0005
	dc.w	BPL3PTL,$89ac
	dc.w	BPL4PTH,$0005
	dc.w	BPL4PTL,$89d8
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$6f07,$fffe			; wait line 111
	dc.w	BPLCON0,$5200			; 5 bitplanes
	dc.w	$6f0f,$fffe			; wait line 111
	dc.w	BPL5PTH,(SCREEN+44+2*118*44)>>16,BPL5PTL,(SCREEN+44+2*118*44)&$ffff
	dc.w	$700f,$fffe			; wait line 112
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7614
	dc.w	$710f,$fffe			; wait line 113
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7640
	dc.w	$720f,$fffe			; wait line 114
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$766c
	dc.w	$730f,$fffe			; wait line 115
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7698
	dc.w	$740f,$fffe			; wait line 116
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$76c4
	dc.w	$750f,$fffe			; wait line 117
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$76f0
	dc.w	$760f,$fffe			; wait line 118
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$771c
	dc.w	$770f,$fffe			; wait line 119
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7748
	dc.w	$780f,$fffe			; wait line 120
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7774
	dc.w	$790f,$fffe			; wait line 121
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$77a0
	dc.w	$7a0f,$fffe			; wait line 122
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$77cc
	dc.w	$7b0f,$fffe			; wait line 123
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$77f8
	dc.w	$7c0f,$fffe			; wait line 124
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7824
	dc.w	$7d0f,$fffe			; wait line 125
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7850
	dc.w	$7e0f,$fffe			; wait line 126
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$787c
	dc.w	$7f0f,$fffe			; wait line 127
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$78a8
	dc.w	$800f,$fffe			; wait line 128
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$78d4
	dc.w	$810f,$fffe			; wait line 129
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7900
	dc.w	$820f,$fffe			; wait line 130
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$792c
	dc.w	$830f,$fffe			; wait line 131
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7958
	dc.w	$840f,$fffe			; wait line 132
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7984
	dc.w	$850f,$fffe			; wait line 133
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$79b0
	dc.w	$860f,$fffe			; wait line 134
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$79dc
	dc.w	$870f,$fffe			; wait line 135
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7a08
	dc.w	$880f,$fffe			; wait line 136
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7a34
	dc.w	$890f,$fffe			; wait line 137
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7a60
	dc.w	$8a0f,$fffe			; wait line 138
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7a8c
	dc.w	$8b0f,$fffe			; wait line 139
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7ab8
	dc.w	$8c0f,$fffe			; wait line 140
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7ae4
	dc.w	$8d0f,$fffe			; wait line 141
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7b10
	dc.w	$8e0f,$fffe			; wait line 142
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7b3c
	dc.w	$8f0f,$fffe			; wait line 143
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7b68
	dc.w	$900f,$fffe			; wait line 144
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7b94
	dc.w	$910f,$fffe			; wait line 145
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7bc0
	dc.w	$920f,$fffe			; wait line 146
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7bec
	dc.w	$930f,$fffe			; wait line 147
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7c18
	dc.w	$940f,$fffe			; wait line 148
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7c44
	dc.w	$950f,$fffe			; wait line 149
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7c70
	dc.w	$960f,$fffe			; wait line 150
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7c9c
	dc.w	$970f,$fffe			; wait line 151
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7cc8
	dc.w	$980f,$fffe			; wait line 152
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7cf4
	dc.w	$990f,$fffe			; wait line 153
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7d20
	dc.w	$9a0f,$fffe			; wait line 154
	dc.w	BPL5PTH,(SCREEN+$3020)>>16,BPL5PTL,(SCREEN+$3020)&$ffff
	dc.w	$9b0f,$fffe			; wait line 155
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7d78
	dc.w	$9c0f,$fffe			; wait line 156
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7da4
	dc.w	$9d0f,$fffe			; wait line 157
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7dd0
	dc.w	$9e0f,$fffe			; wait line 158
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7dfc
	dc.w	$9f0f,$fffe			; wait line 159
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7e28
	dc.w	$a00f,$fffe			; wait line 160
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7e54
	dc.w	$a10f,$fffe			; wait line 161
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7e80
	dc.w	$a20f,$fffe			; wait line 162
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7eac
	dc.w	$a30f,$fffe			; wait line 163
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7ed8
	dc.w	$a40f,$fffe			; wait line 164
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7f04
	dc.w	$a50f,$fffe			; wait line 165
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7f30
	dc.w	$a60f,$fffe			; wait line 166
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7f5c
	dc.w	$a70f,$fffe			; wait line 167
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7f88
	dc.w	$a80f,$fffe			; wait line 168
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7fb4
	dc.w	$a90f,$fffe			; wait line 169
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$7fe0
	dc.w	$aa0f,$fffe			; wait line 170
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$800c
	dc.w	$ab0f,$fffe			; wait line 171
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8038
	dc.w	$ac0f,$fffe			; wait line 172
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8064
	dc.w	$ad0f,$fffe			; wait line 173
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8090
	dc.w	$ae0f,$fffe			; wait line 174
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$80bc
	dc.w	$af0f,$fffe			; wait line 175
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$80e8
	dc.w	$b00f,$fffe			; wait line 176
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8114
	dc.w	$b10f,$fffe			; wait line 177
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8140
	dc.w	$b20f,$fffe			; wait line 178
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$816c
	dc.w	$b30f,$fffe			; wait line 179
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8198
	dc.w	$b40f,$fffe			; wait line 180
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$81c4
	dc.w	$b50f,$fffe			; wait line 181
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$81f0
	dc.w	$b60f,$fffe			; wait line 182
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$821c
	dc.w	$b70f,$fffe			; wait line 183
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8248
	dc.w	$b80f,$fffe			; wait line 184
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8274
	dc.w	$b90f,$fffe			; wait line 185
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$82a0
	dc.w	$ba0f,$fffe			; wait line 186
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$82cc
	dc.w	$bb0f,$fffe			; wait line 187
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$82f8
	dc.w	$bc0f,$fffe			; wait line 188
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8324
	dc.w	$bd0f,$fffe			; wait line 189
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8350
	dc.w	$be0f,$fffe			; wait line 190
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$837c
	dc.w	$bf0f,$fffe			; wait line 191
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$83a8
	dc.w	$c00f,$fffe			; wait line 192
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$83d4
	dc.w	$c10f,$fffe			; wait line 193
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8400
	dc.w	$c20f,$fffe			; wait line 194
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$842c
	dc.w	$c30f,$fffe			; wait line 195
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8458
	dc.w	$c40f,$fffe			; wait line 196
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8484
	dc.w	$c50f,$fffe			; wait line 197
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$84b0
	dc.w	$c60f,$fffe			; wait line 198
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$84dc
	dc.w	$c70f,$fffe			; wait line 199
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8508
	dc.w	$c80f,$fffe			; wait line 200
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8534
	dc.w	$c90f,$fffe			; wait line 201
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8560
	dc.w	$ca0f,$fffe			; wait line 202
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$858c
	dc.w	$cb0f,$fffe			; wait line 203
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$85b8
	dc.w	$cc0f,$fffe			; wait line 204
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$85e4
	dc.w	$cd0f,$fffe			; wait line 205
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8610
	dc.w	$ce0f,$fffe			; wait line 206
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$863c
	dc.w	$cf0f,$fffe			; wait line 207
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8668
	dc.w	$d00f,$fffe			; wait line 208
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8694
	dc.w	$d10f,$fffe			; wait line 209
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$86c0
	dc.w	$d20f,$fffe			; wait line 210
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$86ec
	dc.w	$d30f,$fffe			; wait line 211
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8718
	dc.w	$d40f,$fffe			; wait line 212
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8744
	dc.w	$d50f,$fffe			; wait line 213
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8770
	dc.w	$d60f,$fffe			; wait line 214
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$879c
	dc.w	$d70f,$fffe			; wait line 215
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$87c8
	dc.w	$d80f,$fffe			; wait line 216
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$87f4
	dc.w	$d90f,$fffe			; wait line 217
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8820
	dc.w	$da0f,$fffe			; wait line 218
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$884c
	dc.w	$db0f,$fffe			; wait line 219
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8878
	dc.w	$dc0f,$fffe			; wait line 220
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$88a4
	dc.w	$dd0f,$fffe			; wait line 221
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$88d0
	dc.w	$de0f,$fffe			; wait line 222
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$88fc
	dc.w	$df0f,$fffe			; wait line 223
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8928
	dc.w	COP2LCH,(CL_PresentsLo+6)>>16,COP2LCL,(CL_PresentsLo+6)&$ffff
	dc.w	COPJMP2,$0000
CL_Letters4:
	dc.w	BPL1PTH,$0005
	dc.w	BPL1PTL,$9d9c
	dc.w	BPL2PTH,$0005
	dc.w	BPL2PTL,$9dc8
	dc.w	BPL3PTH,$0005
	dc.w	BPL3PTL,$9df4
	dc.w	BPL4PTH,$0005
	dc.w	BPL4PTL,$9e20
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$6f07,$fffe			; wait line 111
	dc.w	BPLCON0,$5200			; 5 bitplanes
	dc.w	$6f0f,$fffe			; wait line 111
	dc.w	BPL5PTH,(SCREEN+44+3*118*44)>>16,BPL5PTL,(SCREEN+44+3*118*44)&$ffff
	dc.w	$700f,$fffe			; wait line 112
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8a5c
	dc.w	$710f,$fffe			; wait line 113
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8a88
	dc.w	$720f,$fffe			; wait line 114
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8ab4
	dc.w	$730f,$fffe			; wait line 115
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8ae0
	dc.w	$740f,$fffe			; wait line 116
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8b0c
	dc.w	$750f,$fffe			; wait line 117
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8b38
	dc.w	$760f,$fffe			; wait line 118
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8b64
	dc.w	$770f,$fffe			; wait line 119
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8b90
	dc.w	$780f,$fffe			; wait line 120
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8bbc
	dc.w	$790f,$fffe			; wait line 121
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8be8
	dc.w	$7a0f,$fffe			; wait line 122
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8c14
	dc.w	$7b0f,$fffe			; wait line 123
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8c40
	dc.w	$7c0f,$fffe			; wait line 124
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8c6c
	dc.w	$7d0f,$fffe			; wait line 125
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8c98
	dc.w	$7e0f,$fffe			; wait line 126
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8cc4
	dc.w	$7f0f,$fffe			; wait line 127
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8cf0
	dc.w	$800f,$fffe			; wait line 128
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8d1c
	dc.w	$810f,$fffe			; wait line 129
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8d48
	dc.w	$820f,$fffe			; wait line 130
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8d74
	dc.w	$830f,$fffe			; wait line 131
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8da0
	dc.w	$840f,$fffe			; wait line 132
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8dcc
	dc.w	$850f,$fffe			; wait line 133
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8df8
	dc.w	$860f,$fffe			; wait line 134
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8e24
	dc.w	$870f,$fffe			; wait line 135
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8e50
	dc.w	$880f,$fffe			; wait line 136
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8e7c
	dc.w	$890f,$fffe			; wait line 137
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8ea8
	dc.w	$8a0f,$fffe			; wait line 138
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8ed4
	dc.w	$8b0f,$fffe			; wait line 139
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8f00
	dc.w	$8c0f,$fffe			; wait line 140
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8f2c
	dc.w	$8d0f,$fffe			; wait line 141
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8f58
	dc.w	$8e0f,$fffe			; wait line 142
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8f84
	dc.w	$8f0f,$fffe			; wait line 143
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8fb0
	dc.w	$900f,$fffe			; wait line 144
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$8fdc
	dc.w	$910f,$fffe			; wait line 145
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9008
	dc.w	$920f,$fffe			; wait line 146
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9034
	dc.w	$930f,$fffe			; wait line 147
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9060
	dc.w	$940f,$fffe			; wait line 148
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$908c
	dc.w	$950f,$fffe			; wait line 149
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$90b8
	dc.w	$960f,$fffe			; wait line 150
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$90e4
	dc.w	$970f,$fffe			; wait line 151
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9110
	dc.w	$980f,$fffe			; wait line 152
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$913c
	dc.w	$990f,$fffe			; wait line 153
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9168
	dc.w	$9a0f,$fffe			; wait line 154
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9194
	dc.w	$9b0f,$fffe			; wait line 155
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$91c0
	dc.w	$9c0f,$fffe			; wait line 156
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$91ec
	dc.w	$9d0f,$fffe			; wait line 157
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9218
	dc.w	$9e0f,$fffe			; wait line 158
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9244
	dc.w	$9f0f,$fffe			; wait line 159
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9270
	dc.w	$a00f,$fffe			; wait line 160
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$929c
	dc.w	$a10f,$fffe			; wait line 161
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$92c8
	dc.w	$a20f,$fffe			; wait line 162
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$92f4
	dc.w	$a30f,$fffe			; wait line 163
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9320
	dc.w	$a40f,$fffe			; wait line 164
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$934c
	dc.w	$a50f,$fffe			; wait line 165
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9378
	dc.w	$a60f,$fffe			; wait line 166
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$93a4
	dc.w	$a70f,$fffe			; wait line 167
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$93d0
	dc.w	$a80f,$fffe			; wait line 168
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$93fc
	dc.w	$a90f,$fffe			; wait line 169
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9428
	dc.w	$aa0f,$fffe			; wait line 170
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9454
	dc.w	$ab0f,$fffe			; wait line 171
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9480
	dc.w	$ac0f,$fffe			; wait line 172
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$94ac
	dc.w	$ad0f,$fffe			; wait line 173
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$94d8
	dc.w	$ae0f,$fffe			; wait line 174
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9504
	dc.w	$af0f,$fffe			; wait line 175
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9530
	dc.w	$b00f,$fffe			; wait line 176
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$955c
	dc.w	$b10f,$fffe			; wait line 177
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9588
	dc.w	$b20f,$fffe			; wait line 178
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$95b4
	dc.w	$b30f,$fffe			; wait line 179
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$95e0
	dc.w	$b40f,$fffe			; wait line 180
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$960c
	dc.w	$b50f,$fffe			; wait line 181
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9638
	dc.w	$b60f,$fffe			; wait line 182
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9664
	dc.w	$b70f,$fffe			; wait line 183
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9690
	dc.w	$b80f,$fffe			; wait line 184
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$96bc
	dc.w	$b90f,$fffe			; wait line 185
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$96e8
	dc.w	$ba0f,$fffe			; wait line 186
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9714
	dc.w	$bb0f,$fffe			; wait line 187
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9740
	dc.w	$bc0f,$fffe			; wait line 188
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$976c
	dc.w	$bd0f,$fffe			; wait line 189
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9798
	dc.w	$be0f,$fffe			; wait line 190
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$97c4
	dc.w	$bf0f,$fffe			; wait line 191
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$97f0
	dc.w	$c00f,$fffe			; wait line 192
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$981c
	dc.w	$c10f,$fffe			; wait line 193
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9848
	dc.w	$c20f,$fffe			; wait line 194
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9874
	dc.w	$c30f,$fffe			; wait line 195
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$98a0
	dc.w	$c40f,$fffe			; wait line 196
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$98cc
	dc.w	$c50f,$fffe			; wait line 197
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$98f8
	dc.w	$c60f,$fffe			; wait line 198
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9924
	dc.w	$c70f,$fffe			; wait line 199
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9950
	dc.w	$c80f,$fffe			; wait line 200
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$997c
	dc.w	$c90f,$fffe			; wait line 201
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$99a8
	dc.w	$ca0f,$fffe			; wait line 202
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$99d4
	dc.w	$cb0f,$fffe			; wait line 203
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9a00
	dc.w	$cc0f,$fffe			; wait line 204
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9a2c
	dc.w	$cd0f,$fffe			; wait line 205
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9a58
	dc.w	$ce0f,$fffe			; wait line 206
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9a84
	dc.w	$cf0f,$fffe			; wait line 207
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9ab0
	dc.w	$d00f,$fffe			; wait line 208
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9adc
	dc.w	$d10f,$fffe			; wait line 209
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9b08
	dc.w	$d20f,$fffe			; wait line 210
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9b34
	dc.w	$d30f,$fffe			; wait line 211
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9b60
	dc.w	$d40f,$fffe			; wait line 212
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9b8c
	dc.w	$d50f,$fffe			; wait line 213
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9bb8
	dc.w	$d60f,$fffe			; wait line 214
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9be4
	dc.w	$d70f,$fffe			; wait line 215
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9c10
	dc.w	$d80f,$fffe			; wait line 216
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9c3c
	dc.w	$d90f,$fffe			; wait line 217
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9c68
	dc.w	$da0f,$fffe			; wait line 218
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9c94
	dc.w	$db0f,$fffe			; wait line 219
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9cc0
	dc.w	$dc0f,$fffe			; wait line 220
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9cec
	dc.w	$dd0f,$fffe			; wait line 221
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9d18
	dc.w	$de0f,$fffe			; wait line 222
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9d44
	dc.w	$df0f,$fffe			; wait line 223
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$9d70
	dc.w	COP2LCH,(CL_PresentsLo+6)>>16,COP2LCL,(CL_PresentsLo+6)&$ffff
	dc.w	COPJMP2,$0000

*----------------------------------------------------------------------------
* The wall of blocks: the same line 16 times, then on to the next one.
*----------------------------------------------------------------------------
CL_Blocks:
	dc.w	DIWSTRT,$1c71
	dc.w	DIWSTOP,$34d1
	dc.w	DDFSTRT,$0030
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	BPLCON0,$4200			; 4 bitplanes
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
	dc.w	BPL1PTH,SCREEN>>16,BPL1PTL,SCREEN&$ffff
	dc.w	BPL2PTH,(SCREEN+44)>>16,BPL2PTL,(SCREEN+44)&$ffff
	dc.w	BPL3PTH,$0005
	dc.w	BPL3PTL,$4d84
	dc.w	BPL4PTH,$0005
	dc.w	BPL4PTL,$4db0
	dc.w	$1b0f,$fffe			; wait line 27
	dc.w	$01fe
CL_BlockColours:
	dc.w	$0203
	dc.w	COLOR01,$0203
	dc.w	COLOR02,$0203
	dc.w	COLOR03,$0203
	dc.w	COLOR04,$0203
	dc.w	COLOR05,$0203
	dc.w	COLOR06,$0203
	dc.w	COLOR07,$0203
	dc.w	COLOR08,$0203
	dc.w	COLOR09,$0203
	dc.w	COLOR10,$0203
	dc.w	COLOR11,$0203
	dc.w	COLOR12,$0203
	dc.w	COLOR13,$0203
	dc.w	COLOR14,$0203
	dc.w	COLOR15,$0203
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00
CL_BlockBack:
	dc.w	$0203
	dc.w	$270f,$fffe			; wait line 39
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$280f,$fffe			; wait line 40
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$370f,$fffe			; wait line 55
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$380f,$fffe			; wait line 56
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$470f,$fffe			; wait line 71
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$480f,$fffe			; wait line 72
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$570f,$fffe			; wait line 87
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$580f,$fffe			; wait line 88
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$670f,$fffe			; wait line 103
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$680f,$fffe			; wait line 104
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$770f,$fffe			; wait line 119
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$780f,$fffe			; wait line 120
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$870f,$fffe			; wait line 135
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$880f,$fffe			; wait line 136
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$970f,$fffe			; wait line 151
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$980f,$fffe			; wait line 152
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$a70f,$fffe			; wait line 167
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$a80f,$fffe			; wait line 168
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$b70f,$fffe			; wait line 183
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$b80f,$fffe			; wait line 184
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$c70f,$fffe			; wait line 199
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$c80f,$fffe			; wait line 200
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$d70f,$fffe			; wait line 215
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$d80f,$fffe			; wait line 216
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$e70f,$fffe			; wait line 231
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$e80f,$fffe			; wait line 232
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$f70f,$fffe			; wait line 247
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$f80f,$fffe			; wait line 248
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$070f,$fffe			; wait line 7
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$080f,$fffe			; wait line 8
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$170f,$fffe			; wait line 23
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$180f,$fffe			; wait line 24
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$270f,$fffe			; wait line 39
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
	dc.w	$280f,$fffe			; wait line 40
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list
CL_Blinds:
	dc.w	DIWSTRT,$1c71
	dc.w	DIWSTOP,$34d1
	dc.w	DDFSTRT,$0030
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	BPLCON0,$5200			; 5 bitplanes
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
	dc.w	COLOR01,$0504
	dc.w	COLOR02,$0504
	dc.w	COLOR03,$0615
	dc.w	COLOR04,$0726
	dc.w	COLOR05,$0837
	dc.w	COLOR06,$0948
	dc.w	COLOR07,$0958
	dc.w	COLOR08,$0a69
	dc.w	COLOR09,$0b7a
	dc.w	COLOR10,$0c8b
	dc.w	COLOR11,$0dac
	dc.w	COLOR12,$0dbd
	dc.w	COLOR13,$0ede
	dc.w	COLOR14,$0fff
	dc.w	COLOR15,$0fff
	dc.w	COLOR16,$0fff
	dc.w	$1b0f,$fffe			; wait line 27
CL_BlindPtrs:
	dc.w	BPL1PTH,$0005
	dc.w	BPL1PTL,$65a4
	dc.w	BPL2PTH,$0005
	dc.w	BPL2PTL,$6638
	dc.w	BPL3PTH,$0005
	dc.w	BPL3PTL,$66cc
	dc.w	BPL4PTH,$0005
	dc.w	BPL4PTL,$6760
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$67f4
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0403
	dc.w	$ffdf,$fffe			; wait line 255
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list

*----------------------------------------------------------------------------
* RINK A DINK.
*----------------------------------------------------------------------------
CL_Names:
	dc.w	DIWSTRT,$1c91
	dc.w	DIWSTOP,$34c1
	dc.w	DDFSTRT,$0038
	dc.w	DDFSTOP,$00c8
	dc.w	BPL1MOD,$0072
	dc.w	BPL2MOD,$0072
	dc.w	BPLCON0,$4200			; 4 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0024
	dc.w	COLOR00,$0000
	dc.w	SPR0PTH,SpritesA>>16,SPR0PTL,SpritesA&$ffff
	dc.w	SPR1PTH,(SpritesA+264)>>16,SPR1PTL,(SpritesA+264)&$ffff
	dc.w	SPR2PTH,(SpritesA+528)>>16,SPR2PTL,(SpritesA+528)&$ffff
	dc.w	SPR3PTH,(SpritesA+792)>>16,SPR3PTL,(SpritesA+792)&$ffff
	dc.w	SPR4PTH,(SpritesA+1056)>>16,SPR4PTL,(SpritesA+1056)&$ffff
	dc.w	SPR5PTH,(SpritesA+1320)>>16,SPR5PTL,(SpritesA+1320)&$ffff
	dc.w	SPR6PTH,(SpritesA+1584)>>16,SPR6PTL,(SpritesA+1584)&$ffff
	dc.w	SPR7PTH,(SpritesA+1848)>>16,SPR7PTL,(SpritesA+1848)&$ffff
	dc.w	COLOR16,$0000
	dc.w	$1a0f,$fffe			; wait line 26
	dc.w	$0102
	dc.b	$00
CL_RinkScroll:
	dc.b	$00
CL_RinkPtrs:
	dc.w	BPL1PTH,(BorderBottom+2968)>>16,BPL1PTL,(BorderBottom+2968)&$ffff
	dc.w	BPL2PTH,(RinkGfx+36)>>16,BPL2PTL,(RinkGfx+36)&$ffff
	dc.w	BPL3PTH,(RinkGfx+74)>>16,BPL3PTL,(RinkGfx+74)&$ffff
	dc.w	BPL4PTH,(RinkGfx+112)>>16,BPL4PTL,(RinkGfx+112)&$ffff
	dc.w	COLOR01
CL_RinkColours:
	dc.w	$0403
	dc.w	COLOR02,$0403
	dc.w	COLOR03,$0403
	dc.w	COLOR04,$0403
	dc.w	COLOR05,$0403
	dc.w	COLOR06,$0403
	dc.w	COLOR07,$0403
	dc.w	COLOR08,$0403
	dc.w	COLOR09,$0403
	dc.w	COLOR10,$0403
	dc.w	COLOR11,$0403
	dc.w	COLOR12,$0403
	dc.w	COLOR13,$0403
	dc.w	COLOR14,$0403
	dc.w	COLOR15,$0403
	dc.w	COLOR17
CL_AColours:
	dc.w	$0403
	dc.w	COLOR18,$0403
	dc.w	COLOR19,$0403
	dc.w	COLOR20,$0403
	dc.w	COLOR21,$0403
	dc.w	COLOR22,$0403
	dc.w	COLOR23,$0403
	dc.w	COLOR24,$0403
	dc.w	COLOR25,$0403
	dc.w	COLOR26,$0403
	dc.w	COLOR27,$0403
	dc.w	COLOR28,$0403
	dc.w	COLOR29,$0403
	dc.w	COLOR30,$0403
	dc.w	COLOR31,$0403
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00
CL_NamesBack:
	dc.w	$0403
	dc.w	$a80f,$fffe			; wait line 168
	dc.w	$0102
	dc.b	$00
CL_DinkScroll:
	dc.b	$00
CL_DinkPtrs:
	dc.w	BPL1PTH,(RinkGfx+32526)>>16,BPL1PTL,(RinkGfx+32526)&$ffff
	dc.w	BPL2PTH,(DinkGfx+36)>>16,BPL2PTL,(DinkGfx+36)&$ffff
	dc.w	BPL3PTH,(DinkGfx+74)>>16,BPL3PTL,(DinkGfx+74)&$ffff
	dc.w	BPL4PTH,(DinkGfx+112)>>16,BPL4PTL,(DinkGfx+112)&$ffff
	dc.w	COLOR01
CL_DinkColours:
	dc.w	$0403
	dc.w	COLOR02,$0403
	dc.w	COLOR03,$0403
	dc.w	COLOR04,$0403
	dc.w	COLOR05,$0403
	dc.w	COLOR06,$0403
	dc.w	COLOR07,$0403
	dc.w	COLOR08,$0403
	dc.w	COLOR09,$0403
	dc.w	COLOR10,$0403
	dc.w	COLOR11,$0403
	dc.w	COLOR12,$0403
	dc.w	COLOR13,$0403
	dc.w	COLOR14,$0403
	dc.w	COLOR15,$0403
	dc.w	$ffdf,$fffe			; wait line 255
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list
	dc.w	$ff00,$0000,$0000,$0000,$0000,$0000,$ffff,$ffff
	dc.w	$ffff,$ffff,$0000,$0000,$0000,$0000,$0000,$00ff
LogoMask:					; random shapes: 32 lines of 40 bytes
	ds.w	639
LogoMaskEnd:
	dc.w	0

*----------------------------------------------------------------------------
* The LEMON. logo: 100 lines.
*----------------------------------------------------------------------------
CL_Logo:
	dc.w	DIWSTRT
CL_LogoTop:
	dc.w	$8881
	dc.w	DIWSTOP
CL_LogoBottom:
	dc.w	$08c1
	dc.w	DDFSTRT,$0038
	dc.w	DDFSTOP,$00d0
	dc.w	BPL1MOD,$0000
	dc.w	BPL2MOD,$0000
	dc.w	BPLCON0,$5200			; 5 bitplanes
	dc.w	BPLCON1,$0088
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
	dc.w	COLOR16,$0000
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0000
	dc.w	BPL1PTH,LOGO>>16,BPL1PTL,LOGO&$ffff
	dc.w	BPL2PTH,LOGO2>>16,BPL2PTL,LOGO2&$ffff
	dc.w	BPL3PTH,LOGO3>>16,BPL3PTL,LOGO3&$ffff
	dc.w	BPL4PTH,LOGO4>>16,BPL4PTL,LOGO4&$ffff
	dc.w	BPL5PTH,LogoMask>>16,BPL5PTL,LogoMask&$ffff
	dc.w	$600f,$fffe			; wait line 96
	dc.w	COLOR01
CL_LogoColours1:
	dc.w	$0000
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
	dc.w	COLOR17
CL_LogoColours2:
	dc.w	$0000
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
	dc.w	$67e1,$fffe			; wait line 103
	dc.w	BPL5PTH,LogoMask>>16,BPL5PTL,LogoMask&$ffff
	dc.w	$68e1,$fffe			; wait line 104
	dc.w	BPL5PTH,(LogoMask+40)>>16,BPL5PTL,(LogoMask+40)&$ffff
	dc.w	$69e1,$fffe			; wait line 105
	dc.w	BPL5PTH,(LogoMask+80)>>16,BPL5PTL,(LogoMask+80)&$ffff
	dc.w	$6ae1,$fffe			; wait line 106
	dc.w	BPL5PTH,(LogoMask+120)>>16,BPL5PTL,(LogoMask+120)&$ffff
	dc.w	$6be1,$fffe			; wait line 107
	dc.w	BPL5PTH,(LogoMask+160)>>16,BPL5PTL,(LogoMask+160)&$ffff
	dc.w	$6ce1,$fffe			; wait line 108
	dc.w	BPL5PTH,(LogoMask+200)>>16,BPL5PTL,(LogoMask+200)&$ffff
	dc.w	$6de1,$fffe			; wait line 109
	dc.w	BPL5PTH,(LogoMask+240)>>16,BPL5PTL,(LogoMask+240)&$ffff
	dc.w	$6ee1,$fffe			; wait line 110
	dc.w	BPL5PTH,(LogoMask+280)>>16,BPL5PTL,(LogoMask+280)&$ffff
	dc.w	$6fe1,$fffe			; wait line 111
	dc.w	BPL5PTH,(LogoMask+320)>>16,BPL5PTL,(LogoMask+320)&$ffff
	dc.w	$70e1,$fffe			; wait line 112
	dc.w	BPL5PTH,(LogoMask+360)>>16,BPL5PTL,(LogoMask+360)&$ffff
	dc.w	$71e1,$fffe			; wait line 113
	dc.w	BPL5PTH,(LogoMask+400)>>16,BPL5PTL,(LogoMask+400)&$ffff
	dc.w	$72e1,$fffe			; wait line 114
	dc.w	BPL5PTH,(LogoMask+440)>>16,BPL5PTL,(LogoMask+440)&$ffff
	dc.w	$73e1,$fffe			; wait line 115
	dc.w	BPL5PTH,(LogoMask+480)>>16,BPL5PTL,(LogoMask+480)&$ffff
	dc.w	$74e1,$fffe			; wait line 116
	dc.w	BPL5PTH,(LogoMask+520)>>16,BPL5PTL,(LogoMask+520)&$ffff
	dc.w	$75e1,$fffe			; wait line 117
	dc.w	BPL5PTH,(LogoMask+560)>>16,BPL5PTL,(LogoMask+560)&$ffff
	dc.w	$76e1,$fffe			; wait line 118
	dc.w	BPL5PTH,(LogoMask+600)>>16,BPL5PTL,(LogoMask+600)&$ffff
	dc.w	$77e1,$fffe			; wait line 119
	dc.w	BPL5PTH,(LogoMask+640)>>16,BPL5PTL,(LogoMask+640)&$ffff
	dc.w	$78e1,$fffe			; wait line 120
	dc.w	BPL5PTH,(LogoMask+680)>>16,BPL5PTL,(LogoMask+680)&$ffff
	dc.w	$79e1,$fffe			; wait line 121
	dc.w	BPL5PTH,(LogoMask+720)>>16,BPL5PTL,(LogoMask+720)&$ffff
	dc.w	$7ae1,$fffe			; wait line 122
	dc.w	BPL5PTH,(LogoMask+760)>>16,BPL5PTL,(LogoMask+760)&$ffff
	dc.w	$7be1,$fffe			; wait line 123
	dc.w	BPL5PTH,(LogoMask+800)>>16,BPL5PTL,(LogoMask+800)&$ffff
	dc.w	$7ce1,$fffe			; wait line 124
	dc.w	BPL5PTH,(LogoMask+840)>>16,BPL5PTL,(LogoMask+840)&$ffff
	dc.w	$7de1,$fffe			; wait line 125
	dc.w	BPL5PTH,(LogoMask+880)>>16,BPL5PTL,(LogoMask+880)&$ffff
	dc.w	$7ee1,$fffe			; wait line 126
	dc.w	BPL5PTH,(LogoMask+920)>>16,BPL5PTL,(LogoMask+920)&$ffff
	dc.w	$7fe1,$fffe			; wait line 127
	dc.w	BPL5PTH,(LogoMask+960)>>16,BPL5PTL,(LogoMask+960)&$ffff
	dc.w	$80e1,$fffe			; wait line 128
	dc.w	BPL5PTH,(LogoMask+1000)>>16,BPL5PTL,(LogoMask+1000)&$ffff
	dc.w	$81e1,$fffe			; wait line 129
	dc.w	BPL5PTH,(LogoMask+1040)>>16,BPL5PTL,(LogoMask+1040)&$ffff
	dc.w	$82e1,$fffe			; wait line 130
	dc.w	BPL5PTH,(LogoMask+1080)>>16,BPL5PTL,(LogoMask+1080)&$ffff
	dc.w	$83e1,$fffe			; wait line 131
	dc.w	BPL5PTH,(LogoMask+1120)>>16,BPL5PTL,(LogoMask+1120)&$ffff
	dc.w	$84e1,$fffe			; wait line 132
	dc.w	BPL5PTH,(LogoMask+1160)>>16,BPL5PTL,(LogoMask+1160)&$ffff
	dc.w	$85e1,$fffe			; wait line 133
	dc.w	BPL5PTH,(LogoMask+1200)>>16,BPL5PTL,(LogoMask+1200)&$ffff
	dc.w	$86e1,$fffe			; wait line 134
	dc.w	BPL5PTH,(LogoMask+1240)>>16,BPL5PTL,(LogoMask+1240)&$ffff
	dc.w	$87e1,$fffe			; wait line 135
	dc.w	BPL5PTH,LogoMask>>16,BPL5PTL,LogoMask&$ffff
	dc.w	$88e1,$fffe			; wait line 136
	dc.w	BPL5PTH,(LogoMask+40)>>16,BPL5PTL,(LogoMask+40)&$ffff
	dc.w	$89e1,$fffe			; wait line 137
	dc.w	BPL5PTH,(LogoMask+80)>>16,BPL5PTL,(LogoMask+80)&$ffff
	dc.w	$8ae1,$fffe			; wait line 138
	dc.w	BPL5PTH,(LogoMask+120)>>16,BPL5PTL,(LogoMask+120)&$ffff
	dc.w	$8be1,$fffe			; wait line 139
	dc.w	BPL5PTH,(LogoMask+160)>>16,BPL5PTL,(LogoMask+160)&$ffff
	dc.w	$8ce1,$fffe			; wait line 140
	dc.w	BPL5PTH,(LogoMask+200)>>16,BPL5PTL,(LogoMask+200)&$ffff
	dc.w	$8de1,$fffe			; wait line 141
	dc.w	BPL5PTH,(LogoMask+240)>>16,BPL5PTL,(LogoMask+240)&$ffff
	dc.w	$8ee1,$fffe			; wait line 142
	dc.w	BPL5PTH,(LogoMask+280)>>16,BPL5PTL,(LogoMask+280)&$ffff
	dc.w	$8fe1,$fffe			; wait line 143
	dc.w	BPL5PTH,(LogoMask+320)>>16,BPL5PTL,(LogoMask+320)&$ffff
	dc.w	$90e1,$fffe			; wait line 144
	dc.w	BPL5PTH,(LogoMask+360)>>16,BPL5PTL,(LogoMask+360)&$ffff
	dc.w	$91e1,$fffe			; wait line 145
	dc.w	BPL5PTH,(LogoMask+400)>>16,BPL5PTL,(LogoMask+400)&$ffff
	dc.w	$92e1,$fffe			; wait line 146
	dc.w	BPL5PTH,(LogoMask+440)>>16,BPL5PTL,(LogoMask+440)&$ffff
	dc.w	$93e1,$fffe			; wait line 147
	dc.w	BPL5PTH,(LogoMask+480)>>16,BPL5PTL,(LogoMask+480)&$ffff
	dc.w	$94e1,$fffe			; wait line 148
	dc.w	BPL5PTH,(LogoMask+520)>>16,BPL5PTL,(LogoMask+520)&$ffff
	dc.w	$95e1,$fffe			; wait line 149
	dc.w	BPL5PTH,(LogoMask+560)>>16,BPL5PTL,(LogoMask+560)&$ffff
	dc.w	$96e1,$fffe			; wait line 150
	dc.w	BPL5PTH,(LogoMask+600)>>16,BPL5PTL,(LogoMask+600)&$ffff
	dc.w	$97e1,$fffe			; wait line 151
	dc.w	BPL5PTH,(LogoMask+640)>>16,BPL5PTL,(LogoMask+640)&$ffff
	dc.w	$98e1,$fffe			; wait line 152
	dc.w	BPL5PTH,(LogoMask+680)>>16,BPL5PTL,(LogoMask+680)&$ffff
	dc.w	$99e1,$fffe			; wait line 153
	dc.w	BPL5PTH,(LogoMask+720)>>16,BPL5PTL,(LogoMask+720)&$ffff
	dc.w	$9ae1,$fffe			; wait line 154
	dc.w	BPL5PTH,(LogoMask+760)>>16,BPL5PTL,(LogoMask+760)&$ffff
	dc.w	$9be1,$fffe			; wait line 155
	dc.w	BPL5PTH,(LogoMask+800)>>16,BPL5PTL,(LogoMask+800)&$ffff
	dc.w	$9ce1,$fffe			; wait line 156
	dc.w	BPL5PTH,(LogoMask+840)>>16,BPL5PTL,(LogoMask+840)&$ffff
	dc.w	$9de1,$fffe			; wait line 157
	dc.w	BPL5PTH,(LogoMask+880)>>16,BPL5PTL,(LogoMask+880)&$ffff
	dc.w	$9ee1,$fffe			; wait line 158
	dc.w	BPL5PTH,(LogoMask+920)>>16,BPL5PTL,(LogoMask+920)&$ffff
	dc.w	$9fe1,$fffe			; wait line 159
	dc.w	BPL5PTH,(LogoMask+960)>>16,BPL5PTL,(LogoMask+960)&$ffff
	dc.w	$a0e1,$fffe			; wait line 160
	dc.w	BPL5PTH,(LogoMask+1000)>>16,BPL5PTL,(LogoMask+1000)&$ffff
	dc.w	$a1e1,$fffe			; wait line 161
	dc.w	BPL5PTH,(LogoMask+1040)>>16,BPL5PTL,(LogoMask+1040)&$ffff
	dc.w	$a2e1,$fffe			; wait line 162
	dc.w	BPL5PTH,(LogoMask+1080)>>16,BPL5PTL,(LogoMask+1080)&$ffff
	dc.w	$a3e1,$fffe			; wait line 163
	dc.w	BPL5PTH,(LogoMask+1120)>>16,BPL5PTL,(LogoMask+1120)&$ffff
	dc.w	$a4e1,$fffe			; wait line 164
	dc.w	BPL5PTH,(LogoMask+1160)>>16,BPL5PTL,(LogoMask+1160)&$ffff
	dc.w	$a5e1,$fffe			; wait line 165
	dc.w	BPL5PTH,(LogoMask+1200)>>16,BPL5PTL,(LogoMask+1200)&$ffff
	dc.w	$a6e1,$fffe			; wait line 166
	dc.w	BPL5PTH,(LogoMask+1240)>>16,BPL5PTL,(LogoMask+1240)&$ffff
	dc.w	$a7e1,$fffe			; wait line 167
	dc.w	BPL5PTH,LogoMask>>16,BPL5PTL,LogoMask&$ffff
	dc.w	$a8e1,$fffe			; wait line 168
	dc.w	BPL5PTH,(LogoMask+40)>>16,BPL5PTL,(LogoMask+40)&$ffff
	dc.w	$a9e1,$fffe			; wait line 169
	dc.w	BPL5PTH,(LogoMask+80)>>16,BPL5PTL,(LogoMask+80)&$ffff
	dc.w	$aae1,$fffe			; wait line 170
	dc.w	BPL5PTH,(LogoMask+120)>>16,BPL5PTL,(LogoMask+120)&$ffff
	dc.w	$abe1,$fffe			; wait line 171
	dc.w	BPL5PTH,(LogoMask+160)>>16,BPL5PTL,(LogoMask+160)&$ffff
	dc.w	$ace1,$fffe			; wait line 172
	dc.w	BPL5PTH,(LogoMask+200)>>16,BPL5PTL,(LogoMask+200)&$ffff
	dc.w	$ade1,$fffe			; wait line 173
	dc.w	BPL5PTH,(LogoMask+240)>>16,BPL5PTL,(LogoMask+240)&$ffff
	dc.w	$aee1,$fffe			; wait line 174
	dc.w	BPL5PTH,(LogoMask+280)>>16,BPL5PTL,(LogoMask+280)&$ffff
	dc.w	$afe1,$fffe			; wait line 175
	dc.w	BPL5PTH,(LogoMask+320)>>16,BPL5PTL,(LogoMask+320)&$ffff
	dc.w	$b0e1,$fffe			; wait line 176
	dc.w	BPL5PTH,(LogoMask+360)>>16,BPL5PTL,(LogoMask+360)&$ffff
	dc.w	$b1e1,$fffe			; wait line 177
	dc.w	BPL5PTH,(LogoMask+400)>>16,BPL5PTL,(LogoMask+400)&$ffff
	dc.w	$b2e1,$fffe			; wait line 178
	dc.w	BPL5PTH,(LogoMask+440)>>16,BPL5PTL,(LogoMask+440)&$ffff
	dc.w	$b3e1,$fffe			; wait line 179
	dc.w	BPL5PTH,(LogoMask+480)>>16,BPL5PTL,(LogoMask+480)&$ffff
	dc.w	$b4e1,$fffe			; wait line 180
	dc.w	BPL5PTH,(LogoMask+520)>>16,BPL5PTL,(LogoMask+520)&$ffff
	dc.w	$b5e1,$fffe			; wait line 181
	dc.w	BPL5PTH,(LogoMask+560)>>16,BPL5PTL,(LogoMask+560)&$ffff
	dc.w	$b6e1,$fffe			; wait line 182
	dc.w	BPL5PTH,(LogoMask+600)>>16,BPL5PTL,(LogoMask+600)&$ffff
	dc.w	$b7e1,$fffe			; wait line 183
	dc.w	BPL5PTH,(LogoMask+640)>>16,BPL5PTL,(LogoMask+640)&$ffff
	dc.w	$b8e1,$fffe			; wait line 184
	dc.w	BPL5PTH,(LogoMask+680)>>16,BPL5PTL,(LogoMask+680)&$ffff
	dc.w	$b9e1,$fffe			; wait line 185
	dc.w	BPL5PTH,(LogoMask+720)>>16,BPL5PTL,(LogoMask+720)&$ffff
	dc.w	$bae1,$fffe			; wait line 186
	dc.w	BPL5PTH,(LogoMask+760)>>16,BPL5PTL,(LogoMask+760)&$ffff
	dc.w	$bbe1,$fffe			; wait line 187
	dc.w	BPL5PTH,(LogoMask+800)>>16,BPL5PTL,(LogoMask+800)&$ffff
	dc.w	$bce1,$fffe			; wait line 188
	dc.w	BPL5PTH,(LogoMask+840)>>16,BPL5PTL,(LogoMask+840)&$ffff
	dc.w	$bde1,$fffe			; wait line 189
	dc.w	BPL5PTH,(LogoMask+880)>>16,BPL5PTL,(LogoMask+880)&$ffff
	dc.w	$bee1,$fffe			; wait line 190
	dc.w	BPL5PTH,(LogoMask+920)>>16,BPL5PTL,(LogoMask+920)&$ffff
	dc.w	$bfe1,$fffe			; wait line 191
	dc.w	BPL5PTH,(LogoMask+960)>>16,BPL5PTL,(LogoMask+960)&$ffff
	dc.w	$c0e1,$fffe			; wait line 192
	dc.w	BPL5PTH,(LogoMask+1000)>>16,BPL5PTL,(LogoMask+1000)&$ffff
	dc.w	$c1e1,$fffe			; wait line 193
	dc.w	BPL5PTH,(LogoMask+1040)>>16,BPL5PTL,(LogoMask+1040)&$ffff
	dc.w	$c2e1,$fffe			; wait line 194
	dc.w	BPL5PTH,(LogoMask+1080)>>16,BPL5PTL,(LogoMask+1080)&$ffff
	dc.w	$c3e1,$fffe			; wait line 195
	dc.w	BPL5PTH,(LogoMask+1120)>>16,BPL5PTL,(LogoMask+1120)&$ffff
	dc.w	$c4e1,$fffe			; wait line 196
	dc.w	BPL5PTH,(LogoMask+1160)>>16,BPL5PTL,(LogoMask+1160)&$ffff
	dc.w	$c5e1,$fffe			; wait line 197
	dc.w	BPL5PTH,(LogoMask+1200)>>16,BPL5PTL,(LogoMask+1200)&$ffff
	dc.w	$c6e1,$fffe			; wait line 198
	dc.w	BPL5PTH,(LogoMask+1240)>>16,BPL5PTL,(LogoMask+1240)&$ffff
	dc.w	$c7e1,$fffe			; wait line 199
	dc.w	BPL5PTH,LogoMask>>16,BPL5PTL,LogoMask&$ffff
	dc.w	$c8e1,$fffe			; wait line 200
	dc.w	BPL5PTH,(LogoMask+40)>>16,BPL5PTL,(LogoMask+40)&$ffff
	dc.w	$c9e1,$fffe			; wait line 201
	dc.w	BPL5PTH,(LogoMask+80)>>16,BPL5PTL,(LogoMask+80)&$ffff
	dc.w	$cae1,$fffe			; wait line 202
	dc.w	BPL5PTH,(LogoMask+120)>>16,BPL5PTL,(LogoMask+120)&$ffff
	dc.w	$cbe1,$fffe			; wait line 203
	dc.w	BPL5PTH,(LogoMask+160)>>16,BPL5PTL,(LogoMask+160)&$ffff
	dc.w	$cce1,$fffe			; wait line 204
	dc.w	BPL5PTH,(LogoMask+200)>>16,BPL5PTL,(LogoMask+200)&$ffff
	dc.w	$cde1,$fffe			; wait line 205
	dc.w	BPL5PTH,(LogoMask+240)>>16,BPL5PTL,(LogoMask+240)&$ffff
	dc.w	$cee1,$fffe			; wait line 206
	dc.w	BPL5PTH,(LogoMask+280)>>16,BPL5PTL,(LogoMask+280)&$ffff
	dc.w	$cfe1,$fffe			; wait line 207
	dc.w	BPL5PTH,(LogoMask+320)>>16,BPL5PTL,(LogoMask+320)&$ffff
	dc.w	$d0e1,$fffe			; wait line 208
	dc.w	BPL5PTH,(LogoMask+360)>>16,BPL5PTL,(LogoMask+360)&$ffff
	dc.w	$d1e1,$fffe			; wait line 209
	dc.w	BPL5PTH,(LogoMask+400)>>16,BPL5PTL,(LogoMask+400)&$ffff
	dc.w	$d2e1,$fffe			; wait line 210
	dc.w	BPL5PTH,(LogoMask+440)>>16,BPL5PTL,(LogoMask+440)&$ffff
	dc.w	$d3e1,$fffe			; wait line 211
	dc.w	BPL5PTH,(LogoMask+480)>>16,BPL5PTL,(LogoMask+480)&$ffff
	dc.w	$d4e1,$fffe			; wait line 212
	dc.w	BPL5PTH,(LogoMask+520)>>16,BPL5PTL,(LogoMask+520)&$ffff
	dc.w	$d5e1,$fffe			; wait line 213
	dc.w	BPL5PTH,(LogoMask+560)>>16,BPL5PTL,(LogoMask+560)&$ffff
	dc.w	$d6e1,$fffe			; wait line 214
	dc.w	BPL5PTH,(LogoMask+600)>>16,BPL5PTL,(LogoMask+600)&$ffff
	dc.w	$d7e1,$fffe			; wait line 215
	dc.w	BPL5PTH,(LogoMask+640)>>16,BPL5PTL,(LogoMask+640)&$ffff
	dc.w	$d8e1,$fffe			; wait line 216
	dc.w	BPL5PTH,(LogoMask+680)>>16,BPL5PTL,(LogoMask+680)&$ffff
	dc.w	$d9e1,$fffe			; wait line 217
	dc.w	BPL5PTH,(LogoMask+720)>>16,BPL5PTL,(LogoMask+720)&$ffff
	dc.w	$dae1,$fffe			; wait line 218
	dc.w	BPL5PTH,(LogoMask+760)>>16,BPL5PTL,(LogoMask+760)&$ffff
	dc.w	$dbe1,$fffe			; wait line 219
	dc.w	BPL5PTH,(LogoMask+800)>>16,BPL5PTL,(LogoMask+800)&$ffff
	dc.w	$dce1,$fffe			; wait line 220
	dc.w	BPL5PTH,(LogoMask+840)>>16,BPL5PTL,(LogoMask+840)&$ffff
	dc.w	$dde1,$fffe			; wait line 221
	dc.w	BPL5PTH,(LogoMask+880)>>16,BPL5PTL,(LogoMask+880)&$ffff
	dc.w	$dee1,$fffe			; wait line 222
	dc.w	BPL5PTH,(LogoMask+920)>>16,BPL5PTL,(LogoMask+920)&$ffff
	dc.w	$dfe1,$fffe			; wait line 223
	dc.w	BPL5PTH,(LogoMask+960)>>16,BPL5PTL,(LogoMask+960)&$ffff
	dc.w	$e0e1,$fffe			; wait line 224
	dc.w	BPL5PTH,(LogoMask+1000)>>16,BPL5PTL,(LogoMask+1000)&$ffff
	dc.w	$e1e1,$fffe			; wait line 225
	dc.w	BPL5PTH,(LogoMask+1040)>>16,BPL5PTL,(LogoMask+1040)&$ffff
	dc.w	$e2e1,$fffe			; wait line 226
	dc.w	BPL5PTH,(LogoMask+1080)>>16,BPL5PTL,(LogoMask+1080)&$ffff
	dc.w	$e3e1,$fffe			; wait line 227
	dc.w	BPL5PTH,(LogoMask+1120)>>16,BPL5PTL,(LogoMask+1120)&$ffff
	dc.w	$e4e1,$fffe			; wait line 228
	dc.w	BPL5PTH,(LogoMask+1160)>>16,BPL5PTL,(LogoMask+1160)&$ffff
	dc.w	$e5e1,$fffe			; wait line 229
	dc.w	BPL5PTH,(LogoMask+1200)>>16,BPL5PTL,(LogoMask+1200)&$ffff
	dc.w	$e6e1,$fffe			; wait line 230
	dc.w	BPL5PTH,(LogoMask+1240)>>16,BPL5PTL,(LogoMask+1240)&$ffff
	dc.w	$e7e1,$fffe			; wait line 231
	dc.w	BPL5PTH,LogoMask>>16,BPL5PTL,LogoMask&$ffff
	dc.w	$e8e1,$fffe			; wait line 232
	dc.w	BPL5PTH,(LogoMask+40)>>16,BPL5PTL,(LogoMask+40)&$ffff
	dc.w	$e9e1,$fffe			; wait line 233
	dc.w	BPL5PTH,(LogoMask+80)>>16,BPL5PTL,(LogoMask+80)&$ffff
	dc.w	$eae1,$fffe			; wait line 234
	dc.w	BPL5PTH,(LogoMask+120)>>16,BPL5PTL,(LogoMask+120)&$ffff
	dc.w	$ebe1,$fffe			; wait line 235
	dc.w	BPL5PTH,(LogoMask+160)>>16,BPL5PTL,(LogoMask+160)&$ffff
	dc.w	$ece1,$fffe			; wait line 236
	dc.w	BPL5PTH,(LogoMask+200)>>16,BPL5PTL,(LogoMask+200)&$ffff
	dc.w	$ede1,$fffe			; wait line 237
	dc.w	BPL5PTH,(LogoMask+240)>>16,BPL5PTL,(LogoMask+240)&$ffff
	dc.w	$eee1,$fffe			; wait line 238
	dc.w	BPL5PTH,(LogoMask+280)>>16,BPL5PTL,(LogoMask+280)&$ffff
	dc.w	$efe1,$fffe			; wait line 239
	dc.w	BPL5PTH,(LogoMask+320)>>16,BPL5PTL,(LogoMask+320)&$ffff
	dc.w	$f0e1,$fffe			; wait line 240
	dc.w	BPL5PTH,(LogoMask+360)>>16,BPL5PTL,(LogoMask+360)&$ffff
	dc.w	$f1e1,$fffe			; wait line 241
	dc.w	BPL5PTH,(LogoMask+400)>>16,BPL5PTL,(LogoMask+400)&$ffff
	dc.w	$f2e1,$fffe			; wait line 242
	dc.w	BPL5PTH,(LogoMask+440)>>16,BPL5PTL,(LogoMask+440)&$ffff
	dc.w	$f3e1,$fffe			; wait line 243
	dc.w	BPL5PTH,(LogoMask+480)>>16,BPL5PTL,(LogoMask+480)&$ffff
	dc.w	$f4e1,$fffe			; wait line 244
	dc.w	BPL5PTH,(LogoMask+520)>>16,BPL5PTL,(LogoMask+520)&$ffff
	dc.w	$f5e1,$fffe			; wait line 245
	dc.w	BPL5PTH,(LogoMask+560)>>16,BPL5PTL,(LogoMask+560)&$ffff
	dc.w	$f6e1,$fffe			; wait line 246
	dc.w	BPL5PTH,(LogoMask+600)>>16,BPL5PTL,(LogoMask+600)&$ffff
	dc.w	$f7e1,$fffe			; wait line 247
	dc.w	BPL5PTH,(LogoMask+640)>>16,BPL5PTL,(LogoMask+640)&$ffff
	dc.w	$f8e1,$fffe			; wait line 248
	dc.w	BPL5PTH,(LogoMask+680)>>16,BPL5PTL,(LogoMask+680)&$ffff
	dc.w	$f9e1,$fffe			; wait line 249
	dc.w	BPL5PTH,(LogoMask+720)>>16,BPL5PTL,(LogoMask+720)&$ffff
	dc.w	$fae1,$fffe			; wait line 250
	dc.w	BPL5PTH,(LogoMask+760)>>16,BPL5PTL,(LogoMask+760)&$ffff
	dc.w	$fbe1,$fffe			; wait line 251
	dc.w	BPL5PTH,(LogoMask+800)>>16,BPL5PTL,(LogoMask+800)&$ffff
	dc.w	$fce1,$fffe			; wait line 252
	dc.w	BPL5PTH,(LogoMask+840)>>16,BPL5PTL,(LogoMask+840)&$ffff
	dc.w	$fde1,$fffe			; wait line 253
	dc.w	BPL5PTH,(LogoMask+880)>>16,BPL5PTL,(LogoMask+880)&$ffff
	dc.w	$fee1,$fffe			; wait line 254
	dc.w	BPL5PTH,(LogoMask+920)>>16,BPL5PTL,(LogoMask+920)&$ffff
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	BPL5PTH,(LogoMask+960)>>16,BPL5PTL,(LogoMask+960)&$ffff
	dc.w	$00e1,$fffe			; wait line 0
	dc.w	BPL5PTH,(LogoMask+1000)>>16,BPL5PTL,(LogoMask+1000)&$ffff
	dc.w	$01e1,$fffe			; wait line 1
	dc.w	BPL5PTH,(LogoMask+1040)>>16,BPL5PTL,(LogoMask+1040)&$ffff
	dc.w	$02e1,$fffe			; wait line 2
	dc.w	BPL5PTH,(LogoMask+1080)>>16,BPL5PTL,(LogoMask+1080)&$ffff
	dc.w	$03e1,$fffe			; wait line 3
	dc.w	BPL5PTH,(LogoMask+1120)>>16,BPL5PTL,(LogoMask+1120)&$ffff
	dc.w	$04e1,$fffe			; wait line 4
	dc.w	BPL5PTH,(LogoMask+1160)>>16,BPL5PTL,(LogoMask+1160)&$ffff
	dc.w	$05e1,$fffe			; wait line 5
	dc.w	BPL5PTH,(LogoMask+1200)>>16,BPL5PTL,(LogoMask+1200)&$ffff
	dc.w	$06e1,$fffe			; wait line 6
	dc.w	BPL5PTH,(LogoMask+1240)>>16,BPL5PTL,(LogoMask+1240)&$ffff
	dc.w	$07e1,$fffe			; wait line 7
	dc.w	BPL5PTH,LogoMask>>16,BPL5PTL,LogoMask&$ffff
	dc.w	$08e1,$fffe			; wait line 8
	dc.w	BPL5PTH,(LogoMask+40)>>16,BPL5PTL,(LogoMask+40)&$ffff
	dc.w	$09e1,$fffe			; wait line 9
	dc.w	BPL5PTH,(LogoMask+80)>>16,BPL5PTL,(LogoMask+80)&$ffff
	dc.w	$0ae1,$fffe			; wait line 10
	dc.w	BPL5PTH,(LogoMask+120)>>16,BPL5PTL,(LogoMask+120)&$ffff
	dc.w	$0be1,$fffe			; wait line 11
	dc.w	BPL5PTH,(LogoMask+160)>>16,BPL5PTL,(LogoMask+160)&$ffff
	dc.w	$0ce1,$fffe			; wait line 12
	dc.w	BPL5PTH,(LogoMask+200)>>16,BPL5PTL,(LogoMask+200)&$ffff
	dc.w	$0de1,$fffe			; wait line 13
	dc.w	BPL5PTH,(LogoMask+240)>>16,BPL5PTL,(LogoMask+240)&$ffff
	dc.w	$0ee1,$fffe			; wait line 14
	dc.w	BPL5PTH,(LogoMask+280)>>16,BPL5PTL,(LogoMask+280)&$ffff
	dc.w	$0fe1,$fffe			; wait line 15
	dc.w	BPL5PTH,(LogoMask+320)>>16,BPL5PTL,(LogoMask+320)&$ffff
	dc.w	$10e1,$fffe			; wait line 16
	dc.w	BPL5PTH,(LogoMask+360)>>16,BPL5PTL,(LogoMask+360)&$ffff
	dc.w	$11e1,$fffe			; wait line 17
	dc.w	BPL5PTH,(LogoMask+400)>>16,BPL5PTL,(LogoMask+400)&$ffff
	dc.w	$12e1,$fffe			; wait line 18
	dc.w	BPL5PTH,(LogoMask+440)>>16,BPL5PTL,(LogoMask+440)&$ffff
	dc.w	$13e1,$fffe			; wait line 19
	dc.w	BPL5PTH,(LogoMask+480)>>16,BPL5PTL,(LogoMask+480)&$ffff
	dc.w	$14e1,$fffe			; wait line 20
	dc.w	BPL5PTH,(LogoMask+520)>>16,BPL5PTL,(LogoMask+520)&$ffff
	dc.w	$15e1,$fffe			; wait line 21
	dc.w	BPL5PTH,(LogoMask+560)>>16,BPL5PTL,(LogoMask+560)&$ffff
	dc.w	$16e1,$fffe			; wait line 22
	dc.w	BPL5PTH,(LogoMask+600)>>16,BPL5PTL,(LogoMask+600)&$ffff
	dc.w	$17e1,$fffe			; wait line 23
	dc.w	BPL5PTH,(LogoMask+640)>>16,BPL5PTL,(LogoMask+640)&$ffff
	dc.w	$18e1,$fffe			; wait line 24
	dc.w	BPL5PTH,(LogoMask+680)>>16,BPL5PTL,(LogoMask+680)&$ffff
	dc.w	$19e1,$fffe			; wait line 25
	dc.w	BPL5PTH,(LogoMask+720)>>16,BPL5PTL,(LogoMask+720)&$ffff
	dc.w	$1ae1,$fffe			; wait line 26
	dc.w	BPL5PTH,(LogoMask+760)>>16,BPL5PTL,(LogoMask+760)&$ffff
	dc.w	$1be1,$fffe			; wait line 27
	dc.w	BPL5PTH,(LogoMask+800)>>16,BPL5PTL,(LogoMask+800)&$ffff
	dc.w	$1ce1,$fffe			; wait line 28
	dc.w	BPL5PTH,(LogoMask+840)>>16,BPL5PTL,(LogoMask+840)&$ffff
	dc.w	$1de1,$fffe			; wait line 29
	dc.w	BPL5PTH,(LogoMask+880)>>16,BPL5PTL,(LogoMask+880)&$ffff
	dc.w	$1ee1,$fffe			; wait line 30
	dc.w	BPL5PTH,(LogoMask+920)>>16,BPL5PTL,(LogoMask+920)&$ffff
	dc.w	$1fe1,$fffe			; wait line 31
	dc.w	BPL5PTH,(LogoMask+960)>>16,BPL5PTL,(LogoMask+960)&$ffff
	dc.w	$20e1,$fffe			; wait line 32
	dc.w	BPL5PTH,(LogoMask+1000)>>16,BPL5PTL,(LogoMask+1000)&$ffff
	dc.w	$21e1,$fffe			; wait line 33
	dc.w	BPL5PTH,(LogoMask+1040)>>16,BPL5PTL,(LogoMask+1040)&$ffff
	dc.w	$22e1,$fffe			; wait line 34
	dc.w	BPL5PTH,(LogoMask+1080)>>16,BPL5PTL,(LogoMask+1080)&$ffff
	dc.w	$23e1,$fffe			; wait line 35
	dc.w	BPL5PTH,(LogoMask+1120)>>16,BPL5PTL,(LogoMask+1120)&$ffff
	dc.w	$24e1,$fffe			; wait line 36
	dc.w	BPL5PTH,(LogoMask+1160)>>16,BPL5PTL,(LogoMask+1160)&$ffff
	dc.w	$25e1,$fffe			; wait line 37
	dc.w	BPL5PTH,(LogoMask+1200)>>16,BPL5PTL,(LogoMask+1200)&$ffff
	dc.w	$26e1,$fffe			; wait line 38
	dc.w	BPL5PTH,(LogoMask+1240)>>16,BPL5PTL,(LogoMask+1240)&$ffff
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list

*----------------------------------------------------------------------------
* The logo while it is turning: 9 instructions per line, see TurnLogo.
*----------------------------------------------------------------------------
CL_Turn:
	dc.w	DIWSTRT
CL_TurnTop:
	dc.w	$7681
	dc.w	DIWSTOP
CL_TurnBottom:
	dc.w	$dac1
	dc.w	DDFSTRT,$0038
	dc.w	DDFSTOP,$00d0
	dc.w	BPL1MOD,$ffd8
	dc.w	BPL2MOD,$ffd8
	dc.w	BPLCON0,$4200			; 4 bitplanes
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
	dc.w	COP2LCH,$0005
	dc.w	BPL1PTH,$0006
	dc.w	BPL2PTH,$0006
	dc.w	BPL3PTH,$0007
	dc.w	BPL4PTH,$0007
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00
CL_TurnColours:
	dc.w	$0000
	dc.w	COLOR01,$0ffe
	dc.w	COLOR02,$0eec
	dc.w	COLOR03,$0eda
	dc.w	COLOR04,$0dc8
	dc.w	COLOR05,$0cb7
	dc.w	COLOR06,$0ca6
	dc.w	COLOR07,$0b95
	dc.w	COLOR08,$0b84
	dc.w	COLOR09,$0a83
	dc.w	COLOR10,$0973
	dc.w	COLOR11,$0962
	dc.w	COLOR12,$0852
	dc.w	COLOR13,$0741
	dc.w	COLOR14,$0631
	dc.w	COLOR15,$0521
	dc.w	$7619
CL_TurnLines:
	dc.w	$fffe
	dc.w	COP1LCH,(CL_TurnLines+34)>>16,COP1LCL,(CL_TurnLines+34)&$ffff
	dc.w	BPL1PTL,$0000
	dc.w	BPL2PTL,$8000
	dc.w	BPL3PTL,$0000
	dc.w	BPL4PTL,$8000
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$7719,$fffe			; wait line 119
	dc.w	COP1LCH,(CL_TurnLines+70)>>16,COP1LCL,(CL_TurnLines+70)&$ffff
	dc.w	BPL1PTL,$0028
	dc.w	BPL2PTL,$8028
	dc.w	BPL3PTL,$0028
	dc.w	BPL4PTL,$8028
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$7819,$fffe			; wait line 120
	dc.w	COP1LCH,(CL_TurnLines+106)>>16,COP1LCL,(CL_TurnLines+106)&$ffff
	dc.w	BPL1PTL,$0050
	dc.w	BPL2PTL,$8050
	dc.w	BPL3PTL,$0050
	dc.w	BPL4PTL,$8050
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$7919,$fffe			; wait line 121
	dc.w	COP1LCH,(CL_TurnLines+142)>>16,COP1LCL,(CL_TurnLines+142)&$ffff
	dc.w	BPL1PTL,$0078
	dc.w	BPL2PTL,$8078
	dc.w	BPL3PTL,$0078
	dc.w	BPL4PTL,$8078
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$7a19,$fffe			; wait line 122
	dc.w	COP1LCH,(CL_TurnLines+178)>>16,COP1LCL,(CL_TurnLines+178)&$ffff
	dc.w	BPL1PTL,$00a0
	dc.w	BPL2PTL,$80a0
	dc.w	BPL3PTL,$00a0
	dc.w	BPL4PTL,$80a0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$7b19,$fffe			; wait line 123
	dc.w	COP1LCH,(CL_TurnLines+214)>>16,COP1LCL,(CL_TurnLines+214)&$ffff
	dc.w	BPL1PTL,$00c8
	dc.w	BPL2PTL,$80c8
	dc.w	BPL3PTL,$00c8
	dc.w	BPL4PTL,$80c8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$7c19,$fffe			; wait line 124
	dc.w	COP1LCH,(CL_TurnLines+250)>>16,COP1LCL,(CL_TurnLines+250)&$ffff
	dc.w	BPL1PTL,$00f0
	dc.w	BPL2PTL,$80f0
	dc.w	BPL3PTL,$00f0
	dc.w	BPL4PTL,$80f0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$7d19,$fffe			; wait line 125
	dc.w	COP1LCH,(CL_TurnLines+286)>>16,COP1LCL,(CL_TurnLines+286)&$ffff
	dc.w	BPL1PTL,$0118
	dc.w	BPL2PTL,$8118
	dc.w	BPL3PTL,$0118
	dc.w	BPL4PTL,$8118
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$7e19,$fffe			; wait line 126
	dc.w	COP1LCH,(CL_TurnLines+322)>>16,COP1LCL,(CL_TurnLines+322)&$ffff
	dc.w	BPL1PTL,$0140
	dc.w	BPL2PTL,$8140
	dc.w	BPL3PTL,$0140
	dc.w	BPL4PTL,$8140
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$7f19,$fffe			; wait line 127
	dc.w	COP1LCH,(CL_TurnLines+358)>>16,COP1LCL,(CL_TurnLines+358)&$ffff
	dc.w	BPL1PTL,$0168
	dc.w	BPL2PTL,$8168
	dc.w	BPL3PTL,$0168
	dc.w	BPL4PTL,$8168
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$8019,$fffe			; wait line 128
	dc.w	COP1LCH,(CL_TurnLines+394)>>16,COP1LCL,(CL_TurnLines+394)&$ffff
	dc.w	BPL1PTL,$0190
	dc.w	BPL2PTL,$8190
	dc.w	BPL3PTL,$0190
	dc.w	BPL4PTL,$8190
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$8119,$fffe			; wait line 129
	dc.w	COP1LCH,(CL_TurnLines+430)>>16,COP1LCL,(CL_TurnLines+430)&$ffff
	dc.w	BPL1PTL,$01b8
	dc.w	BPL2PTL,$81b8
	dc.w	BPL3PTL,$01b8
	dc.w	BPL4PTL,$81b8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$8219,$fffe			; wait line 130
	dc.w	COP1LCH,(CL_TurnLines+466)>>16,COP1LCL,(CL_TurnLines+466)&$ffff
	dc.w	BPL1PTL,$01e0
	dc.w	BPL2PTL,$81e0
	dc.w	BPL3PTL,$01e0
	dc.w	BPL4PTL,$81e0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$8319,$fffe			; wait line 131
	dc.w	COP1LCH,(CL_TurnLines+502)>>16,COP1LCL,(CL_TurnLines+502)&$ffff
	dc.w	BPL1PTL,$0208
	dc.w	BPL2PTL,$8208
	dc.w	BPL3PTL,$0208
	dc.w	BPL4PTL,$8208
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$8419,$fffe			; wait line 132
	dc.w	COP1LCH,(CL_TurnLines+538)>>16,COP1LCL,(CL_TurnLines+538)&$ffff
	dc.w	BPL1PTL,$0230
	dc.w	BPL2PTL,$8230
	dc.w	BPL3PTL,$0230
	dc.w	BPL4PTL,$8230
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$8519,$fffe			; wait line 133
	dc.w	COP1LCH,(CL_TurnLines+574)>>16,COP1LCL,(CL_TurnLines+574)&$ffff
	dc.w	BPL1PTL,$0258
	dc.w	BPL2PTL,$8258
	dc.w	BPL3PTL,$0258
	dc.w	BPL4PTL,$8258
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$8619,$fffe			; wait line 134
	dc.w	COP1LCH,(CL_TurnLines+610)>>16,COP1LCL,(CL_TurnLines+610)&$ffff
	dc.w	BPL1PTL,$0280
	dc.w	BPL2PTL,$8280
	dc.w	BPL3PTL,$0280
	dc.w	BPL4PTL,$8280
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$8719,$fffe			; wait line 135
	dc.w	COP1LCH,(CL_TurnLines+646)>>16,COP1LCL,(CL_TurnLines+646)&$ffff
	dc.w	BPL1PTL,$02a8
	dc.w	BPL2PTL,$82a8
	dc.w	BPL3PTL,$02a8
	dc.w	BPL4PTL,$82a8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$8819,$fffe			; wait line 136
	dc.w	COP1LCH,(CL_TurnLines+682)>>16,COP1LCL,(CL_TurnLines+682)&$ffff
	dc.w	BPL1PTL,$02d0
	dc.w	BPL2PTL,$82d0
	dc.w	BPL3PTL,$02d0
	dc.w	BPL4PTL,$82d0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$8919,$fffe			; wait line 137
	dc.w	COP1LCH,(CL_TurnLines+718)>>16,COP1LCL,(CL_TurnLines+718)&$ffff
	dc.w	BPL1PTL,$02f8
	dc.w	BPL2PTL,$82f8
	dc.w	BPL3PTL,$02f8
	dc.w	BPL4PTL,$82f8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$8a19,$fffe			; wait line 138
	dc.w	COP1LCH,(CL_TurnLines+754)>>16,COP1LCL,(CL_TurnLines+754)&$ffff
	dc.w	BPL1PTL,$0320
	dc.w	BPL2PTL,$8320
	dc.w	BPL3PTL,$0320
	dc.w	BPL4PTL,$8320
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$8b19,$fffe			; wait line 139
	dc.w	COP1LCH,(CL_TurnLines+790)>>16,COP1LCL,(CL_TurnLines+790)&$ffff
	dc.w	BPL1PTL,$0348
	dc.w	BPL2PTL,$8348
	dc.w	BPL3PTL,$0348
	dc.w	BPL4PTL,$8348
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$8c19,$fffe			; wait line 140
	dc.w	COP1LCH,(CL_TurnLines+826)>>16,COP1LCL,(CL_TurnLines+826)&$ffff
	dc.w	BPL1PTL,$0370
	dc.w	BPL2PTL,$8370
	dc.w	BPL3PTL,$0370
	dc.w	BPL4PTL,$8370
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$8d19,$fffe			; wait line 141
	dc.w	COP1LCH,(CL_TurnLines+862)>>16,COP1LCL,(CL_TurnLines+862)&$ffff
	dc.w	BPL1PTL,$0398
	dc.w	BPL2PTL,$8398
	dc.w	BPL3PTL,$0398
	dc.w	BPL4PTL,$8398
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$8e19,$fffe			; wait line 142
	dc.w	COP1LCH,(CL_TurnLines+898)>>16,COP1LCL,(CL_TurnLines+898)&$ffff
	dc.w	BPL1PTL,$03c0
	dc.w	BPL2PTL,$83c0
	dc.w	BPL3PTL,$03c0
	dc.w	BPL4PTL,$83c0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$8f19,$fffe			; wait line 143
	dc.w	COP1LCH,(CL_TurnLines+934)>>16,COP1LCL,(CL_TurnLines+934)&$ffff
	dc.w	BPL1PTL,$03e8
	dc.w	BPL2PTL,$83e8
	dc.w	BPL3PTL,$03e8
	dc.w	BPL4PTL,$83e8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$9019,$fffe			; wait line 144
	dc.w	COP1LCH,(CL_TurnLines+970)>>16,COP1LCL,(CL_TurnLines+970)&$ffff
	dc.w	BPL1PTL,$0410
	dc.w	BPL2PTL,$8410
	dc.w	BPL3PTL,$0410
	dc.w	BPL4PTL,$8410
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$9119,$fffe			; wait line 145
	dc.w	COP1LCH,(CL_TurnLines+1006)>>16,COP1LCL,(CL_TurnLines+1006)&$ffff
	dc.w	BPL1PTL,$0438
	dc.w	BPL2PTL,$8438
	dc.w	BPL3PTL,$0438
	dc.w	BPL4PTL,$8438
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$9219,$fffe			; wait line 146
	dc.w	COP1LCH,(CL_TurnLines+1042)>>16,COP1LCL,(CL_TurnLines+1042)&$ffff
	dc.w	BPL1PTL,$0460
	dc.w	BPL2PTL,$8460
	dc.w	BPL3PTL,$0460
	dc.w	BPL4PTL,$8460
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$9319,$fffe			; wait line 147
	dc.w	COP1LCH,(CL_TurnLines+1078)>>16,COP1LCL,(CL_TurnLines+1078)&$ffff
	dc.w	BPL1PTL,$0488
	dc.w	BPL2PTL,$8488
	dc.w	BPL3PTL,$0488
	dc.w	BPL4PTL,$8488
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$9419,$fffe			; wait line 148
	dc.w	COP1LCH,(CL_TurnLines+1114)>>16,COP1LCL,(CL_TurnLines+1114)&$ffff
	dc.w	BPL1PTL,$04b0
	dc.w	BPL2PTL,$84b0
	dc.w	BPL3PTL,$04b0
	dc.w	BPL4PTL,$84b0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$9519,$fffe			; wait line 149
	dc.w	COP1LCH,(CL_TurnLines+1150)>>16,COP1LCL,(CL_TurnLines+1150)&$ffff
	dc.w	BPL1PTL,$04d8
	dc.w	BPL2PTL,$84d8
	dc.w	BPL3PTL,$04d8
	dc.w	BPL4PTL,$84d8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$9619,$fffe			; wait line 150
	dc.w	COP1LCH,(CL_TurnLines+1186)>>16,COP1LCL,(CL_TurnLines+1186)&$ffff
	dc.w	BPL1PTL,$0500
	dc.w	BPL2PTL,$8500
	dc.w	BPL3PTL,$0500
	dc.w	BPL4PTL,$8500
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$9719,$fffe			; wait line 151
	dc.w	COP1LCH,(CL_TurnLines+1222)>>16,COP1LCL,(CL_TurnLines+1222)&$ffff
	dc.w	BPL1PTL,$0528
	dc.w	BPL2PTL,$8528
	dc.w	BPL3PTL,$0528
	dc.w	BPL4PTL,$8528
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$9819,$fffe			; wait line 152
	dc.w	COP1LCH,(CL_TurnLines+1258)>>16,COP1LCL,(CL_TurnLines+1258)&$ffff
	dc.w	BPL1PTL,$0550
	dc.w	BPL2PTL,$8550
	dc.w	BPL3PTL,$0550
	dc.w	BPL4PTL,$8550
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$9919,$fffe			; wait line 153
	dc.w	COP1LCH,(CL_TurnLines+1294)>>16,COP1LCL,(CL_TurnLines+1294)&$ffff
	dc.w	BPL1PTL,$0578
	dc.w	BPL2PTL,$8578
	dc.w	BPL3PTL,$0578
	dc.w	BPL4PTL,$8578
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$9a19,$fffe			; wait line 154
	dc.w	COP1LCH,(CL_TurnLines+1330)>>16,COP1LCL,(CL_TurnLines+1330)&$ffff
	dc.w	BPL1PTL,$05a0
	dc.w	BPL2PTL,$85a0
	dc.w	BPL3PTL,$05a0
	dc.w	BPL4PTL,$85a0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$9b19,$fffe			; wait line 155
	dc.w	COP1LCH,(CL_TurnLines+1366)>>16,COP1LCL,(CL_TurnLines+1366)&$ffff
	dc.w	BPL1PTL,$05c8
	dc.w	BPL2PTL,$85c8
	dc.w	BPL3PTL,$05c8
	dc.w	BPL4PTL,$85c8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$9c19,$fffe			; wait line 156
	dc.w	COP1LCH,(CL_TurnLines+1402)>>16,COP1LCL,(CL_TurnLines+1402)&$ffff
	dc.w	BPL1PTL,$05f0
	dc.w	BPL2PTL,$85f0
	dc.w	BPL3PTL,$05f0
	dc.w	BPL4PTL,$85f0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$9d19,$fffe			; wait line 157
	dc.w	COP1LCH,(CL_TurnLines+1438)>>16,COP1LCL,(CL_TurnLines+1438)&$ffff
	dc.w	BPL1PTL,$0618
	dc.w	BPL2PTL,$8618
	dc.w	BPL3PTL,$0618
	dc.w	BPL4PTL,$8618
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$9e19,$fffe			; wait line 158
	dc.w	COP1LCH,(CL_TurnLines+1474)>>16,COP1LCL,(CL_TurnLines+1474)&$ffff
	dc.w	BPL1PTL,$0640
	dc.w	BPL2PTL,$8640
	dc.w	BPL3PTL,$0640
	dc.w	BPL4PTL,$8640
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$9f19,$fffe			; wait line 159
	dc.w	COP1LCH,(CL_TurnLines+1510)>>16,COP1LCL,(CL_TurnLines+1510)&$ffff
	dc.w	BPL1PTL,$0668
	dc.w	BPL2PTL,$8668
	dc.w	BPL3PTL,$0668
	dc.w	BPL4PTL,$8668
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$a019,$fffe			; wait line 160
	dc.w	COP1LCH,(CL_TurnLines+1546)>>16,COP1LCL,(CL_TurnLines+1546)&$ffff
	dc.w	BPL1PTL,$0690
	dc.w	BPL2PTL,$8690
	dc.w	BPL3PTL,$0690
	dc.w	BPL4PTL,$8690
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$a119,$fffe			; wait line 161
	dc.w	COP1LCH,(CL_TurnLines+1582)>>16,COP1LCL,(CL_TurnLines+1582)&$ffff
	dc.w	BPL1PTL,$06b8
	dc.w	BPL2PTL,$86b8
	dc.w	BPL3PTL,$06b8
	dc.w	BPL4PTL,$86b8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$a219,$fffe			; wait line 162
	dc.w	COP1LCH,(CL_TurnLines+1618)>>16,COP1LCL,(CL_TurnLines+1618)&$ffff
	dc.w	BPL1PTL,$06e0
	dc.w	BPL2PTL,$86e0
	dc.w	BPL3PTL,$06e0
	dc.w	BPL4PTL,$86e0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$a319,$fffe			; wait line 163
	dc.w	COP1LCH,(CL_TurnLines+1654)>>16,COP1LCL,(CL_TurnLines+1654)&$ffff
	dc.w	BPL1PTL,$0708
	dc.w	BPL2PTL,$8708
	dc.w	BPL3PTL,$0708
	dc.w	BPL4PTL,$8708
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$a419,$fffe			; wait line 164
	dc.w	COP1LCH,(CL_TurnLines+1690)>>16,COP1LCL,(CL_TurnLines+1690)&$ffff
	dc.w	BPL1PTL,$0730
	dc.w	BPL2PTL,$8730
	dc.w	BPL3PTL,$0730
	dc.w	BPL4PTL,$8730
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$a519,$fffe			; wait line 165
	dc.w	COP1LCH,(CL_TurnLines+1726)>>16,COP1LCL,(CL_TurnLines+1726)&$ffff
	dc.w	BPL1PTL,$0758
	dc.w	BPL2PTL,$8758
	dc.w	BPL3PTL,$0758
	dc.w	BPL4PTL,$8758
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$a619,$fffe			; wait line 166
	dc.w	COP1LCH,(CL_TurnLines+1762)>>16,COP1LCL,(CL_TurnLines+1762)&$ffff
	dc.w	BPL1PTL,$0780
	dc.w	BPL2PTL,$8780
	dc.w	BPL3PTL,$0780
	dc.w	BPL4PTL,$8780
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$a719,$fffe			; wait line 167
	dc.w	COP1LCH,(CL_TurnLines+1798)>>16,COP1LCL,(CL_TurnLines+1798)&$ffff
	dc.w	BPL1PTL,$07a8
	dc.w	BPL2PTL,$87a8
	dc.w	BPL3PTL,$07a8
	dc.w	BPL4PTL,$87a8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$a819,$fffe			; wait line 168
	dc.w	COP1LCH,(CL_TurnLines+1834)>>16,COP1LCL,(CL_TurnLines+1834)&$ffff
	dc.w	BPL1PTL,$07d0
	dc.w	BPL2PTL,$87d0
	dc.w	BPL3PTL,$07d0
	dc.w	BPL4PTL,$87d0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$a919,$fffe			; wait line 169
	dc.w	COP1LCH,(CL_TurnLines+1870)>>16,COP1LCL,(CL_TurnLines+1870)&$ffff
	dc.w	BPL1PTL,$07f8
	dc.w	BPL2PTL,$87f8
	dc.w	BPL3PTL,$07f8
	dc.w	BPL4PTL,$87f8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$aa19,$fffe			; wait line 170
	dc.w	COP1LCH,(CL_TurnLines+1906)>>16,COP1LCL,(CL_TurnLines+1906)&$ffff
	dc.w	BPL1PTL,$0820
	dc.w	BPL2PTL,$8820
	dc.w	BPL3PTL,$0820
	dc.w	BPL4PTL,$8820
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$ab19,$fffe			; wait line 171
	dc.w	COP1LCH,(CL_TurnLines+1942)>>16,COP1LCL,(CL_TurnLines+1942)&$ffff
	dc.w	BPL1PTL,$0848
	dc.w	BPL2PTL,$8848
	dc.w	BPL3PTL,$0848
	dc.w	BPL4PTL,$8848
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$ac19,$fffe			; wait line 172
	dc.w	COP1LCH,(CL_TurnLines+1978)>>16,COP1LCL,(CL_TurnLines+1978)&$ffff
	dc.w	BPL1PTL,$0870
	dc.w	BPL2PTL,$8870
	dc.w	BPL3PTL,$0870
	dc.w	BPL4PTL,$8870
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$ad19,$fffe			; wait line 173
	dc.w	COP1LCH,(CL_TurnLines+2014)>>16,COP1LCL,(CL_TurnLines+2014)&$ffff
	dc.w	BPL1PTL,$0898
	dc.w	BPL2PTL,$8898
	dc.w	BPL3PTL,$0898
	dc.w	BPL4PTL,$8898
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$ae19,$fffe			; wait line 174
	dc.w	COP1LCH,(CL_TurnLines+2050)>>16,COP1LCL,(CL_TurnLines+2050)&$ffff
	dc.w	BPL1PTL,$08c0
	dc.w	BPL2PTL,$88c0
	dc.w	BPL3PTL,$08c0
	dc.w	BPL4PTL,$88c0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$af19,$fffe			; wait line 175
	dc.w	COP1LCH,(CL_TurnLines+2086)>>16,COP1LCL,(CL_TurnLines+2086)&$ffff
	dc.w	BPL1PTL,$08e8
	dc.w	BPL2PTL,$88e8
	dc.w	BPL3PTL,$08e8
	dc.w	BPL4PTL,$88e8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$b019,$fffe			; wait line 176
	dc.w	COP1LCH,(CL_TurnLines+2122)>>16,COP1LCL,(CL_TurnLines+2122)&$ffff
	dc.w	BPL1PTL,$0910
	dc.w	BPL2PTL,$8910
	dc.w	BPL3PTL,$0910
	dc.w	BPL4PTL,$8910
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$b119,$fffe			; wait line 177
	dc.w	COP1LCH,(CL_TurnLines+2158)>>16,COP1LCL,(CL_TurnLines+2158)&$ffff
	dc.w	BPL1PTL,$0938
	dc.w	BPL2PTL,$8938
	dc.w	BPL3PTL,$0938
	dc.w	BPL4PTL,$8938
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$b219,$fffe			; wait line 178
	dc.w	COP1LCH,(CL_TurnLines+2194)>>16,COP1LCL,(CL_TurnLines+2194)&$ffff
	dc.w	BPL1PTL,$0960
	dc.w	BPL2PTL,$8960
	dc.w	BPL3PTL,$0960
	dc.w	BPL4PTL,$8960
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$b319,$fffe			; wait line 179
	dc.w	COP1LCH,(CL_TurnLines+2230)>>16,COP1LCL,(CL_TurnLines+2230)&$ffff
	dc.w	BPL1PTL,$0988
	dc.w	BPL2PTL,$8988
	dc.w	BPL3PTL,$0988
	dc.w	BPL4PTL,$8988
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$b419,$fffe			; wait line 180
	dc.w	COP1LCH,(CL_TurnLines+2266)>>16,COP1LCL,(CL_TurnLines+2266)&$ffff
	dc.w	BPL1PTL,$09b0
	dc.w	BPL2PTL,$89b0
	dc.w	BPL3PTL,$09b0
	dc.w	BPL4PTL,$89b0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$b519,$fffe			; wait line 181
	dc.w	COP1LCH,(CL_TurnLines+2302)>>16,COP1LCL,(CL_TurnLines+2302)&$ffff
	dc.w	BPL1PTL,$09d8
	dc.w	BPL2PTL,$89d8
	dc.w	BPL3PTL,$09d8
	dc.w	BPL4PTL,$89d8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$b619,$fffe			; wait line 182
	dc.w	COP1LCH,(CL_TurnLines+2338)>>16,COP1LCL,(CL_TurnLines+2338)&$ffff
	dc.w	BPL1PTL,$0a00
	dc.w	BPL2PTL,$8a00
	dc.w	BPL3PTL,$0a00
	dc.w	BPL4PTL,$8a00
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$b719,$fffe			; wait line 183
	dc.w	COP1LCH,(CL_TurnLines+2374)>>16,COP1LCL,(CL_TurnLines+2374)&$ffff
	dc.w	BPL1PTL,$0a28
	dc.w	BPL2PTL,$8a28
	dc.w	BPL3PTL,$0a28
	dc.w	BPL4PTL,$8a28
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$b819,$fffe			; wait line 184
	dc.w	COP1LCH,(CL_TurnLines+2410)>>16,COP1LCL,(CL_TurnLines+2410)&$ffff
	dc.w	BPL1PTL,$0a50
	dc.w	BPL2PTL,$8a50
	dc.w	BPL3PTL,$0a50
	dc.w	BPL4PTL,$8a50
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$b919,$fffe			; wait line 185
	dc.w	COP1LCH,(CL_TurnLines+2446)>>16,COP1LCL,(CL_TurnLines+2446)&$ffff
	dc.w	BPL1PTL,$0a78
	dc.w	BPL2PTL,$8a78
	dc.w	BPL3PTL,$0a78
	dc.w	BPL4PTL,$8a78
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$ba19,$fffe			; wait line 186
	dc.w	COP1LCH,(CL_TurnLines+2482)>>16,COP1LCL,(CL_TurnLines+2482)&$ffff
	dc.w	BPL1PTL,$0aa0
	dc.w	BPL2PTL,$8aa0
	dc.w	BPL3PTL,$0aa0
	dc.w	BPL4PTL,$8aa0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$bb19,$fffe			; wait line 187
	dc.w	COP1LCH,(CL_TurnLines+2518)>>16,COP1LCL,(CL_TurnLines+2518)&$ffff
	dc.w	BPL1PTL,$0ac8
	dc.w	BPL2PTL,$8ac8
	dc.w	BPL3PTL,$0ac8
	dc.w	BPL4PTL,$8ac8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$bc19,$fffe			; wait line 188
	dc.w	COP1LCH,(CL_TurnLines+2554)>>16,COP1LCL,(CL_TurnLines+2554)&$ffff
	dc.w	BPL1PTL,$0af0
	dc.w	BPL2PTL,$8af0
	dc.w	BPL3PTL,$0af0
	dc.w	BPL4PTL,$8af0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$bd19,$fffe			; wait line 189
	dc.w	COP1LCH,(CL_TurnLines+2590)>>16,COP1LCL,(CL_TurnLines+2590)&$ffff
	dc.w	BPL1PTL,$0b18
	dc.w	BPL2PTL,$8b18
	dc.w	BPL3PTL,$0b18
	dc.w	BPL4PTL,$8b18
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$be19,$fffe			; wait line 190
	dc.w	COP1LCH,(CL_TurnLines+2626)>>16,COP1LCL,(CL_TurnLines+2626)&$ffff
	dc.w	BPL1PTL,$0b40
	dc.w	BPL2PTL,$8b40
	dc.w	BPL3PTL,$0b40
	dc.w	BPL4PTL,$8b40
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$bf19,$fffe			; wait line 191
	dc.w	COP1LCH,(CL_TurnLines+2662)>>16,COP1LCL,(CL_TurnLines+2662)&$ffff
	dc.w	BPL1PTL,$0b68
	dc.w	BPL2PTL,$8b68
	dc.w	BPL3PTL,$0b68
	dc.w	BPL4PTL,$8b68
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$c019,$fffe			; wait line 192
	dc.w	COP1LCH,(CL_TurnLines+2698)>>16,COP1LCL,(CL_TurnLines+2698)&$ffff
	dc.w	BPL1PTL,$0b90
	dc.w	BPL2PTL,$8b90
	dc.w	BPL3PTL,$0b90
	dc.w	BPL4PTL,$8b90
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$c119,$fffe			; wait line 193
	dc.w	COP1LCH,(CL_TurnLines+2734)>>16,COP1LCL,(CL_TurnLines+2734)&$ffff
	dc.w	BPL1PTL,$0bb8
	dc.w	BPL2PTL,$8bb8
	dc.w	BPL3PTL,$0bb8
	dc.w	BPL4PTL,$8bb8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$c219,$fffe			; wait line 194
	dc.w	COP1LCH,(CL_TurnLines+2770)>>16,COP1LCL,(CL_TurnLines+2770)&$ffff
	dc.w	BPL1PTL,$0be0
	dc.w	BPL2PTL,$8be0
	dc.w	BPL3PTL,$0be0
	dc.w	BPL4PTL,$8be0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$c319,$fffe			; wait line 195
	dc.w	COP1LCH,(CL_TurnLines+2806)>>16,COP1LCL,(CL_TurnLines+2806)&$ffff
	dc.w	BPL1PTL,$0c08
	dc.w	BPL2PTL,$8c08
	dc.w	BPL3PTL,$0c08
	dc.w	BPL4PTL,$8c08
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$c419,$fffe			; wait line 196
	dc.w	COP1LCH,(CL_TurnLines+2842)>>16,COP1LCL,(CL_TurnLines+2842)&$ffff
	dc.w	BPL1PTL,$0c30
	dc.w	BPL2PTL,$8c30
	dc.w	BPL3PTL,$0c30
	dc.w	BPL4PTL,$8c30
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$c519,$fffe			; wait line 197
	dc.w	COP1LCH,(CL_TurnLines+2878)>>16,COP1LCL,(CL_TurnLines+2878)&$ffff
	dc.w	BPL1PTL,$0c58
	dc.w	BPL2PTL,$8c58
	dc.w	BPL3PTL,$0c58
	dc.w	BPL4PTL,$8c58
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$c619,$fffe			; wait line 198
	dc.w	COP1LCH,(CL_TurnLines+2914)>>16,COP1LCL,(CL_TurnLines+2914)&$ffff
	dc.w	BPL1PTL,$0c80
	dc.w	BPL2PTL,$8c80
	dc.w	BPL3PTL,$0c80
	dc.w	BPL4PTL,$8c80
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$c719,$fffe			; wait line 199
	dc.w	COP1LCH,(CL_TurnLines+2950)>>16,COP1LCL,(CL_TurnLines+2950)&$ffff
	dc.w	BPL1PTL,$0ca8
	dc.w	BPL2PTL,$8ca8
	dc.w	BPL3PTL,$0ca8
	dc.w	BPL4PTL,$8ca8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$c819,$fffe			; wait line 200
	dc.w	COP1LCH,(CL_TurnLines+2986)>>16,COP1LCL,(CL_TurnLines+2986)&$ffff
	dc.w	BPL1PTL,$0cd0
	dc.w	BPL2PTL,$8cd0
	dc.w	BPL3PTL,$0cd0
	dc.w	BPL4PTL,$8cd0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$c919,$fffe			; wait line 201
	dc.w	COP1LCH,(CL_TurnLines+3022)>>16,COP1LCL,(CL_TurnLines+3022)&$ffff
	dc.w	BPL1PTL,$0cf8
	dc.w	BPL2PTL,$8cf8
	dc.w	BPL3PTL,$0cf8
	dc.w	BPL4PTL,$8cf8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$ca19,$fffe			; wait line 202
	dc.w	COP1LCH,(CL_TurnLines+3058)>>16,COP1LCL,(CL_TurnLines+3058)&$ffff
	dc.w	BPL1PTL,$0d20
	dc.w	BPL2PTL,$8d20
	dc.w	BPL3PTL,$0d20
	dc.w	BPL4PTL,$8d20
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$cb19,$fffe			; wait line 203
	dc.w	COP1LCH,(CL_TurnLines+3094)>>16,COP1LCL,(CL_TurnLines+3094)&$ffff
	dc.w	BPL1PTL,$0d48
	dc.w	BPL2PTL,$8d48
	dc.w	BPL3PTL,$0d48
	dc.w	BPL4PTL,$8d48
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$cc19,$fffe			; wait line 204
	dc.w	COP1LCH,(CL_TurnLines+3130)>>16,COP1LCL,(CL_TurnLines+3130)&$ffff
	dc.w	BPL1PTL,$0d70
	dc.w	BPL2PTL,$8d70
	dc.w	BPL3PTL,$0d70
	dc.w	BPL4PTL,$8d70
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$cd19,$fffe			; wait line 205
	dc.w	COP1LCH,(CL_TurnLines+3166)>>16,COP1LCL,(CL_TurnLines+3166)&$ffff
	dc.w	BPL1PTL,$0d98
	dc.w	BPL2PTL,$8d98
	dc.w	BPL3PTL,$0d98
	dc.w	BPL4PTL,$8d98
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$ce19,$fffe			; wait line 206
	dc.w	COP1LCH,(CL_TurnLines+3202)>>16,COP1LCL,(CL_TurnLines+3202)&$ffff
	dc.w	BPL1PTL,$0dc0
	dc.w	BPL2PTL,$8dc0
	dc.w	BPL3PTL,$0dc0
	dc.w	BPL4PTL,$8dc0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$cf19,$fffe			; wait line 207
	dc.w	COP1LCH,(CL_TurnLines+3238)>>16,COP1LCL,(CL_TurnLines+3238)&$ffff
	dc.w	BPL1PTL,$0de8
	dc.w	BPL2PTL,$8de8
	dc.w	BPL3PTL,$0de8
	dc.w	BPL4PTL,$8de8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$d019,$fffe			; wait line 208
	dc.w	COP1LCH,(CL_TurnLines+3274)>>16,COP1LCL,(CL_TurnLines+3274)&$ffff
	dc.w	BPL1PTL,$0e10
	dc.w	BPL2PTL,$8e10
	dc.w	BPL3PTL,$0e10
	dc.w	BPL4PTL,$8e10
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$d119,$fffe			; wait line 209
	dc.w	COP1LCH,(CL_TurnLines+3310)>>16,COP1LCL,(CL_TurnLines+3310)&$ffff
	dc.w	BPL1PTL,$0e38
	dc.w	BPL2PTL,$8e38
	dc.w	BPL3PTL,$0e38
	dc.w	BPL4PTL,$8e38
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$d219,$fffe			; wait line 210
	dc.w	COP1LCH,(CL_TurnLines+3346)>>16,COP1LCL,(CL_TurnLines+3346)&$ffff
	dc.w	BPL1PTL,$0e60
	dc.w	BPL2PTL,$8e60
	dc.w	BPL3PTL,$0e60
	dc.w	BPL4PTL,$8e60
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$d319,$fffe			; wait line 211
	dc.w	COP1LCH,(CL_TurnLines+3382)>>16,COP1LCL,(CL_TurnLines+3382)&$ffff
	dc.w	BPL1PTL,$0e88
	dc.w	BPL2PTL,$8e88
	dc.w	BPL3PTL,$0e88
	dc.w	BPL4PTL,$8e88
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$d419,$fffe			; wait line 212
	dc.w	COP1LCH,(CL_TurnLines+3418)>>16,COP1LCL,(CL_TurnLines+3418)&$ffff
	dc.w	BPL1PTL,$0eb0
	dc.w	BPL2PTL,$8eb0
	dc.w	BPL3PTL,$0eb0
	dc.w	BPL4PTL,$8eb0
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$d519,$fffe			; wait line 213
	dc.w	COP1LCH,(CL_TurnLines+3454)>>16,COP1LCL,(CL_TurnLines+3454)&$ffff
	dc.w	BPL1PTL,$0ed8
	dc.w	BPL2PTL,$8ed8
	dc.w	BPL3PTL,$0ed8
	dc.w	BPL4PTL,$8ed8
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$d619,$fffe			; wait line 214
	dc.w	COP1LCH,(CL_TurnLines+3490)>>16,COP1LCL,(CL_TurnLines+3490)&$ffff
	dc.w	BPL1PTL,$0f00
	dc.w	BPL2PTL,$8f00
	dc.w	BPL3PTL,$0f00
	dc.w	BPL4PTL,$8f00
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$d719,$fffe			; wait line 215
	dc.w	COP1LCH,(CL_TurnLines+3526)>>16,COP1LCL,(CL_TurnLines+3526)&$ffff
	dc.w	BPL1PTL,$0f28
	dc.w	BPL2PTL,$8f28
	dc.w	BPL3PTL,$0f28
	dc.w	BPL4PTL,$8f28
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$d819,$fffe			; wait line 216
	dc.w	COP1LCH,(CL_TurnLines+3562)>>16,COP1LCL,(CL_TurnLines+3562)&$ffff
	dc.w	BPL1PTL,$0f50
	dc.w	BPL2PTL,$8f50
	dc.w	BPL3PTL,$0f50
	dc.w	BPL4PTL,$8f50
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$d919,$fffe			; wait line 217
	dc.w	COP1LCH,(CL_TurnLines+3598)>>16,COP1LCL,(CL_TurnLines+3598)&$ffff
	dc.w	BPL1PTL,$0f78
	dc.w	BPL2PTL,$8f78
	dc.w	BPL3PTL,$0f78
	dc.w	BPL4PTL,$8f78
	dc.w	COP2LCL,$d000
	dc.w	COPJMP2,$0000
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	COP1LCH,CL_Turn>>16,COP1LCL,CL_Turn&$ffff
	dc.w	$ffff,$fffe			; end of list
CL_Star:
	dc.w	DIWSTRT,$1c71
	dc.w	DIWSTOP,$34d1
	dc.w	DDFSTRT,$0030
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$0000
	dc.w	BPL2MOD,$0000
	dc.w	BPLCON0,$2200			; 2 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0000
	dc.w	COLOR00,$0000
	dc.w	SPR0PTH,NoSprite>>16,SPR0PTL,NoSprite&$ffff
	dc.w	SPR1PTH,NoSprite>>16,SPR1PTL,NoSprite&$ffff
	dc.w	SPR2PTH,NoSprite>>16,SPR2PTL,NoSprite&$ffff
	dc.w	SPR3PTH,NoSprite>>16,SPR3PTL,NoSprite&$ffff
	dc.w	SPR4PTH,NoSprite>>16,SPR4PTL,NoSprite&$ffff
	dc.w	SPR5PTH,NoSprite>>16,SPR5PTL,NoSprite&$ffff
	dc.w	SPR6PTH,NoSprite>>16,SPR6PTL,NoSprite&$ffff
	dc.w	SPR7PTH,NoSprite>>16,SPR7PTL,NoSprite&$ffff
	dc.w	COLOR01,$0164
	dc.w	COLOR02,$0614
	dc.w	COLOR03,$0614
	dc.w	BPL1PTH,BorderTop>>16,BPL1PTL,BorderTop&$ffff
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0203
	dc.w	BPL2PTH
CL_StarHi:
	dc.w	$0005
	dc.w	BPL2PTL
CL_StarLo:
	dc.w	$4d2c
	dc.w	$5c0f,$fffe			; wait line 92
	dc.w	BPL1MOD,$ffd4
	dc.w	$f40f,$fffe			; wait line 244
	dc.w	BPL1MOD,$0000
	dc.w	BPL1PTH,BorderBottom>>16,BPL1PTL,BorderBottom&$ffff
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list
	dc.w	$7fff,$7ffc
	dc.w	$7ff5,$7fe8
	dc.w	$7fd7,$7fc1			; skip if beyond line 127
	dc.w	$7fa6,$7f86
	dc.w	$7f61,$7f37			; skip if beyond line 127
	dc.w	$7f08,$7ed4
	dc.w	$7e9c,$7e5e
	dc.w	$7e1c,$7dd5
	dc.w	$7d89,$7d38
	dc.w	$7ce2,$7c88
	dc.w	$7c29,$7bc4
	dc.w	$7b5c,$7aee
	dc.w	$7a7c,$7a04
	dc.w	$7989,$7908
	dc.w	$7883,$77f9			; skip if beyond line 120
	dc.w	$776b,$76d8
	dc.w	$7640,$75a4
	dc.w	$7503,$745e
	dc.w	$73b5,$7306
	dc.w	$7254,$719d
	dc.w	$70e1,$7022
	dc.w	$6f5e,$6e95
	dc.w	$6dc9,$6cf8
	dc.w	$6c23,$6b4a
	dc.w	$6a6c,$698b
	dc.w	$68a5,$67bc
	dc.w	$66ce,$65dd
	dc.w	$64e7,$63ee
	dc.w	$62f1,$61f0
	dc.w	$60eb,$5fe2
	dc.w	$5ed6,$5dc6
	dc.w	$5cb3,$5b9c
	dc.w	$5a81,$5963			; skip if beyond line 90
	dc.w	$5842,$571d
	dc.w	$55f4,$54c9
	dc.w	$539a,$5268
	dc.w	$5133,$4ffa
	dc.w	$4ebf,$4d80
	dc.w	$4c3f,$4afa
	dc.w	$49b3,$4869			; skip if beyond line 73
	dc.w	$471c,$45cc
	dc.w	$447a,$4325
	dc.w	$41cd,$4073			; skip if beyond line 65
	dc.w	$3f16,$3db7
	dc.w	$3c56,$3af2
	dc.w	$398c,$3824
	dc.w	$36b9,$354d			; skip if beyond line 54
	dc.w	$33de,$326d
	dc.w	$30fb,$2f86
	dc.w	$2e10,$2c98
	dc.w	$2b1e,$29a3
	dc.w	$2826,$26a7
	dc.w	$2527,$23a6
	dc.w	$2223,$209f			; skip if beyond line 34
	dc.w	$1f19,$1d93			; skip if beyond line 31
	dc.w	$1c0b,$1a82
	dc.w	$18f8,$176d
	dc.w	$15e1,$1455			; skip if beyond line 21
	dc.w	$12c7,$1139			; skip if beyond line 18
	dc.w	$0fab,$0e1b			; skip if beyond line 15
	dc.w	$0c8b,$0afb			; skip if beyond line 12
	dc.w	$96a,$07d9
	dc.w	$0647,$04b6
	dc.w	$324,$0192
	dc.w	BLTDDAT,$fe6d
	dc.w	$fcdb,$fb49			; skip if beyond line 252
	dc.w	$f9b8,$f826
	dc.w	$f695,$f504
	dc.w	$f374,$f1e4
	dc.w	$f054,$eec6
	dc.w	$ed38,$ebaa
	dc.w	$ea1e,$e892
	dc.w	$e707,$e57d			; skip if beyond line 231
	dc.w	$e3f4,$e26c
	dc.w	$e0e6,$df60
	dc.w	$dddc,$dc59
	dc.w	$dad8,$d958
	dc.w	$d7d9,$d65c
	dc.w	$d4e1,$d367			; skip if beyond line 212
	dc.w	$d1ef,$d079			; skip if beyond line 209
	dc.w	$cf04,$cd92
	dc.w	$cc21,$cab2
	dc.w	$c946,$c7db
	dc.w	$c673,$c50d			; skip if beyond line 198
	dc.w	$c3a9,$c248
	dc.w	$c0e9,$bf8c
	dc.w	$be32,$bcda
	dc.w	$bb85,$ba33			; skip if beyond line 187
	dc.w	$b8e3,$b796
	dc.w	$b64c,$b505
	dc.w	$b3c0,$b27f
	dc.w	$b140,$b005
	dc.w	$aecc,$ad97
	dc.w	$ac65,$ab36
	dc.w	$aa0b,$a8e2
	dc.w	$a7bd,$a69c
	dc.w	$a57e,$a463
	dc.w	$a34c,$a239
	dc.w	$a129,$a01d			; skip if beyond line 161
	dc.w	$9f14,$9e0f
	dc.w	$9d0e,$9c11
	dc.w	$9b18,$9a22
	dc.w	$9931,$9843			; skip if beyond line 153
	dc.w	$975a,$9674
	dc.w	$9593,$94b5			; skip if beyond line 149
	dc.w	$93dc,$9307
	dc.w	$9236,$916a
	dc.w	$90a1,$8fdd			; skip if beyond line 144
	dc.w	$8f1e,$8e62
	dc.w	$8dab,$8cf9			; skip if beyond line 141
	dc.w	$8c4a,$8ba1
	dc.w	$8afc,$8a5b
	dc.w	$89bf,$8927			; skip if beyond line 137
	dc.w	$8894,$8806
	dc.w	$877c,$86f7
	dc.w	$8676,$85fb
	dc.w	$8583,$8511			; skip if beyond line 133
	dc.w	$84a3,$843b			; skip if beyond line 132
	dc.w	$83d6,$8377
	dc.w	$831d,$82c7			; skip if beyond line 131
	dc.w	$8276,$822a
	dc.w	$81e3,$81a1			; skip if beyond line 129
	dc.w	$8163,$812b			; skip if beyond line 129
	dc.w	$80f7,$80c8
	dc.w	$809e,$8079
	dc.w	$8059,$803e
	dc.w	$8028,$8017
	dc.w	$800a,$8003
	dc.w	$8001,$8003			; skip if beyond line 128
	dc.w	$800a,$8017
	dc.w	$8028,$803e
	dc.w	$8059,$8079			; skip if beyond line 128
	dc.w	$809e,$80c8
	dc.w	$80f7,$812b			; skip if beyond line 128
	dc.w	$8163,$81a1			; skip if beyond line 129
	dc.w	$81e3,$822a
	dc.w	$8276,$82c7
	dc.w	$831d,$8377			; skip if beyond line 131
	dc.w	$83d6,$843b
	dc.w	$84a3,$8511			; skip if beyond line 132
	dc.w	$8583,$85fb			; skip if beyond line 133
	dc.w	$8676,$86f7
	dc.w	$877c,$8806
	dc.w	$8894,$8927
	dc.w	$89bf,$8a5b			; skip if beyond line 137
	dc.w	$8afc,$8ba1
	dc.w	$8c4a,$8cf9
	dc.w	$8dab,$8e62
	dc.w	$8f1e,$8fdd
	dc.w	$90a1,$916a
	dc.w	$9236,$9307
	dc.w	$93dc,$94b5
	dc.w	$9593,$9674
	dc.w	$975a,$9843
	dc.w	$9931,$9a22
	dc.w	$9b18,$9c11
	dc.w	$9d0e,$9e0f
	dc.w	$9f14,$a01d
	dc.w	$a129,$a239			; skip if beyond line 161
	dc.w	$a34c,$a463
	dc.w	$a57e,$a69c
	dc.w	$a7bd,$a8e2
	dc.w	$aa0b,$ab36
	dc.w	$ac65,$ad97			; skip if beyond line 172
	dc.w	$aecc,$b005
	dc.w	$b140,$b27f
	dc.w	$b3c0,$b505
	dc.w	$b64c,$b796
	dc.w	$b8e3,$ba33			; skip if beyond line 184
	dc.w	$bb85,$bcda
	dc.w	$be32,$bf8c
	dc.w	$c0e9,$c248
	dc.w	$c3a9,$c50d			; skip if beyond line 195
	dc.w	$c673,$c7db			; skip if beyond line 198
	dc.w	$c946,$cab2
	dc.w	$cc21,$cd92
	dc.w	$cf04,$d079
	dc.w	$d1ef,$d367			; skip if beyond line 209
	dc.w	$d4e1,$d65c
	dc.w	$d7d9,$d958
	dc.w	$dad8,$dc59
	dc.w	$dddc,$df60
	dc.w	$e0e6,$e26c
	dc.w	$e3f4,$e57d
	dc.w	$e707,$e892
	dc.w	$ea1e,$ebaa
	dc.w	$ed38,$eec6
	dc.w	$f054,$f1e4
	dc.w	$f374,$f504
	dc.w	$f695,$f826
	dc.w	$f9b8,$fb49
	dc.w	$fcdb,$fe6d			; skip if beyond line 252
	dc.w	BLTDDAT,$0192
	dc.w	$324,$04b6
	dc.w	$0647,$07d9			; skip if beyond line 6
	dc.w	$96a,$0afb
	dc.w	$0c8b,$0e1b			; skip if beyond line 12
	dc.w	$0fab,$1139			; skip if beyond line 15
	dc.w	$12c7,$1455			; skip if beyond line 18
	dc.w	$15e1,$176d			; skip if beyond line 21
	dc.w	$18f8,$1a82
	dc.w	$1c0b,$1d93			; skip if beyond line 28
	dc.w	$1f19,$209f			; skip if beyond line 31
	dc.w	$2223,$23a6
	dc.w	$2527,$26a7			; skip if beyond line 37
	dc.w	$2826,$29a3
	dc.w	$2b1e,$2c98
	dc.w	$2e10,$2f86
	dc.w	$30fb,$326d			; skip if beyond line 48
	dc.w	$33de,$354d
	dc.w	$36b9,$3824
	dc.w	$398c,$3af2
	dc.w	$3c56,$3db7
	dc.w	$3f16,$4073
	dc.w	$41cd,$4325			; skip if beyond line 65
	dc.w	$447a,$45cc
	dc.w	$471c,$4869
	dc.w	$49b3,$4afa
	dc.w	$4c3f,$4d80
	dc.w	$4ebf,$4ffa
	dc.w	$5133,$5268
	dc.w	$539a,$54c9
	dc.w	$55f4,$571d
	dc.w	$5842,$5963
	dc.w	$5a81,$5b9c
	dc.w	$5cb3,$5dc6
	dc.w	$5ed6,$5fe2
	dc.w	$60eb,$61f0
	dc.w	$62f1,$63ee
	dc.w	$64e7,$65dd			; skip if beyond line 100
	dc.w	$66ce,$67bc
	dc.w	$68a5,$698b			; skip if beyond line 104
	dc.w	$6a6c,$6b4a
	dc.w	$6c23,$6cf8
	dc.w	$6dc9,$6e95			; skip if beyond line 109
	dc.w	$6f5e,$7022
	dc.w	$70e1,$719d			; skip if beyond line 112
	dc.w	$7254,$7306
	dc.w	$73b5,$745e
	dc.w	$7503,$75a4
	dc.w	$7640,$76d8
	dc.w	$776b,$77f9			; skip if beyond line 119
	dc.w	$7883,$7908
	dc.w	$7989,$7a04
	dc.w	$7a7c,$7aee
	dc.w	$7b5c,$7bc4
	dc.w	$7c29,$7c88
	dc.w	$7ce2,$7d38
	dc.w	$7d89,$7dd5			; skip if beyond line 125
	dc.w	$7e1c,$7e5e
	dc.w	$7e9c,$7ed4
	dc.w	$7f08,$7f37
	dc.w	$7f61,$7f86
	dc.w	$7fa6,$7fc1
	dc.w	$7fd7,$7fe8
	dc.w	$7ff5,$7ffc

*----------------------------------------------------------------------------
* 512 steps, and a bit more.  1.15 format, but only half the size: two are added.
*----------------------------------------------------------------------------
SwingSine:
	dc.w	$0000,$00c9,$0192,$025b,$0323,$03ec,$04b5,$057d
	dc.w	$0645,$070d,$07d5,$089c,$0964,$0a2a,$0af1,$0bb6
	dc.w	$0c7c,$0d41,$0e05,$0ec9,$0f8c,$104f,$1111,$11d3
	dc.w	$1294,$1354,$1413,$14d1,$158f,$164c,$1708,$17c3
	dc.w	$187d,$1937,$19ef,$1aa6,$1b5d,$1c12,$1cc6,$1d79
	dc.w	$1e2b,$1edc,$1f8b,$2039,$20e7,$2192,$223d,$22e6
	dc.w	$238e,$2434,$24da,$257d,$261f,$26c0,$275f,$27fd
	dc.w	$2899,$2934,$29cd,$2a65,$2afa,$2b8e,$2c21,$2cb2
	dc.w	$2d41,$2dce,$2e5a,$2ee3,$2f6b,$2ff1,$3076,$30f8
	dc.w	$3179,$31f7,$3274,$32ee,$3367,$33de,$3453,$34c6
	dc.w	$3536,$35a5,$3612,$367c,$36e5,$374b,$37af,$3811
	dc.w	$3871,$38cf,$392a,$3983,$39da,$3a2f,$3a82,$3ad2
	dc.w	$3b20,$3b6c,$3bb6,$3bfd,$3c42,$3c84,$3cc5,$3d02
	dc.w	$3d3e,$3d77,$3dae,$3de2,$3e14,$3e44,$3e71,$3e9c
	dc.w	$3ec5,$3eeb,$3f0e,$3f2f,$3f4e,$3f6a,$3f84,$3f9c
	dc.w	$3fb1,$3fc3,$3fd3,$3fe1,$3fec,$3ff4,$3ffb,$3ffe
	dc.w	$3fff,$3ffe,$3ffb,$3ff4,$3fec,$3fe1,$3fd3,$3fc3
	dc.w	$3fb1,$3f9c,$3f84,$3f6a,$3f4e,$3f2f,$3f0e,$3eeb
	dc.w	$3ec5,$3e9c,$3e71,$3e44,$3e14,$3de2,$3dae,$3d77
	dc.w	$3d3e,$3d02,$3cc5,$3c84,$3c42,$3bfd,$3bb6,$3b6c
	dc.w	$3b20,$3ad2,$3a82,$3a2f,$39da,$3983,$392a,$38cf
	dc.w	$3871,$3811,$37af,$374b,$36e5,$367c,$3612,$35a5
	dc.w	$3536,$34c6,$3453,$33de,$3367,$32ee,$3274,$31f7
	dc.w	$3179,$30f8,$3076,$2ff1,$2f6b,$2ee3,$2e5a,$2dce
	dc.w	$2d41,$2cb2,$2c21,$2b8e,$2afa,$2a65,$29cd,$2934
	dc.w	$2899,$27fd,$275f,$26c0,$261f,$257d,$24da,$2434
	dc.w	$238e,$22e6,$223d,$2192,$20e7,$2039,$1f8b,$1edc
	dc.w	$1e2b,$1d79,$1cc6,$1c12,$1b5d,$1aa6,$19ef,$1937
	dc.w	$187d,$17c3,$1708,$164c,$158f,$14d1,$1413,$1354
	dc.w	$1294,$11d3,$1111,$104f,$0f8c,$0ec9,$0e05,$0d41
	dc.w	$0c7c,$0bb6,$0af1,$0a2a,$0964,$089c,$07d5,$070d
	dc.w	$0645,$057d,$04b5,$03ec,$0323,$025b,$0192,$00c9
	dc.w	$0000,$ff36,$fe6d,$fda4,$fcdc,$fc13,$fb4a,$fa82
	dc.w	$f9ba,$f8f2,$f82a,$f763,$f69b,$f5d5,$f50e,$f449
	dc.w	$f383,$f2be,$f1fa,$f136,$f073,$efb0,$eeee,$ee2c
	dc.w	$ed6b,$ecab,$ebec,$eb2e,$ea70,$e9b3,$e8f7,$e83c
	dc.w	$e782,$e6c8,$e610,$e559,$e4a2,$e3ed,$e339,$e286
	dc.w	$e1d4,$e123,$e074,$dfc6,$df18,$de6d,$ddc2,$dd19
	dc.w	$dc71,$dbcb,$db25,$da82,$d9e0,$d93f,$d8a0,$d802
	dc.w	$d766,$d6cb,$d632,$d59a,$d505,$d471,$d3de,$d34d
	dc.w	$d2be,$d231,$d1a5,$d11c,$d094,$d00e,$cf89,$cf07
	dc.w	$ce86,$ce08,$cd8b,$cd11,$cc98,$cc21,$cbac,$cb39
	dc.w	$cac9,$ca5a,$c9ed,$c983,$c91a,$c8b4,$c850,$c7ee
	dc.w	$c78e,$c730,$c6d5,$c67c,$c625,$c5d0,$c57d,$c52d
	dc.w	$c4df,$c493,$c449,$c402,$c3bd,$c37b,$c33a,$c2fd
	dc.w	$c2c1,$c288,$c251,$c21d,$c1eb,$c1bb,$c18e,$c163
	dc.w	$c13a,$c114,$c0f1,$c0d0,$c0b1,$c095,$c07b,$c063
	dc.w	$c04e,$c03c,$c02c,$c01e,$c013,$c00b,$c004,$c001
	dc.w	$c000,$c001,$c004,$c00b,$c013,$c01e,$c02c,$c03c
	dc.w	$c04e,$c063,$c07b,$c095,$c0b1,$c0d0,$c0f1,$c114
	dc.w	$c13a,$c163,$c18e,$c1bb,$c1eb,$c21d,$c251,$c288
	dc.w	$c2c1,$c2fd,$c33a,$c37b,$c3bd,$c402,$c449,$c493
	dc.w	$c4df,$c52d,$c57d,$c5d0,$c625,$c67c,$c6d5,$c730
	dc.w	$c78e,$c7ee,$c850,$c8b4,$c91a,$c983,$c9ed,$ca5a
	dc.w	$cac9,$cb39,$cbac,$cc21,$cc98,$cd11,$cd8b,$ce08
	dc.w	$ce86,$cf07,$cf89,$d00e,$d094,$d11c,$d1a5,$d231
	dc.w	$d2be,$d34d,$d3de,$d471,$d505,$d59a,$d632,$d6cb
	dc.w	$d766,$d802,$d8a0,$d93f,$d9e0,$da82,$db25,$dbcb
	dc.w	$dc71,$dd19,$ddc2,$de6d,$df18,$dfc6,$e074,$e123
	dc.w	$e1d4,$e286,$e339,$e3ed,$e4a2,$e559,$e610,$e6c8
	dc.w	$e782,$e83c,$e8f7,$e9b3,$ea70,$eb2e,$ebec,$ecab
	dc.w	$ed6b,$ee2c,$eeee,$efb0,$f073,$f136,$f1fa,$f2be
	dc.w	$f383,$f449,$f50e,$f5d5,$f69b,$f763,$f82a,$f8f2
	dc.w	$f9ba,$fa82,$fb4a,$fc13,$fcdc,$fda4,$fe6d,$ff36
NoSprite:					; empty sprite for all the lists
	dc.l	0

*----------------------------------------------------------------------------
* "A": 4 pairs of attached sprites, 64 * 64 pixels in 15 colours.
*----------------------------------------------------------------------------
SpritesA:
	incbin	"data/logos_a_sprites.bin"	; 2112 bytes
NameColours:					; purple, and then the three palettes
	dc.w	$0403
RinkColours:
	dc.w	$0ffe,$0eed,$0edc,$0dcb,$0ccb,$0bba,$0aa9,$0a98
	dc.w	$0998,$0987,$0976,$0866,$0755,$0507,$0505
AColours:
	dc.w	$0eff,$0dee,$0cde,$0bcd,$0bcc,$0abb,$09aa,$089a
	dc.w	$0899,$0789,$0679,$0668,$0557,$0705,$0505
DinkColours:
	dc.w	$0ffe,$0eed,$0edc,$0dcb,$0ccb,$0bba,$0aa9,$0a98
	dc.w	$0998,$0987,$0976,$0866,$0755,$0507,$0505
NamesBlack:
	ds.w	46
NamesPurple:
	dc.w	$0403,$0403,$0403,$0403,$0403,$0403,$0403,$0403
	dc.w	$0403,$0403,$0403,$0403,$0403,$0403,$0403
FadeRink:
	ds.w	195
FadeA:
	ds.w	195
FadeDink:
	ds.w	195
FadeOut:					; 15 * 46 colours
	ds.w	690
UnusedColours1:
	dc.w	$0000,$0ffc,$0efb,$0ef7,$0ee2,$0ed1,$0dc0,$0cb0
	dc.w	$0ba0,$0a90,$0980,$0780,$0670,$0560,$0360,$0150
	dc.w	$0040,$0030,$0eff,$0def,$0cde,$0bcd,$0abc,$09ab
	dc.w	$089a,$0789,$0678,$0567,$0456,$0345,$0234,$0123
UnusedColours2:
	dc.w	$0164,$0164,$0164,$0164,$0164,$0164,$0164,$0164
	dc.w	$0164,$0164,$0164,$0164,$0164,$0164,$0164,$0164
	dc.w	$0164,$0164,$0164,$0164,$0164,$0164,$0164,$0164
	dc.w	$0164,$0164,$0164,$0164,$0164,$0164,$0164,$0164
FadeUnused:
	ds.w	512
BlindGfx:
	incbin	"data/logos_blind.bin"		; 340 bytes
BorderTop:					; 1 plane, 352 pixels
	incbin	"data/logos_border_top.bin"	; 5016 bytes
BorderBottom:
	incbin	"data/logos_border_bottom.bin"	; 2970 bytes
RinkGfx:					; 4 planes, 304 pixels
	incbin	"data/logos_rink.bin"		; 32528 bytes
DinkGfx:
	incbin	"data/logos_dink.bin"		; 21430 bytes
