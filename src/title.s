*----------------------------------------------------------------------------
* title.s - Title picture, un-pixelled
* The first picture, by Facet and Danny, comes out of a cloud of big pixels: the
* blocks shrink from 21*21 to 2*2 pixels while the colours fade in.
*
* HOW: for blocks of N*N, only every Nth line of the picture is treated.  The
* blitter ANDs it with a mask that has one bit out of N, so that one pixel per
* block survives, then smears that pixel to the right by ORing the screen with
* itself, shifted by 1, 2, 4... pixels: log2(N) passes instead of N.  The vertical
* doubling costs nothing at all: a copper list per block size plays with the
* modulos, -40 shows the same line again and +160 goes to the next one (the five
* planes are interleaved line by line).
*
* When it returns, d0 = picture and d1 = palette for the loader, which shows them
* while it reads the rest of the disk.
*----------------------------------------------------------------------------

	include	"hardware.i"

STEPS		equ	21		; steps of the effect
LINE		equ	40		; bytes per line of one plane

	org	$30000


Title:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr.w	WaitVBL
	move.l	#CL_Black,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.l	#CopperInt,VEC_LEVEL3.w
	move.w	#$87c0,DMACON(a6)		; enable BLITTER+COPPER+BITPLANE+MASTER+BLITHOG
	move.w	#$c010,INTENA(a6)		; enable COPER+INTEN
	lea	FadeTable,a0			; 21 palettes, black to picture
	lea	TitlePalette,a1
	lea	Black,a2
	moveq	#21,d0
	moveq	#32,d1
	bsr.s	MakeFade
	bsr.w	MakeCopLists			; copper lists for the 20 block sizes
	bsr.w	ShowTitle			; the effect itself
	move.w	#$10,INTENA(a6)			; interrupts COPER
	movem.l	(sp)+,d0-d7/a0-a6
	move.l	#TitlePicture,d0		; for the loader:
	move.l	#TitlePalette,d1		; picture and palette
	rts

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
* Make the 20 copper lists, d2 = 1 to 20: how often each line is repeated.
*----------------------------------------------------------------------------
MakeCopLists:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	CopListPtrs(pc),a5
	moveq	#1,d2
	moveq	#19,d7
.list
	move.l	(a5)+,a0
	movem.l	d0-d7/a0-a6,-(sp)
	bsr.s	MakeCopList
	movem.l	(sp)+,d0-d7/a0-a6
	addq.l	#1,d2
	dbf	d7,.list
	movem.l	(sp)+,d0-d7/a0-a6
	rts

*----------------------------------------------------------------------------
* One list.  Every block has one line of WAIT + modulos, d2 lines apart.
*----------------------------------------------------------------------------
MakeCopList:
	moveq	#40,d0				; first line of the display
	move.b	#0,Below255
.block
	bsr.w	SameLine			; modulo -40 for the lines of a block
	add.w	d2,d0
	tst.b	Below255			; line 256 passed already?
	bne.s	.repeat
	btst.l	#8,d0
	beq.s	.repeat
	move.l	#$ffe1fffe,(a0)+		; cross the end of line 255
	move.b	#$ff,Below255
.repeat
	cmpi.w	#$128,d0			; line 296: the bottom
	bge.s	.end
	bsr.s	NextLine			; last line: go to the next one
	addi.w	#1,d0
	tst.b	Below255
	bne.s	.check
	btst.l	#8,d0
	beq.s	.check
	move.l	#$ffe1fffe,(a0)+		; wait line 255
	move.b	#$ff,Below255
.check
	cmpi.w	#$128,d0
	bge.s	.end
	bra.s	.block
.end
; finish with a jump back to the common end: COP2LC = CL_TitleEnd, COPJMP2
	move.l	#CL_TitleEnd,d0
	move.w	#COP2LCH,(a0)+
	swap	d0
	move.w	d0,(a0)+
	move.w	#COP2LCL,(a0)+
	swap	d0
	move.w	d0,(a0)+
	move.w	#COPJMP2,(a0)+
	move.w	#0,(a0)+
	rts

*----------------------------------------------------------------------------
* WAIT for line d0, then show the next lines of the picture.
*----------------------------------------------------------------------------
NextLine:
	move.l	d0,d1
	andi.w	#$ff,d1
	ror.l	#8,d1				; line to the top byte
	ori.l	#$ffffe,d1
	move.l	d1,(a0)+
	move.w	#BPL1MOD,(a0)+
	move.w	#AUD0LCH,(a0)+			; + 4 lines: skip the other planes
	move.w	#BPL2MOD,(a0)+
	move.w	#AUD0LCH,(a0)+
	rts

*----------------------------------------------------------------------------
* WAIT for line d0, then repeat this line.
*----------------------------------------------------------------------------
SameLine:
	move.l	d0,d1
	andi.w	#$ff,d1
	ror.l	#8,d1
	ori.l	#$ffffe,d1
	move.l	d1,(a0)+
	move.w	#BPL1MOD,(a0)+
	move.w	#-40,(a0)+			; back to the start of the line
	move.w	#BPL2MOD,(a0)+
	move.w	#-40,(a0)+
	rts
Below255:					; the "line 255" WAIT was done
	dc.w	0
CopListPtrs:
	dc.l	CopList2
	dc.l	CopList3
	dc.l	CopList4
	dc.l	CopList5
	dc.l	CopList6
	dc.l	CopList7
	dc.l	CopList8
	dc.l	CopList9
	dc.l	CopList10
	dc.l	CopList11
	dc.l	CopList12
	dc.l	CopList13
	dc.l	CopList14
	dc.l	CopList15
	dc.l	CopList16
	dc.l	CopList17
	dc.l	CopList18
	dc.l	CopList19
	dc.l	CopList20
	dc.l	CopList21

*----------------------------------------------------------------------------
* Copper interrupt on line 46: counts the frames.
*----------------------------------------------------------------------------
CopperInt:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	CUSTOM,a6
	addq.l	#1,FrameCount
	move.w	#$10,INTREQ(a6)			; clear requests COPER
	movem.l	(sp)+,d0-d7/a0-a6
	rte
FrameCount:
	dc.l	0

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
* The effect: 21 steps of two frames.
*----------------------------------------------------------------------------
ShowTitle:
	bsr.s	WaitVBL
	move.l	#CL_Title,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	clr.l	FrameCount
	move.w	#20,Step			; from the biggest blocks down
.step
	bsr.s	WaitVBL
	move.w	Step,d0
	muls.w	#64,d0				; 64 bytes per palette
	lea	FadeTable(pc),a0
	add.l	d0,a0
	lea	TitleColours(pc),a1
	move.w	#31,d0
.colour
	move.w	(a0)+,(a1)
	addq.l	#4,a1
	dbf	d0,.colour
	bsr.w	DrawStep			; build the other screen
.wait
	cmpi.l	#2,FrameCount			; two frames per step
	blt.s	.wait
	clr.l	FrameCount
	subq.w	#1,Step
	bpl.s	.step
	bsr.w	WaitVBL
; last: the picture itself, without any doubling
	lea	TitlePlanes(pc),a0
	move.l	#TitlePicture,d0
	moveq	#4,d1
.plane
	move.w	d0,6(a0)
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	addi.l	#40,d0
	addq.l	#8,a0
	dbf	d1,.plane
	lea	TitleList,a0			; and an empty modulo list
	move.l	#CL_Plain,d0
	move.w	d0,6(a0)
	swap	d0
	move.w	d0,2(a0)
	rts
Black:
	ds.w	32
FadeTable:					; STEPS palettes, calculated
	ds.w	672

*----------------------------------------------------------------------------
* Swap the screens and the copper lists, then draw the screen of this step.
*----------------------------------------------------------------------------
DrawStep:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	WorkScreen(pc),d0		; double buffer
	move.l	ShowScreen(pc),WorkScreen
	move.l	d0,ShowScreen
	lea	TitlePlanes(pc),a0
	moveq	#4,d1
.plane
	move.w	d0,6(a0)
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	addi.l	#40,d0
	addq.l	#8,a0
	dbf	d1,.plane
	move.l	WorkList(pc),d0			; the list that belongs to it
	move.l	ShowList(pc),WorkList
	move.l	d0,ShowList
	lea	TitleList,a0
	move.w	d0,6(a0)
	swap	d0
	move.w	d0,2(a0)
	move.w	Step(pc),d0			; step number
	bpl.s	.ok
	moveq	#0,d0
.ok
	add.w	d0,d0
	add.w	d0,d0
	move.l	StepTable(pc,d0.w),a0		; jump table
	jsr	(a0)
	movem.l	(sp)+,d0-d7/a0-a6
	rts
StepTable:
	dc.l	Blocks2Last
	dc.l	Blocks2
	dc.l	Blocks3
	dc.l	Blocks4
	dc.l	Blocks5
	dc.l	Blocks6
	dc.l	Blocks7
	dc.l	Blocks8
	dc.l	Blocks9
	dc.l	Blocks10
	dc.l	Blocks11
	dc.l	Blocks12
	dc.l	Blocks13
	dc.l	Blocks14
	dc.l	Blocks15
	dc.l	Blocks16
	dc.l	Blocks17
	dc.l	Blocks18
	dc.l	Blocks19
	dc.l	Blocks20
	dc.l	Blocks21

*============================================================================
* One routine per block size, all alike: PickPixels copies one line out of N
* through the mask, then each blit doubles (or completes) the width of the pixels.
* A single routine with a table would have done, but everything is written out.
*============================================================================
Blocks2Last:
	move.l	WorkScreen(pc),a0		; 2*2 pixels
	lea	TitlePicture,a1
	lea	Mask2(pc),a2
	move.l	#400,d6
	moveq	#127,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$a014,BLTSIZE(a6)		; 640 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.l	#CopList2,WorkList
	move.w	#-1,Finished
	rts

Blocks2:
	move.l	WorkScreen(pc),a0		; 2*2 pixels
	lea	TitlePicture,a1
	lea	Mask2(pc),a2
	move.l	#400,d6
	moveq	#127,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$a014,BLTSIZE(a6)		; 640 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.l	#CopList2,WorkList
	rts

Blocks3:
	move.l	WorkScreen(pc),a0		; 3*3 pixels
	lea	TitlePicture,a1
	lea	Mask3(pc),a2
	move.l	#600,d6
	moveq	#85,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$6b94,BLTSIZE(a6)		; 430 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$fffe,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$6b94,BLTSIZE(a6)		; 430 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.l	#CopList3,WorkList
	rts

Blocks4:
	move.l	WorkScreen(pc),a0		; 4*4 pixels
	lea	TitlePicture,a1
	lea	Mask4(pc),a2
	move.l	#800,d6
	moveq	#63,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$5014,BLTSIZE(a6)		; 320 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$fffc,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$5014,BLTSIZE(a6)		; 320 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.l	#CopList4,WorkList
	rts

Blocks5:
	move.l	WorkScreen(pc),a0		; 5*5 pixels
	lea	TitlePicture,a1
	lea	Mask5(pc),a2
	move.l	#1000,d6
	moveq	#51,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$4114,BLTSIZE(a6)		; 260 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$fffc,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$4114,BLTSIZE(a6)		; 260 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$fffe,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$4114,BLTSIZE(a6)		; 260 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.l	#CopList5,WorkList
	rts

Blocks6:
	move.l	WorkScreen(pc),a0		; 6*6 pixels
	lea	TitlePicture,a1
	lea	Mask6(pc),a2
	move.l	#1200,d6
	moveq	#42,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$35d4,BLTSIZE(a6)		; 215 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$fffc,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$35d4,BLTSIZE(a6)		; 215 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$fffc,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$35d4,BLTSIZE(a6)		; 215 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.l	#CopList6,WorkList
	rts

Blocks7:
	move.l	WorkScreen(pc),a0		; 7*7 pixels
	lea	TitlePicture,a1
	lea	Mask7(pc),a2
	move.l	#1400,d6
	moveq	#36,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$2e54,BLTSIZE(a6)		; 185 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$2e54,BLTSIZE(a6)		; 185 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$3dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>3
	move.w	#$fff8,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$2e54,BLTSIZE(a6)		; 185 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.l	#CopList7,WorkList
	rts

Blocks8:
	move.l	WorkScreen(pc),a0		; 8*8 pixels
	lea	TitlePicture,a1
	lea	Mask8(pc),a2
	move.l	#1600,d6
	moveq	#31,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$2814,BLTSIZE(a6)		; 160 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$2814,BLTSIZE(a6)		; 160 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$4dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>4
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$2814,BLTSIZE(a6)		; 160 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.l	#CopList8,WorkList
	rts

Blocks9:
	move.l	WorkScreen(pc),a0		; 9*9 pixels
	lea	TitlePicture,a1
	lea	Mask9(pc),a2
	move.l	#1800,d6
	moveq	#28,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$2454,BLTSIZE(a6)		; 145 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$2454,BLTSIZE(a6)		; 145 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$4dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>4
	move.w	#$fff0,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$2454,BLTSIZE(a6)		; 145 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$fffe,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$2454,BLTSIZE(a6)		; 145 lines x 20 words
.wblit4
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit4
	move.l	#CopList9,WorkList
	rts

Blocks10:
	move.l	WorkScreen(pc),a0		; 10*10 pixels
	lea	TitlePicture,a1
	lea	Mask10(pc),a2
	move.l	#2000,d6
	moveq	#25,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$2094,BLTSIZE(a6)		; 130 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$2094,BLTSIZE(a6)		; 130 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$4dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>4
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$2094,BLTSIZE(a6)		; 130 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$2094,BLTSIZE(a6)		; 130 lines x 20 words
.wblit4
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit4
	move.l	#CopList10,WorkList
	rts

Blocks11:
	move.l	WorkScreen(pc),a0		; 11*11 pixels
	lea	TitlePicture,a1
	lea	Mask11(pc),a2
	move.l	#2200,d6
	moveq	#23,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$fffe,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1e14,BLTSIZE(a6)		; 120 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$fffe,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1e14,BLTSIZE(a6)		; 120 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$4dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>4
	move.w	#$fffe,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1e14,BLTSIZE(a6)		; 120 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.w	#$3dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>3
	move.w	#$fffe,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1e14,BLTSIZE(a6)		; 120 lines x 20 words
.wblit4
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit4
	move.l	#CopList11,WorkList
	rts

Blocks12:
	move.l	WorkScreen(pc),a0		; 12*12 pixels
	lea	TitlePicture,a1
	lea	Mask12(pc),a2
	move.l	#2400,d6
	moveq	#21,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1b94,BLTSIZE(a6)		; 110 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1b94,BLTSIZE(a6)		; 110 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$4dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>4
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1b94,BLTSIZE(a6)		; 110 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.w	#$4dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>4
	move.w	#$fff0,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1b94,BLTSIZE(a6)		; 110 lines x 20 words
.wblit4
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit4
	move.l	#CopList12,WorkList
	rts

Blocks13:
	move.l	WorkScreen(pc),a0		; 13*13 pixels
	lea	TitlePicture,a1
	lea	Mask13(pc),a2
	move.l	#2600,d6
	moveq	#19,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1914,BLTSIZE(a6)		; 100 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1914,BLTSIZE(a6)		; 100 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$4dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>4
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1914,BLTSIZE(a6)		; 100 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.w	#$5dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>5
	move.w	#$ffe0,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1914,BLTSIZE(a6)		; 100 lines x 20 words
.wblit4
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit4
	move.l	#CopList13,WorkList
	rts

Blocks14:
	move.l	WorkScreen(pc),a0		; 14*14 pixels
	lea	TitlePicture,a1
	lea	Mask14(pc),a2
	move.l	#2800,d6
	moveq	#18,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$17d4,BLTSIZE(a6)		; 95 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$17d4,BLTSIZE(a6)		; 95 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$4dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>4
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$17d4,BLTSIZE(a6)		; 95 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.w	#$6dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>6
	move.w	#$ffc0,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$17d4,BLTSIZE(a6)		; 95 lines x 20 words
.wblit4
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit4
	move.l	#CopList14,WorkList
	rts

Blocks15:
	move.l	WorkScreen(pc),a0		; 15*15 pixels
	lea	TitlePicture,a1
	lea	Mask15(pc),a2
	move.l	#3000,d6
	moveq	#17,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1694,BLTSIZE(a6)		; 90 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1694,BLTSIZE(a6)		; 90 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$4dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>4
	move.w	#$fff0,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1694,BLTSIZE(a6)		; 90 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.w	#$7dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>7
	move.w	#$ff80,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1694,BLTSIZE(a6)		; 90 lines x 20 words
.wblit4
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit4
	move.l	#CopList15,WorkList
	rts

Blocks16:
	move.l	WorkScreen(pc),a0		; 16*16 pixels
	lea	TitlePicture,a1
	lea	Mask16(pc),a2
	move.l	#3200,d6
	moveq	#15,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1414,BLTSIZE(a6)		; 80 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1414,BLTSIZE(a6)		; 80 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$4dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>4
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1414,BLTSIZE(a6)		; 80 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.w	#$8dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>8
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1414,BLTSIZE(a6)		; 80 lines x 20 words
.wblit4
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit4
	move.l	#CopList16,WorkList
	rts

Blocks17:
	move.l	WorkScreen(pc),a0		; 17*17 pixels
	lea	TitlePicture,a1
	lea	Mask17(pc),a2
	move.l	#3400,d6
	moveq	#14,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$12d4,BLTSIZE(a6)		; 75 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$12d4,BLTSIZE(a6)		; 75 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$4dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>4
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$12d4,BLTSIZE(a6)		; 75 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.w	#$8dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>8
	move.w	#$ff00,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$12d4,BLTSIZE(a6)		; 75 lines x 20 words
.wblit4
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit4
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$8000,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$12d4,BLTSIZE(a6)		; 75 lines x 20 words
.wblit5
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit5
	move.l	#CopList17,WorkList
	rts

Blocks18:
	move.l	WorkScreen(pc),a0		; 18*18 pixels
	lea	TitlePicture,a1
	lea	Mask18(pc),a2
	move.l	#3600,d6
	moveq	#13,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1194,BLTSIZE(a6)		; 70 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1194,BLTSIZE(a6)		; 70 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$4dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>4
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1194,BLTSIZE(a6)		; 70 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.w	#$8dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>8
	move.w	#$fe00,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1194,BLTSIZE(a6)		; 70 lines x 20 words
.wblit4
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit4
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#0,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1194,BLTSIZE(a6)		; 70 lines x 20 words
.wblit5
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit5
	move.l	#CopList18,WorkList
	rts

Blocks19:
	move.l	WorkScreen(pc),a0		; 19*19 pixels
	lea	TitlePicture,a1
	lea	Mask19(pc),a2
	move.l	#3800,d6
	moveq	#13,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1194,BLTSIZE(a6)		; 70 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1194,BLTSIZE(a6)		; 70 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$4dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>4
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1194,BLTSIZE(a6)		; 70 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.w	#$8dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>8
	move.w	#$fc00,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1194,BLTSIZE(a6)		; 70 lines x 20 words
.wblit4
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit4
	move.w	#$3dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>3
	move.w	#0,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1194,BLTSIZE(a6)		; 70 lines x 20 words
.wblit5
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit5
	move.l	#CopList19,WorkList
	rts

Blocks20:
	move.l	WorkScreen(pc),a0		; 20*20 pixels
	lea	TitlePicture,a1
	lea	Mask20(pc),a2
	move.l	#4000,d6
	moveq	#12,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1054,BLTSIZE(a6)		; 65 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1054,BLTSIZE(a6)		; 65 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$4dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>4
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1054,BLTSIZE(a6)		; 65 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.w	#$8dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>8
	move.w	#$f800,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1054,BLTSIZE(a6)		; 65 lines x 20 words
.wblit4
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit4
	move.w	#$4dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>4
	move.w	#0,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1054,BLTSIZE(a6)		; 65 lines x 20 words
.wblit5
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit5
	move.l	#CopList20,WorkList
	rts

Blocks21:
	move.l	WorkScreen(pc),a0		; 21*21 pixels
	lea	TitlePicture,a1
	lea	Mask21(pc),a2
	move.l	#4200,d6
	moveq	#12,d7
	bsr.w	PickPixels
	move.w	#$1dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>1
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1054,BLTSIZE(a6)		; 65 lines x 20 words
.wblit
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit
	move.w	#$2dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>2
	move.w	#$ffff,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1054,BLTSIZE(a6)		; 65 lines x 20 words
.wblit2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit2
	move.w	#$4dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>4
	move.w	#$fff0,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1054,BLTSIZE(a6)		; 65 lines x 20 words
.wblit3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit3
	move.w	#$8dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>8
	move.w	#$ffe0,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1054,BLTSIZE(a6)		; 65 lines x 20 words
.wblit4
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit4
	move.w	#$5dfc,BLTCON0(a6)		; channels ABD, D=A OR B A>>5
	move.w	#$ffe0,BLTALWM(a6)
	movem.l	a0-a2,BLTBPT(a6)
	move.w	#$1054,BLTSIZE(a6)		; 65 lines x 20 words
.wblit5
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wblit5
	move.l	#CopList21,WorkList
	rts

*----------------------------------------------------------------------------
* d7+1 times: one line of five planes, D = A AND B.  A = picture, B = mask.  Then set
* the registers up for the smearing, D = A>>n OR B on the whole screen.
*----------------------------------------------------------------------------
PickPixels:
	move.l	#$dc00000,BLTCON0(a6)		; channels ABD, D=A AND B
	move.l	#$ffffffff,BLTAFWM(a6)
	move.l	#0,BLTAMOD(a6)
	move.w	#0,BLTBMOD(a6)
.line
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.line
	move.l	a1,BLTAPT(a6)
	move.l	a2,BLTBPT(a6)
	move.l	a0,BLTDPT(a6)
	move.w	#$154,BLTSIZE(a6)		; 5 lines x 20 words
	lea	$c8(a0),a0			; 5 planes of 1 line
	add.l	d6,a1
	dbf	d7,.line
.done
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.done
	move.w	#0,BLTAMOD(a6)
	move.w	#0,BLTBMOD(a6)
	move.w	#0,BLTDMOD(a6)
	move.w	#0,BLTCON0(a6)			; channels none, D=0 (clear)
	move.w	#$ffff,BLTAFWM(a6)
	move.l	WorkScreen(pc),a0
	lea	(a0),a1				; a0-a2: B, A and D pointers
	lea	(a1),a2
	rts
Step:						; 20 to 0
	dc.w	0
Finished:
	dc.w	0
ShowScreen:
	dc.l	Screen1
WorkScreen:
	dc.l	Screen2
ShowList:
	dc.l	CL_Blank
WorkList:
	dc.l	CL_Blank

*----------------------------------------------------------------------------
* One bit out of N, for each block size; the same for the five planes.
*----------------------------------------------------------------------------
Mask2:
	rept	5
	dc.w	$aaaa,$aaaa,$aaaa,$aaaa,$aaaa,$aaaa,$aaaa,$aaaa,$aaaa,$aaaa
	dc.w	$aaaa,$aaaa,$aaaa,$aaaa,$aaaa,$aaaa,$aaaa,$aaaa,$aaaa,$aaaa
	endr
Mask3:
	rept	5
	dc.w	$9249,$2492,$4924,$9249,$2492,$4924,$9249,$2492,$4924,$9249
	dc.w	$2492,$4924,$9249,$2492,$4924,$9249,$2492,$4924,$9249,$2492
	endr
Mask4:
	rept	5
	dc.w	$8888,$8888,$8888,$8888,$8888,$8888,$8888,$8888,$8888,$8888
	dc.w	$8888,$8888,$8888,$8888,$8888,$8888,$8888,$8888,$8888,$8888
	endr
Mask5:
	rept	5
	dc.w	$8421,$0842,$1084,$2108,$4210,$8421,$0842,$1084,$2108,$4210
	dc.w	$8421,$0842,$1084,$2108,$4210,$8421,$0842,$1084,$2108,$4210
	endr
Mask6:
	rept	5
	dc.w	$8208,$2082,$0820,$8208,$2082,$0820,$8208,$2082,$0820,$8208
	dc.w	$2082,$0820,$8208,$2082,$0820,$8208,$2082,$0820,$8208,$2082
	endr
Mask7:
	rept	5
	dc.w	$8102,$0408,$1020,$4081,$0204,$0810,$2040,$8102,$0408,$1020
	dc.w	$4081,$0204,$0810,$2040,$8102,$0408,$1020,$4081,$0204,$0810
	endr
Mask8:
	rept	5
	dc.w	$8080,$8080,$8080,$8080,$8080,$8080,$8080,$8080,$8080,$8080
	dc.w	$8080,$8080,$8080,$8080,$8080,$8080,$8080,$8080,$8080,$8080
	endr
Mask9:
	rept	5
	dc.w	$8040,$2010,$0804,$0201,$0080,$4020,$1008,$0402,$0100,$8040
	dc.w	$2010,$0804,$0201,$0080,$4020,$1008,$0402,$0100,$8040,$2010
	endr
Mask10:
	rept	5
	dc.w	$8020,$0802,$0080,$2008,$0200,$8020,$0802,$0080,$2008,$0200
	dc.w	$8020,$0802,$0080,$2008,$0200,$8020,$0802,$0080,$2008,$0200
	endr
Mask11:
	rept	5
	dc.w	$8010,$0200,$4008,$0100,$2004,$0080,$1002,$0040,$0801,$0020
	dc.w	$0400,$8010,$0200,$4008,$0100,$2004,$0080,$1002,$0040,$0801
	endr
Mask12:
	rept	5
	dc.w	$8008,$0080,$0800,$8008,$0080,$0800,$8008,$0080,$0800,$8008
	dc.w	$0080,$0800,$8008,$0080,$0800,$8008,$0080,$0800,$8008,$0080
	endr
Mask13:
	rept	5
	dc.w	$8004,$0020,$0100,$0800,$4002,$0010,$0080,$0400,$2001,$0008
	dc.w	$0040,$0200,$1000,$8004,$0020,$0100,$0800,$4002,$0010,$0080
	endr
Mask14:
	rept	5
	dc.w	$8002,$0008,$0020,$0080,$0200,$0800,$2000,$8002,$0008,$0020
	dc.w	$0080,$0200,$0800,$2000,$8002,$0008,$0020,$0080,$0200,$0800
	endr
Mask15:
	rept	5
	dc.w	$8001,$0002,$0004,$0008,$0010,$0020,$0040,$0080,$0100,$0200
	dc.w	$0400,$0800,$1000,$2000,$4000,$8001,$0002,$0004,$0008,$0010
	endr
Mask16:
	rept	5
	dc.w	$8000,$8000,$8000,$8000,$8000,$8000,$8000,$8000,$8000,$8000
	dc.w	$8000,$8000,$8000,$8000,$8000,$8000,$8000,$8000,$8000,$8000
	endr
Mask17:
	rept	5
	dc.w	$8000,$4000,$2000,$1000,$0800,$0400,$0200,$0100,$0080,$0040
	dc.w	$0020,$0010,$0008,$0004,$0002,$0001,$0000,$8000,$4000,$2000
	endr
Mask18:
	rept	5
	dc.w	$8000,$2000,$0800,$0200,$0080,$0020,$0008,$0002,$0000,$8000
	dc.w	$2000,$0800,$0200,$0080,$0020,$0008,$0002,$0000,$8000,$2000
	endr
Mask19:
	rept	5
	dc.w	$8000,$1000,$0200,$0040,$0008,$0001,$0000,$2000,$0400,$0080
	dc.w	$0010,$0002,$0000,$4000,$0800,$0100,$0020,$0004,$0000,$8000
	endr
Mask20:
	rept	5
	dc.w	$8000,$0800,$0080,$0008,$0000,$8000,$0800,$0080,$0008,$0000
	dc.w	$8000,$0800,$0080,$0008,$0000,$8000,$0800,$0080,$0008,$0000
	endr
Mask21:
	rept	5
	dc.w	$8000,$0400,$0020,$0001,$0000,$0800,$0040,$0002,$0000,$1000
	dc.w	$0080,$0004,$0000,$2000,$0100,$0008,$0000,$4000,$0200,$0010
	endr
CL_Black:
	dc.w	COLOR00,$0000
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	FMODE,$0000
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
CL_Title:
	dc.w	DIWSTRT,$2881
	dc.w	DIWSTOP,$28c1
	dc.w	DDFSTRT,$0038
	dc.w	DDFSTOP,$00d0
	dc.w	BPL1MOD,$00a0
	dc.w	BPL2MOD,$00a0
	dc.w	BPLCON0,$5200			; 5 bitplanes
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
	dc.w	$260f,$fffe			; wait line 38
	dc.w	COLOR00
TitleColours:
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
TitlePlanes:
	dc.w	BPL1PTH,Screen1>>16,BPL1PTL,Screen1&$ffff
	dc.w	BPL2PTH,(Screen1+40)>>16,BPL2PTL,(Screen1+40)&$ffff
	dc.w	BPL3PTH,(Screen1+80)>>16,BPL3PTL,(Screen1+80)&$ffff
	dc.w	BPL4PTH,(Screen1+120)>>16,BPL4PTL,(Screen1+120)&$ffff
	dc.w	BPL5PTH,(Screen1+160)>>16,BPL5PTL,(Screen1+160)&$ffff
TitleList:
	dc.w	COP2LCH,CL_Blank>>16,COP2LCL,CL_Blank&$ffff
	dc.w	COPJMP2,$0000
CL_TitleEnd:					; asks for the frame interrupt
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$ffff,$fffe			; end of list
NoSprite:
	dc.l	0
CL_Blank:					; shown before the first step: no picture
	dc.w	BPLCON0,$0200			; 0 bitplanes
CL_Plain:					; no doubling at all
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	COP2LCH,CL_TitleEnd>>16,COP2LCL,CL_TitleEnd&$ffff
	dc.w	COPJMP2,$0000
CopList2:					; room for the 20 lists: NOPs (moves to $1fe)
	dcb.l	799,$1fe0000
CopList3:
	dcb.l	541,$1fe0000
CopList4:
	dcb.l	415,$1fe0000
CopList5:
	dcb.l	337,$1fe0000
CopList6:
	dcb.l	283,$1fe0000
CopList7:
	dcb.l	247,$1fe0000
CopList8:
	dcb.l	223,$1fe0000
CopList9:
	dcb.l	199,$1fe0000
CopList10:
	dcb.l	181,$1fe0000
CopList11:
	dcb.l	169,$1fe0000
CopList12:
	dcb.l	157,$1fe0000
CopList13:
	dcb.l	145,$1fe0000
CopList14:
	dcb.l	139,$1fe0000
CopList15:
	dcb.l	133,$1fe0000
CopList16:
	dcb.l	127,$1fe0000
CopList17:
	dcb.l	121,$1fe0000
CopList18:
	dcb.l	115,$1fe0000
CopList19:
	dcb.l	109,$1fe0000
CopList20:
	dcb.l	103,$1fe0000
CopList21:
	dcb.l	103,$1fe0000
Screen1:					; two half height screens
	ds.w	12800
Screen2:
	ds.w	12800
TitlePalette:
	dc.w	$0000,$0fdd,$0fc9,$0fb8,$0fa7,$0e96,$0d85,$0c75
	dc.w	$0b64,$0a53,$0942,$0831,$0810,$0720,$0610,$0522
	dc.w	$0500,$0400,$0300,$0200,$0c96,$0a76,$0865,$0666
	dc.w	$0655,$0644,$0444,$0433,$0333,$0323,$0322,$0211
TitlePicture:					; 320*256, 5 planes interleaved
	incbin	"data/title_picture.bin"	; 51200 bytes
