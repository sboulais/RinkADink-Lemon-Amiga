*----------------------------------------------------------------------------
* plasma.s - Plasma in 4096 colours
*----------------------------------------------------------------------------

	include	"hardware.i"

SCREENB		equ	$63d62		; second screen, behind this part

	org	$3c000


*----------------------------------------------------------------------------
* A black square turns up, and it is the window for a plasma with a different COLOR00
* every 8 pixels.  The LEMON. logo stands beside it, in eight sprites.  At the end the square
* flies away, and the logo falls out of the screen.
*
* HOW: a "bitplane" is not needed at all.  The copper list has 31 MOVEs to COLOR00 for
* every display line, so the plasma is written right into the copper list.  60 rows of
* 4 lines and 31 columns are 1860 different colours, and each one has to be stored four
* times: in the same column of four lines.  That is done by the blitter with a
* constant in BLTADAT and only channel D switched on.  A blit of 1 word * 4 lines
* leaves BLTDPT right at the next row, so that all the CPU has to do for a block is
*
*       move.w  -(a0),d2            first wave
*       add.w   (a6)+,d2            + second wave
*       move.w  0(a3,d2.w),(a4)     colour -> BLTADAT
*       move.w  d5,(a5)             BLTSIZE: go
*
* 60 times in a row, without a loop and without waiting for the blitter: it is always ready
* before the next one starts.
*----------------------------------------------------------------------------
Plasma:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	d0,ExtMem			; where to find everything
	move.l	d1,FrameRoutine
	move.l	d2,FramePtr
	move.l	d3,UnpackPtr
	move.l	d4,DiskPtr
	move.l	d5,Unused
	bsr.w	WaitVBL
	move.l	#CL_Square,COP1LC(a6)		; list for the square
	move.w	d0,COPJMP1(a6)
	bsr.w	SquareComes			; square comes
	bsr.w	ShowPlasma			; plasma
	bsr.w	SquareLeaves			; square leaves
	movem.l	(sp)+,d0-d7/a0-a6
	rts
ExtMem:
	dc.l	0
FrameRoutine:
	dc.l	0
FramePtr:					; pointer to the frame counter
	dc.l	0
UnpackPtr:
	dc.l	0
DiskPtr:
	dc.l	0
Unused:						; d5 is not even set by the main program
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
* The square comes from the front, turning around.
*----------------------------------------------------------------------------
SquareComes:
	bsr.s	WaitVBL
	move.l	#CL_Square,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.w	#94,d7				; 95 frames
.frame
	bsr.s	WaitVBL
	bsr.w	DrawSquare
	addq.w	#3,Distance			; further away
	dbf	d7,.frame
	rts

*----------------------------------------------------------------------------
* The square flies up and away with a turn, and the logo falls down.
*----------------------------------------------------------------------------
SquareLeaves:
	move.w	#0,AngleSteps+4			; exactly the size of the window
	move.w	#$1fa,Distance
	move.w	#$200,AngleZ			; and upright
	bsr.w	WaitVBL
	bsr.w	DrawSquare			; both screens
	bsr.w	WaitVBL
	bsr.w	DrawSquare
	bsr.w	WaitVBL
	lea	CL_SpriteFirst,a1		; sprite colours are the same
	lea	CL_LeaveSprites,a2
	moveq	#15,d7
.colour
	move.w	(a1),(a2)
	addq.l	#4,a1
	addq.l	#4,a2
	dbf	d7,.colour
	move.b	LogoSprites+1,LogoX		; so is the position of the logo
	bsr.w	WaitVBL
	move.l	#CL_Leave,COP1LC(a6)		; now it is the square again
	move.w	d0,COPJMP1(a6)
	bsr.w	DrawSquare
	move.w	#2,AngleSteps+4			; turn slowly at first
	addq.w	#1,CentreX
	addq.w	#5,Distance
	bsr.w	WaitVBL
	bsr.w	DrawSquare
	move.w	#4,AngleSteps+4
	addq.w	#1,CentreX
	addq.w	#5,Distance
	move.w	#87,d7
	move.w	#6,AngleSteps+4			; 88 frames
.frame
	bsr.w	WaitVBL
	bsr.w	DrawSquare
	addq.w	#1,CentreX
	addq.w	#5,Distance
	addi.l	#$1234,SquareSpeed		; speed upwards, 16.16
	move.w	SquareSpeed(pc),d0
	sub.w	d0,CentreY
	subq.w	#1,LogoDelay			; the logo waits for 16 frames
	bne.s	.wait
	move.w	#1,LogoDelay
	addi.l	#$6789,LogoSpeed		; gravity
	move.w	LogoSpeed(pc),d0
	add.w	d0,LogoY
	cmpi.w	#$135,LogoY			; until it is below the screen
	ble.s	.control
	move.w	#$135,LogoY

*----------------------------------------------------------------------------
* Make the two control words of a sprite, 216 lines high.
*----------------------------------------------------------------------------
.control
	move.w	LogoY(pc),d0
	move.w	d0,d1
	addi.w	#216,d1				; VSTOP
	move.l	LogoPos(pc),d2
	cmpi.w	#255,d0				; bit 8 of VSTART
	ble.s	.low1
	bset.l	#2,d2
.low1
	cmpi.w	#255,d1				; bit 8 of VSTOP
	ble.s	.low2
	bset.l	#1,d2
.low2
	andi.l	#$ff,d0
	andi.l	#$ff,d1
	ror.l	#8,d0				; VSTART to the top byte,
	lsl.w	#8,d1				; VSTOP to the third
	or.l	d0,d2
	or.l	d1,d2
	move.l	d2,LogoControl
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.l	LogoControl(pc),d0
	move.l	d0,d1
	ori.b	#$80,d1				; attached sprite
	lea	LogoSprites,a0
	moveq	#3,d6
.pair
	move.l	d0,(a0)
	lea	$368(a0),a0			; next sprite
	move.l	d1,(a0)
	lea	$368(a0),a0
	addi.l	#$80000,d0			; 16 pixels to the right
	addi.l	#$80000,d1
	dbf	d6,.pair
	dbf	d7,.frame
	rts
SquareSpeed:					; 16.16
	dc.l	0
LogoDelay:
	dc.w	$0010
LogoSpeed:					; 16.16, starts with a little hop up
	dc.l	$fffba000
LogoY:
	dc.w	$003c
LogoControl:
	dc.l	$3cb81402
LogoPos:					; HSTART and the attach bit of the sprites
	ds.b	1
LogoX:
	ds.b	3

*----------------------------------------------------------------------------
* The plasma.  First in shades of grey, then coloured.
*----------------------------------------------------------------------------
ShowPlasma:
	bsr.w	WaitVBL
	move.l	#CL_Plasma,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.l	FramePtr,a2
	clr.l	(a2)
	lea	SpriteColours(pc),a0		; sprite colours: from black
	lea	SpriteFade(pc),a1
	bsr.w	MakeSpriteFade
.start
	cmpi.l	#2,(a2)
	blt.s	.start
	lea	SpriteFade(pc),a0
.step
	moveq	#1,d7				; two frames per step
.frame
	bsr.w	WaitVBL
	addq.b	#2,LogoSprites+1		; the logo moves to the right
	addq.b	#2,LogoSprites+873
	addq.b	#2,LogoSprites+1745
	addq.b	#2,LogoSprites+2617
	addq.b	#2,LogoSprites+3489
	addq.b	#2,LogoSprites+4361
	addq.b	#2,LogoSprites+5233
	addq.b	#2,LogoSprites+6105
	bsr.w	DrawPlasma			; next picture
	dbf	d7,.frame
	moveq	#14,d7				; COLOR17-31
	lea	CL_SpriteColours,a1
.colour
	move.w	(a0)+,(a1)
	addq.l	#4,a1
	dbf	d7,.colour
	cmpi.w	#-1,(a0)			; last palette?
	bne.s	.step
	moveq	#13,d7				; the logo moves on
.move
	bsr.w	WaitVBL
	addq.b	#2,LogoSprites+1
	addq.b	#2,LogoSprites+873
	addq.b	#2,LogoSprites+1745
	addq.b	#2,LogoSprites+2617
	addq.b	#2,LogoSprites+3489
	addq.b	#2,LogoSprites+4361
	addq.b	#2,LogoSprites+5233
	addq.b	#2,LogoSprites+6105
	bsr.w	DrawPlasma
	dbf	d7,.move
	move.w	#$15d,d7			; 350 frames in grey
.grey
	bsr.w	WaitVBL
	bsr.w	DrawPlasma
	dbf	d7,.grey
.colours
	moveq	#3,d7				; 4 frames per step
.hold
	bsr.w	WaitVBL
	bsr.w	DrawPlasma
	dbf	d7,.hold
	addi.l	#$caa,ColourPtr			; to a table with more colour
	cmpi.l	#LastColours,ColourPtr		; the last one?
	bne.s	.colours
	move.w	#$1df,d7			; 480 frames
.stay
	bsr.w	WaitVBL
	bsr.w	DrawPlasma
	dbf	d7,.stay
	lea	FlashColours,a0			; flash and a new background
.flash
	bsr.w	WaitVBL
	move.w	(a0)+,d0
	move.l	Lists2(pc),a1			; the last MOVE of all the lines:
	lea	$82(a1),a1			; colour of the right border
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	d0,BLTADAT(a6)			; a column of one word, filled
	move.l	a1,BLTDPT(a6)
	move.l	#$1f00000,BLTCON0(a6)		; with a constant
	move.l	#$ffffffff,BLTAFWM(a6)
	move.w	#$86,BLTDMOD(a6)
	move.w	#$3c01,BLTSIZE(a6)		; 240 lines
	move.w	d0,CL_Back3			; and the other places
	move.w	d0,CL_Back4
	move.w	d0,CL_Back1
	move.w	d0,CL_Back2
	move.w	d0,CL_Back5
	move.w	d0,CL_Back6
	bsr.w	DrawPlasma
	tst.w	(a0)
	bpl.s	.flash
.end
	bsr.w	WaitVBL
	bsr.w	DrawPlasma
	cmpi.l	#$7c0,ColourPos			; frames so far
	blt.s	.end
	rts
SpriteColours:
	dc.w	$0fff,$0eed,$0edb,$0dca,$0cca,$0cb9,$0ba8,$0b97
	dc.w	$0b87,$0a77,$0976,$0866,$0765,$0655,$0544
SpriteFade:					; 15 palettes of 15 colours
	ds.w	225
	dc.w	$ffff

*----------------------------------------------------------------------------
* Background: petrol -> white -> brown.  -1 = end.
*----------------------------------------------------------------------------
FlashColours:
	dc.w	$0566,$0899,$0bcc,$0fff,$0fff,$0eee,$0ddd,$0ddc
	dc.w	$0ccc,$0cbb,$0bba,$0aaa,$0a99,$0998,$0988,$0887
	dc.w	$0876,$0766,$0665,$0654,$0544,$0543,$0432,$0432
	dc.w	$ffff

*----------------------------------------------------------------------------
* One frame of the plasma.
*----------------------------------------------------------------------------
DrawPlasma:
	movem.l	d0-d7/a0-a6,-(sp)
	cmpi.l	#$900,ColourPos			; after 2304 frames only the
	bge.w	.count				; counter goes on
	move.l	Lists2(pc),d0			; swap the two copper lists
	move.l	Lists1(pc),Lists2
	move.l	d0,Lists1
	move.w	d0,CL_ListLo			; COP2LC in the list
	swap	d0
	move.w	d0,CL_ListHi
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.l	#$1f00000,BLTCON0(a6)		; only D: constant from BLTADAT
	move.l	#$ffffffff,BLTAFWM(a6)
	move.w	#$86,BLTDMOD(a6)		; next line: 136 bytes further
	lea	BLTADAT(a6),a4			; a4 = BLTADAT
	lea	BLTSIZE(a6),a5			; a5 = BLTSIZE
	lea	BLTDPT(a6),a6
	movem.l	WavePtrs(pc),a0-a1		; a0 and a1 = waves
	move.l	Lists2(pc),a2			; a2 = hidden copper list
	addq.l	#6,a2
	move.l	ColourPtr(pc),a3		; a3 = colours, they move on by a
	add.l	ColourPos(pc),a3		; word every second frame
	move.l	a3,d4
	bclr.l	#0,d4
	move.l	d4,a3
	move.w	#$3fe,d4
	move.w	#$101,d5			; 1 word * 4 lines
	moveq	#30,d7				; 31 columns
	movem.w	WavePos(pc),d0-d1		; move the waves
	addi.w	#-3,d0
	addi.w	#-2,d1
	movem.w	d0-d1,WavePos
	and.w	d4,d0
	and.w	d4,d1
	lea	0(a1,d1.w),a1			; wave from the left to the right
	addi.w	#2,WaveAdd1			; and one that changes the shape
	and.w	d4,WaveAdd1
.column
	move.l	a2,CUSTOM+BLTDPT		; top of the column
	move.l	a0,usp
	lea	0(a0,d0.w),a0
	lea	$190(a0),a0			; first wave: backwards
	move.w	(a1)+,d2			; value for the entire column
	move.l	a3,-(sp)
	lea	0(a3,d2.w),a3
	lea	Wave(pc),a6			; second wave: forwards
	lea	0(a6,d0.w),a6
	rept	1
	move.w	-(a0),d2
	endr
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.w	-(a0),d2
	add.w	(a6)+,d2
	move.w	0(a3,d2.w),(a4)
	move.w	d5,(a5)
	move.l	usp,a0
	move.l	(sp)+,a3
	add.w	WaveAdd2(pc),d0			; distort the next column
	and.w	d4,d0
	addq.l	#4,a2				; next MOVE
	dbf	d7,.column
.count
	addq.l	#1,ColourPos
	movem.l	(sp)+,d0-d7/a0-a6
	rts
	dc.w	0
WaveAdd1:
	dc.w	$0460
WaveAdd2:					; only the first one is used
	dc.w	$fffe,$0002,$fffc,$0000
WavePos:
	dc.w	$f970,$fba0
ColourPos:					; counts the frames, too
	dc.w	0
	dc.w	$0230
ColourPtr:					; current colour table
	dc.l	ColourTables
WavePtrs:
	dc.l	Wave
	dc.l	Wave
Lists1:						; copper lists: visible,
	dc.l	CL_List1
Lists2:						; hidden
	dc.l	CL_List2
Wave:						; 512 steps, and the start of it again
	dc.w	$0100,$0108,$0112,$011c,$0126,$0130,$013a,$0144
	dc.w	$014c,$0156,$015e,$0168,$0170,$017a,$0182,$018a
	dc.w	$0192,$019a,$01a2,$01aa,$01b0,$01b8,$01be,$01c4
	dc.w	$01ca,$01d0,$01d6,$01da,$01de,$01e4,$01e8,$01ec
	dc.w	$01ee,$01f2,$01f4,$01f8,$01fa,$01fa,$01fc,$01fe
	dc.w	$01fe,$01fe,$01fe,$01fe,$01fe,$01fe,$01fc,$01fc
	dc.w	$01fa,$01f8,$01f6,$01f4,$01f0,$01ee,$01ea,$01e8
	dc.w	$01e4,$01e0,$01dc,$01d8,$01d4,$01d0,$01cc,$01c8
	dc.w	$01c2,$01be,$01ba,$01b4,$01b0,$01aa,$01a6,$01a2
	dc.w	$019c,$0198,$0192,$018e,$018a,$0184,$0180,$017c
	dc.w	$0178,$0172,$016e,$016a,$0168,$0164,$0160,$015c
	dc.w	$015a,$0156,$0154,$0152,$014e,$014c,$014a,$0148
	dc.w	$0148,$0146,$0144,$0144,$0144,$0142,$0142,$0142
	dc.w	$0142,$0142,$0144,$0144,$0144,$0146,$0148,$0148
	dc.w	$014a,$014c,$014e,$0150,$0152,$0154,$0156,$015a
	dc.w	$015c,$015e,$0160,$0164,$0166,$016a,$016c,$016e
	dc.w	$0172,$0174,$0178,$017a,$017c,$0180,$0182,$0184
	dc.w	$0186,$0188,$018a,$018c,$018e,$0190,$0192,$0194
	dc.w	$0194,$0196,$0196,$0198,$0198,$0198,$0198,$0198
	dc.w	$0196,$0196,$0196,$0194,$0192,$0192,$0190,$018c
	dc.w	$018a,$0188,$0184,$0182,$017e,$017a,$0178,$0172
	dc.w	$016e,$016a,$0166,$0160,$015c,$0156,$0150,$014c
	dc.w	$0146,$0140,$013a,$0134,$012e,$0126,$0120,$011a
	dc.w	$0114,$010c,$0106,$00fe,$00f8,$00f2,$00ea,$00e4
	dc.w	$00de,$00d6,$00d0,$00ca,$00c4,$00be,$00b8,$00b2
	dc.w	$00ac,$00a6,$00a0,$009a,$0096,$0090,$008c,$0088
	dc.w	$0084,$0080,$007c,$0078,$0076,$0072,$0070,$006e
	dc.w	$006c,$006a,$0068,$0068,$0066,$0066,$0066,$0066
	dc.w	$0068,$0068,$006a,$006a,$006c,$006e,$0070,$0074
	dc.w	$0076,$007a,$007e,$0082,$0086,$008a,$008e,$0094
	dc.w	$0098,$009e,$00a4,$00a8,$00ae,$00b4,$00bc,$00c2
	dc.w	$00c8,$00ce,$00d6,$00dc,$00e4,$00ea,$00f0,$00f8
	dc.w	$0100,$0106,$010e,$0114,$011a,$0122,$0128,$0130
	dc.w	$0136,$013c,$0142,$014a,$0150,$0156,$015a,$0160
	dc.w	$0166,$016a,$0170,$0174,$0178,$017c,$0180,$0184
	dc.w	$0188,$018a,$018e,$0190,$0192,$0194,$0194,$0196
	dc.w	$0196,$0198,$0198,$0198,$0198,$0196,$0196,$0194
	dc.w	$0192,$0190,$018e,$018c,$0188,$0186,$0182,$017e
	dc.w	$017a,$0176,$0172,$016e,$0168,$0164,$015e,$0158
	dc.w	$0152,$014c,$0146,$0140,$013a,$0134,$012e,$0128
	dc.w	$0120,$011a,$0114,$010c,$0106,$0100,$00f8,$00f2
	dc.w	$00ea,$00e4,$00de,$00d8,$00d0,$00ca,$00c4,$00be
	dc.w	$00b8,$00b2,$00ae,$00a8,$00a2,$009e,$0098,$0094
	dc.w	$0090,$008c,$0086,$0084,$0080,$007c,$007a,$0076
	dc.w	$0074,$0072,$006e,$006c,$006c,$006a,$0068,$0068
	dc.w	$0068,$0066,$0066,$0066,$0066,$0066,$0068,$0068
	dc.w	$006a,$006a,$006c,$006e,$0070,$0072,$0074,$0076
	dc.w	$0078,$007a,$007c,$007e,$0082,$0084,$0086,$008a
	dc.w	$008c,$0090,$0092,$0094,$0098,$009a,$009e,$00a0
	dc.w	$00a2,$00a4,$00a8,$00aa,$00ac,$00ae,$00b0,$00b2
	dc.w	$00b4,$00b6,$00b6,$00b8,$00ba,$00ba,$00ba,$00bc
	dc.w	$00bc,$00bc,$00bc,$00bc,$00ba,$00ba,$00ba,$00b8
	dc.w	$00b6,$00b6,$00b4,$00b2,$00b0,$00ac,$00aa,$00a8
	dc.w	$00a4,$00a2,$009e,$009a,$0096,$0094,$0090,$008c
	dc.w	$0086,$0082,$007e,$007a,$0074,$0070,$006c,$0066
	dc.w	$0062,$005c,$0058,$0054,$004e,$004a,$0044,$0040
	dc.w	$003c,$0036,$0032,$002e,$002a,$0026,$0022,$001e
	dc.w	$001a,$0016,$0014,$0010,$000e,$000a,$0008,$0006
	dc.w	$0004,$0002,$0002,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0002,$0004,$0004,$0006,$000a,$000c
	dc.w	$0010,$0012,$0016,$001a,$0020,$0024,$0028,$002e
	dc.w	$0034,$003a,$0040,$0046,$004e,$0054,$005c,$0064
	dc.w	$006c,$0074,$007c,$0084,$008e,$0096,$00a0,$00a8
	dc.w	$00b2,$00ba,$00c4,$00ce,$00d8,$00e2,$00ec,$00f6
	dc.w	$0100,$0108,$0112,$011c,$0126,$0130,$013a,$0144
	dc.w	$014c,$0156,$015e,$0168,$0170,$017a,$0182,$018a
	dc.w	$0192,$019a,$01a2,$01aa,$01b0,$01b8,$01be,$01c4
	dc.w	$01ca,$01d0,$01d6,$01da,$01de,$01e4,$01e8,$01ec
	dc.w	$01ee,$01f2,$01f4,$01f8,$01fa,$01fa,$01fc,$01fe
	dc.w	$01fe,$01fe,$01fe,$01fe,$01fe,$01fe,$01fc,$01fc
	dc.w	$01fa,$01f8,$01f6,$01f4,$01f0,$01ee,$01ea,$01e8
	dc.w	$01e4,$01e0,$01dc,$01d8,$01d4,$01d0,$01cc,$01c8
	dc.w	$01c2,$01be,$01ba,$01b4,$01b0,$01aa,$01a6,$01a2
	dc.w	$019c,$0198,$0192,$018e,$018a,$0184,$0180,$017c
	dc.w	$0178,$0172,$016e,$016a,$0168,$0164,$0160,$015c
	dc.w	$015a,$0156,$0154,$0152,$014e,$014c,$014a,$0148
	dc.w	$0148,$0146,$0144,$0144,$0144,$0142,$0142,$0142
	dc.w	$0142,$0142,$0144,$0144,$0144,$0146,$0148,$0148
	dc.w	$014a,$014c,$014e,$0150,$0152,$0154,$0156,$015a
	dc.w	$015c,$015e,$0160,$0164,$0166,$016a,$016c,$016e
	dc.w	$0172,$0174,$0178,$017a,$017c,$0180,$0182,$0184
	dc.w	$0186,$0188,$018a,$018c,$018e,$0190,$0192,$0194
	dc.w	$0194,$0196,$0196,$0198,$0198,$0198,$0198,$0198
	dc.w	$0196,$0196,$0196,$0194,$0192,$0192,$0190,$018c
	dc.w	$018a,$0188,$0184,$0182,$017e,$017a,$0178,$0172
	dc.w	$016e,$016a,$0166,$0160,$015c,$0156,$0150,$014c
	dc.w	$0146,$0140,$013a,$0134,$012e,$0126,$0120,$011a
	dc.w	$0114,$010c,$0106,$00fe,$00f8,$00f2,$00ea,$00e4
	dc.w	$00de,$00d6,$00d0,$00ca,$00c4,$00be,$00b8,$00b2
	dc.w	$00ac,$00a6,$00a0,$009a,$0096,$0090,$008c,$0088
	dc.w	$0084,$0080,$007c,$0078,$0076,$0072,$0070,$006e
	dc.w	$006c,$006a,$0068,$0068,$0066,$0066,$0066,$0066
	dc.w	$0068,$0068,$006a,$006a,$006c,$006e,$0070,$0074
	dc.w	$0076,$007a,$007e,$0082,$0086,$008a,$008e,$0094
	dc.w	$0098,$009e,$00a4,$00a8,$00ae,$00b4,$00bc,$00c2
	dc.w	$00c8,$00ce,$00d6,$00dc,$00e4,$00ea,$00f0,$00f8
	dc.w	$0100,$0106,$010e,$0114,$011a,$0122,$0128,$0130
	dc.w	$0136,$013c,$0142,$014a,$0150,$0156,$015a,$0160
	dc.w	$0166,$016a,$0170,$0174,$0178,$017c,$0180,$0184
	dc.w	$0188,$018a,$018e,$0190,$0192,$0194,$0194,$0196
	dc.w	$0196,$0198,$0198,$0198,$0198,$0196,$0196,$0194
	dc.w	$0192,$0190,$018e,$018c,$0188,$0186,$0182,$017e
	dc.w	$017a,$0176,$0172,$016e,$0168,$0164,$015e,$0158
	dc.w	$0152,$014c,$0146,$0140,$013a,$0134,$012e,$0128
	dc.w	$0120,$011a,$0114,$010c,$0106,$0100,$00f8,$00f2
	dc.w	$00ea,$00e4,$00de,$00d8,$00d0,$00ca,$00c4,$00be
	dc.w	$00b8,$00b2,$00ae,$00a8,$00a2,$009e,$0098,$0094
	dc.w	$0090,$008c,$0086,$0084,$0080,$007c,$007a,$0076
	dc.w	$0074,$0072,$006e,$006c,$006c,$006a,$0068,$0068
	dc.w	$0068,$0066,$0066,$0066,$0066,$0066,$0068,$0068
	dc.w	$006a,$006a,$006c,$006e,$0070,$0072,$0074,$0076
	dc.w	$0078,$007a,$007c,$007e,$0082,$0084,$0086,$008a
	dc.w	$008c,$0090,$0092,$0094,$0098,$009a,$009e,$00a0
	dc.w	$00a2,$00a4,$00a8,$00aa,$00ac,$00ae,$00b0,$00b2
	dc.w	$00b4,$00b6,$00b6,$00b8,$00ba,$00ba,$00ba,$00bc
	dc.w	$00bc,$00bc,$00bc,$00bc,$00ba,$00ba,$00ba,$00b8
	dc.w	$00b6,$00b6,$00b4,$00b2,$00b0,$00ac,$00aa,$00a8
	dc.w	$00a4,$00a2,$009e,$009a,$0096,$0094,$0090,$008c
	dc.w	$0086,$0082,$007e,$007a,$0074,$0070,$006c,$0066
	dc.w	$0062,$005c,$0058,$0054,$004e,$004a,$0044,$0040
	dc.w	$003c,$0036,$0032,$002e,$002a,$0026,$0022,$001e
	dc.w	$001a,$0016,$0014,$0010,$000e,$000a,$0008,$0006
	dc.w	$0004,$0002,$0002,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0002,$0004,$0004,$0006,$000a,$000c
	dc.w	$0010,$0012,$0016,$001a,$0020,$0024,$0028,$002e
	dc.w	$0034,$003a,$0040,$0046,$004e,$0054,$005c,$0064
	dc.w	$006c,$0074,$007c,$0084,$008e,$0096,$00a0,$00a8
	dc.w	$00b2,$00ba,$00c4,$00ce,$00d8,$00e2,$00ec,$00f6

*----------------------------------------------------------------------------
* Fade 15 colours from black in 15 steps.  This one needs no DIVS: the steps of all the 16
* brightnesses are in a table.   a0 = colours, a1 = destination
*----------------------------------------------------------------------------
MakeSpriteFade:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	FadeTable(pc),a2
	moveq	#14,d7
.colour
	move.w	(a0),d0				; red
	andi.w	#$f00,d0
	lsr.w	#8,d0
	muls.w	#30,d0
	lea	0(a2,d0.w),a3
	move.l	a1,a4
	moveq	#14,d1
.red
	move.w	(a3)+,d0
	lsl.w	#8,d0
	or.w	d0,(a4)
	lea	$1e(a4),a4			; next palette
	dbf	d1,.red
	move.w	(a0),d0				; green
	andi.w	#$f0,d0
	lsr.w	#4,d0
	muls.w	#30,d0
	lea	0(a2,d0.w),a3
	move.l	a1,a4
	moveq	#14,d1
.green
	move.w	(a3)+,d0
	lsl.w	#4,d0
	or.w	d0,(a4)
	lea	$1e(a4),a4
	dbf	d1,.green
	move.w	(a0),d0				; blue
	andi.w	#$f,d0
	muls.w	#30,d0
	lea	0(a2,d0.w),a3
	move.l	a1,a4
	moveq	#14,d1
.blue
	move.w	(a3)+,d0
	or.w	d0,(a4)
	lea	$1e(a4),a4
	dbf	d1,.blue
	addq.l	#2,a0
	addq.l	#2,a1
	dbf	d7,.colour
	movem.l	(sp)+,d0-d7/a0-a6
	rts
FadeTable:					; 16 brightnesses, 15 steps
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0001,$0001,$0001,$0001,$0001,$0001,$0001,$0001
	dc.w	$0000,$0000,$0000,$0001,$0001,$0001,$0001,$0001,$0001,$0001,$0001,$0002,$0002,$0002,$0002
	dc.w	$0000,$0000,$0001,$0001,$0001,$0001,$0001,$0002,$0002,$0002,$0002,$0002,$0003,$0003,$0003
	dc.w	$0000,$0001,$0001,$0001,$0001,$0002,$0002,$0002,$0002,$0003,$0003,$0003,$0003,$0004,$0004
	dc.w	$0000,$0001,$0001,$0001,$0002,$0002,$0002,$0003,$0003,$0003,$0004,$0004,$0004,$0005,$0005
	dc.w	$0000,$0001,$0001,$0002,$0002,$0002,$0003,$0003,$0004,$0004,$0004,$0005,$0005,$0006,$0006
	dc.w	$0000,$0001,$0001,$0002,$0002,$0003,$0003,$0004,$0004,$0005,$0005,$0006,$0006,$0007,$0007
	dc.w	$0001,$0001,$0002,$0002,$0003,$0003,$0004,$0004,$0005,$0005,$0006,$0006,$0007,$0007,$0008
	dc.w	$0001,$0001,$0002,$0002,$0003,$0004,$0004,$0005,$0005,$0006,$0007,$0007,$0008,$0008,$0009
	dc.w	$0001,$0001,$0002,$0003,$0003,$0004,$0005,$0005,$0006,$0007,$0007,$0008,$0009,$0009,$000a
	dc.w	$0001,$0001,$0002,$0003,$0004,$0004,$0005,$0006,$0007,$0007,$0008,$0009,$0009,$000a,$000b
	dc.w	$0001,$0002,$0002,$0003,$0004,$0005,$0006,$0006,$0007,$0008,$0009,$0009,$000a,$000b,$000c
	dc.w	$0001,$0002,$0003,$0003,$0004,$0005,$0006,$0007,$0008,$0009,$0009,$000a,$000b,$000c,$000d
	dc.w	$0001,$0002,$0003,$0004,$0005,$0006,$0007,$0007,$0008,$0009,$000a,$000b,$000c,$000d,$000e
	dc.w	$0001,$0002,$0003,$0004,$0005,$0006,$0007,$0008,$0009,$000a,$000b,$000c,$000d,$000e,$000f

*----------------------------------------------------------------------------
* One frame of the square: two planes, the second one with only the edge.
*----------------------------------------------------------------------------
DrawSquare:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	Screen2(pc),d0			; swap the screens
	move.l	Screen1(pc),Screen2
	move.l	d0,Screen1
	move.l	d0,d1
	addq.l	#2,d1				; the other list is one word off
	move.w	d0,CL_Plane1Lo
	move.w	d1,CL_Leave1Lo
	swap	d0
	swap	d1
	move.w	d0,CL_Plane1Hi
	move.w	d1,CL_Leave1Hi
	swap	d0
	swap	d1
	addi.l	#$3020,d0			; second plane: + 280 lines
	addi.l	#$3020,d1
	move.w	d0,CL_Plane2Lo
	move.w	d1,CL_Leave2Lo
	swap	d0
	swap	d1
	move.w	d0,CL_Plane2Hi
	move.w	d1,CL_Leave2Hi
	swap	d0
	swap	d1
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	#0,BLTDMOD(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.l	Screen2,BLTDPT(a6)
	move.w	#$8c16,BLTSIZE(a6)		; both planes
	bsr.w	RotatePoints
	bsr.w	DrawPolygon
	bsr.w	FillScreen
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
	move.l	(a0)+,(a2)+
	move.l	(a0)+,(a2)+
	move.l	(a0)+,(a2)+
	move.l	d0,(a2)+			; the first point again
	moveq	#3,d7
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
	bsr.w	DrawLine			; for the filled plane
	bsr.w	DrawEdge			; and the white edge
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
* A complete line into the second plane: the white edge of the square.
*----------------------------------------------------------------------------
DrawEdge:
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
	move.w	d1,d4				; address = line table + x/8
	add.w	d4,d4
	move.w	0(a5,d4.w),d4
	ext.l	d4
	move.w	d0,d5
	asr.w	#3,d5
	add.w	d5,d4
	moveq	#0,d5				; octant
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
	add.l	Screen2(pc),d4			; + screen
	addi.l	#$3020,d4
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	d2,BLTAPTL(a6)
	sub.w	d3,d2
	addq.w	#1,d3				; d3 + 1 dots
	lsl.w	#6,d3
	ori.b	#2,d3
	movem.w	d1-d2,BLTBMOD(a6)
	move.b	#0,BLTCON1(a6)
	move.b	DrawEdgeOctants(pc,d5.w),BLTCON1+1(a6)
	move.w	DrawEdgeShifts(pc,d0.w),BLTCON0(a6)	; go: a normal line, not for filling
	move.l	d4,BLTCPT(a6)
	move.l	d4,BLTDPT(a6)
	move.w	d3,BLTSIZE(a6)
.none
	rts
DrawEdgeOctants:
	dc.b	$01,$41,$11,$51,$09,$49,$15,$55
DrawEdgeShifts:
	dc.w	$0aea,$1aea,$2aea,$3aea,$4aea,$5aea,$6aea,$7aea
	dc.w	$8aea,$9aea,$aaea,$baea,$caea,$daea,$eaea,$faea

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
	dc.w	$0004
AngleSteps:					; per frame
	dc.w	$0000,$0000,$fffc
Distance:
	dc.w	$00e3
CentreX:
	dc.w	$0099
CentreY:
	dc.w	$008c
Screen1:
	dc.l	SCREENB
Screen2:
	dc.l	ScreenA
AngleX:
	dc.w	0
AngleY:
	dc.w	0
AngleZ:
	dc.w	$0378
Points2D:					; x,y of 100 points
	ds.w	200
Polygon:					; the same, closed
	ds.w	200
Points:
	dc.w	$ff86,$ff88,$0000
	dc.w	$007a,$ff88,$0000
	dc.w	$007a,$0078,$0000
	dc.w	$ff86,$0078,$0000
PointPairs:					; lines as pairs of points: not used
	dc.w	$0000,$0004
	dc.w	$0004,$0008
	dc.w	$0008,$000c
	dc.w	$000c,$0000
	dc.w	$0000,$0004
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
* Plasma: a two-plane picture with nothing but the white frame in it.
*----------------------------------------------------------------------------
CL_Plasma:
	dc.w	DIWSTRT,$2f81
	dc.w	DIWSTOP,$21c1
	dc.w	DDFSTRT,$0038
	dc.w	DDFSTOP,$00b8
	dc.w	BPL1MOD,$ffde
	dc.w	BPL2MOD,$ffde
	dc.w	BPLCON0,$2200			; 2 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0024
	dc.w	SPR0PTH,LogoSprites>>16,SPR0PTL,LogoSprites&$ffff
	dc.w	SPR1PTH,(LogoSprites+872)>>16,SPR1PTL,(LogoSprites+872)&$ffff
	dc.w	SPR2PTH,(LogoSprites+1744)>>16,SPR2PTL,(LogoSprites+1744)&$ffff
	dc.w	SPR3PTH,(LogoSprites+2616)>>16,SPR3PTL,(LogoSprites+2616)&$ffff
	dc.w	SPR4PTH,(LogoSprites+3488)>>16,SPR4PTL,(LogoSprites+3488)&$ffff
	dc.w	SPR5PTH,(LogoSprites+4360)>>16,SPR5PTL,(LogoSprites+4360)&$ffff
	dc.w	SPR6PTH,(LogoSprites+5232)>>16,SPR6PTL,(LogoSprites+5232)&$ffff
	dc.w	SPR7PTH,(LogoSprites+6104)>>16,SPR7PTL,(LogoSprites+6104)&$ffff
	dc.w	BPL1PTH,FrameLine>>16,BPL1PTL,FrameLine&$ffff
	dc.w	BPL2PTH,(FrameLine+34)>>16,BPL2PTL,(FrameLine+34)&$ffff
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0fff
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00
CL_Back1:
	dc.w	$0244
	dc.w	COLOR02
CL_Back2:
	dc.w	$0244
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	COLOR16
CL_SpriteFirst:
	dc.w	$0000
	dc.w	COLOR17
CL_SpriteColours:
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
	dc.w	$2f45,$fffe			; wait line 47
	dc.w	COLOR00,$0fff
	dc.w	$2fc1,$fffe			; wait line 47
	dc.w	COLOR00
CL_Back3:
	dc.w	$0244
	dc.w	COP2LCH
CL_ListHi:
	dc.w	$0003
	dc.w	COP2LCL
CL_ListLo:
	dc.w	$e49a
	dc.w	COPJMP2,$0000
	dc.w	$2045,$fffe			; wait line 32
	dc.w	COLOR00,$0fff
	dc.w	$20c1,$fffe			; wait line 32
	dc.w	COLOR00
CL_Back4:
	dc.w	$0244
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list

*----------------------------------------------------------------------------
* The two lists with the plasma.  Each of the 240 lines has a WAIT, 31 MOVEs to COLOR00, one more
* for the background on the right, and a WAIT for the end of the line.  Every other line
* begins 4 pixels later, and in the second list it is the other way round.  As the two lists
* alternate, the hard edges of the blocks disappear.
*----------------------------------------------------------------------------
CL_List1:
line	set	$30
pos	set	$45
	rept	239
	dc.w	(line&$ff)<<8|pos,$fffe
	dcb.l	31,COLOR00<<16
	dc.w	COLOR00,$0244,(line&$ff)<<8|$e1,$fffe
line	set	line+1
pos	set	pos^2
	endr
	dc.w	$1f47,$fffe
	dcb.l	31,COLOR00<<16
	dc.w	COLOR00,$0244,$1fe1,$fffe
	dc.w	COP2LCH,(CL_ListLo+6)>>16,COP2LCL,(CL_ListLo+6)&$ffff
	dc.w	COPJMP2,$0000
CL_List2:
line	set	$30
pos	set	$47
	rept	239
	dc.w	(line&$ff)<<8|pos,$fffe
	dcb.l	31,COLOR00<<16
	dc.w	COLOR00,$0244,(line&$ff)<<8|$e1,$fffe
line	set	line+1
pos	set	pos^2
	endr
	dc.w	$1f45,$fffe
	dcb.l	31,COLOR00<<16
	dc.w	COLOR00,$0244,$1fe1,$fffe
	dc.w	COP2LCH,(CL_ListLo+6)>>16,COP2LCL,(CL_ListLo+6)&$ffff
	dc.w	COPJMP2,$0000
CL_Square:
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
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0fff
	dc.w	COLOR03,$0fff
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00
CL_Back5:
	dc.w	$0244
	dc.w	BPL1PTH
CL_Plane1Hi:
	dc.w	$0005
	dc.w	BPL1PTL
CL_Plane1Lo:
	dc.w	$dd22
	dc.w	BPL2PTH
CL_Plane2Hi:
	dc.w	$0006
	dc.w	BPL2PTL
CL_Plane2Lo:
	dc.w	$0d42
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list
CL_Leave:
	dc.w	DIWSTRT,$1c71
	dc.w	DIWSTOP,$34d1
	dc.w	DDFSTRT,$0038
	dc.w	DDFSTOP,$00d0
	dc.w	BPL1MOD,$0004
	dc.w	BPL2MOD,$0004
	dc.w	BPLCON0,$2200			; 2 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0024
	dc.w	COLOR00,$0000
	dc.w	SPR0PTH,LogoSprites>>16,SPR0PTL,LogoSprites&$ffff
	dc.w	SPR1PTH,(LogoSprites+872)>>16,SPR1PTL,(LogoSprites+872)&$ffff
	dc.w	SPR2PTH,(LogoSprites+1744)>>16,SPR2PTL,(LogoSprites+1744)&$ffff
	dc.w	SPR3PTH,(LogoSprites+2616)>>16,SPR3PTL,(LogoSprites+2616)&$ffff
	dc.w	SPR4PTH,(LogoSprites+3488)>>16,SPR4PTL,(LogoSprites+3488)&$ffff
	dc.w	SPR5PTH,(LogoSprites+4360)>>16,SPR5PTL,(LogoSprites+4360)&$ffff
	dc.w	SPR6PTH,(LogoSprites+5232)>>16,SPR6PTL,(LogoSprites+5232)&$ffff
	dc.w	SPR7PTH,(LogoSprites+6104)>>16,SPR7PTL,(LogoSprites+6104)&$ffff
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0fff
	dc.w	COLOR03,$0fff
	dc.w	COLOR16
CL_LeaveSprites:
	dc.w	$0000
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
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00
CL_Back6:
	dc.w	$0244
	dc.w	BPL1PTH
CL_Leave1Hi:
	dc.w	$0005
	dc.w	BPL1PTL
CL_Leave1Lo:
	dc.w	$dd24
	dc.w	BPL2PTH
CL_Leave2Hi:
	dc.w	$0006
	dc.w	BPL2PTL
CL_Leave2Lo:
	dc.w	$0d44
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list
NoSprite:
	dc.l	0

*----------------------------------------------------------------------------
* The logo: 8 sprites, attached in pairs, 64 * 216 pixels.
*----------------------------------------------------------------------------
LogoSprites:
	incbin	"data/plasma_logo_sprites.bin"	; 6976 bytes

*----------------------------------------------------------------------------
* The white frame of the plasma: one line in two planes, repeated all the time.
*----------------------------------------------------------------------------
FrameLine:
	dc.w	$0002,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$1000,$fffc,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0fff
Unused1:					; what is left of something with a white stripe
	incbin	"data/plasma_unused.bin"	; 4544 bytes

*----------------------------------------------------------------------------
* 16 tables of 1621 colours each, from shades of grey to full colour.
*----------------------------------------------------------------------------
ColourTables:
	incbin	"data/plasma_colours.bin"	; 48630 bytes
LastColours:
	incbin	"data/plasma_colours16.bin"	; 3242 bytes

*----------------------------------------------------------------------------
* Screen of the square: the first plane is all set.
*----------------------------------------------------------------------------
ScreenA:
	incbin	"data/plasma_screen.bin"	; 24640 bytes
