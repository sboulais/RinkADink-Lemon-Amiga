*----------------------------------------------------------------------------
* point.s - LEMON-POINT: the secret intro
*----------------------------------------------------------------------------

	include	"hardware.i"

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

	org	$10000


*----------------------------------------------------------------------------
* Keep a mouse button pressed while the demo is booting, and this is what you get.  It is
* a complete little intro of its own: it was made to be started from the boot
* block, and it uses nothing of the rest of the disk.
*----------------------------------------------------------------------------
Point:
	move.w	#$2700,sr
	lea	CUSTOM,a6
	lea	ConvertPointText,sp		; stack: grows down from the code
	bsr.w	KillSystem			; everything off
	move.l	#PointInt,VEC_LEVEL3.w		; our interrupt
	move.l	#CL_PointBlack,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.w	#$c010,INTENA(a6)		; enable COPER+INTEN
	move.w	#$87e0,DMACON(a6)		; enable SPRITE+BLITTER+COPPER+BITPLANE+MASTER+BLITHOG
	jsr	StartMusic			; music on
	jsr	ConvertPointText		; character codes
	jsr	PointMain			; never returns

KillSystem:
	move.w	#$7fff,INTENA(a6)		; interrupts all
	move.w	#$7fff,INTREQ(a6)		; clear requests all
	move.w	#$7fff,DMACON(a6)		; disable all
	move.w	#$7fff,ADKCON(a6)
	lea	VEC_LEVEL1.w,a1			; all the interrupt vectors
	moveq	#6,d0
	move.l	#NoInt,d1
.loop
	move.l	d1,(a1)+
	dbf	d0,.loop
	move.w	#$2000,sr
	rts

NoInt:
	rte
StackSpace:
	ds.w	5120

ConvertPointText:
	lea	PointCharSet(pc),a0
	lea	PointText(pc),a1
	moveq	#80,d7
	bsr.s	ConvertText
	rts

*----------------------------------------------------------------------------
* Replace the characters of the text by their numbers in the character set.
*   a0 = character set, a1 = text, d7 = number of characters
*----------------------------------------------------------------------------
ConvertText:
	moveq	#0,d1
	move.l	a0,a2
	move.b	(a1),d0
	cmpi.b	#$ff,d0				; end of the text
	bne.s	.search
	rts
.search
	cmp.b	(a2)+,d0
	beq.s	.found
	addq.b	#1,d1
	cmp.b	d7,d1
	bne.s	.search				; not found: keep the code
	move.b	d0,d1
.found
	move.b	d1,(a1)+
	bra.s	ConvertText
PointCharSet:
	dc.b	" abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
	dc.b	".,#[]!():;'^$",$9c,"/\-+=<>?*    "

PointInt:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	CUSTOM,a6
	jsr	PlayMusic			; play the music, once per frame
	move.w	#$10,INTREQ(a6)			; clear requests COPER
	movem.l	(sp)+,d0-d7/a0-a6
	rte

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
* A line in the middle of the screen opens and becomes the window.
*----------------------------------------------------------------------------
PointMain:
	bsr.s	WaitVBL
	move.l	#CL_PointOpen,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.w	#$20,DMACON(a6)			; no sprites
	lea	OpenColours(pc),a0
.open
	bsr.s	WaitVBL
	subq.b	#1,CL_OpenTop			; one line up
	addq.b	#1,CL_OpenBottom		; and one down
	bsr.s	WaitVBL
	subq.b	#1,CL_OpenTop
	addq.b	#1,CL_OpenBottom
	bsr.s	WaitVBL
	subq.b	#1,CL_OpenTop
	addq.b	#1,CL_OpenBottom
	move.w	(a0)+,CL_OpenColour		; brighter every third frame
	cmpi.w	#-1,(a0)
	bne.s	.open
	moveq	#24,d7				; 25 frames: the star fills the
.still
	bsr.s	WaitVBL
	move.l	#CL_Point,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	bsr.w	MoveStripes
	bsr.s	DrawPoint
	dbf	d7,.still
.away
	bsr.s	WaitVBL
	bsr.w	MoveStripes
	bsr.s	DrawPoint
	addq.w	#4,Distance			; now it moves away
	cmpi.w	#$400,Distance
	bne.s	.away
.forever
	bsr.w	WaitVBL
	bsr.w	MoveStripes
	bsr.s	DrawPoint
	bra.s	.forever
OpenColours:
	dc.w	$0101,$0212,$0312,$0423,$0524,$0634,$0735
	dc.w	$ffff

*----------------------------------------------------------------------------
* One frame.
*----------------------------------------------------------------------------
DrawPoint:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	Screen2(pc),d0			; swap the two screens
	move.l	Screen1(pc),Screen2
	move.l	d0,Screen1
	move.w	d0,CL_StarLo
	swap	d0
	move.w	d0,CL_StarHi
	jsr	PointScroll			; scroller
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	#0,BLTDMOD(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.l	Screen2(pc),BLTDPT(a6)		; clear: 128 lines * 44 bytes
	move.w	#$2016,BLTSIZE(a6)		; 128 lines x 22 words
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
	move.w	#128,d6				; and bottom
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
	addi.l	#$15fe,d0			; last word of the screen
	move.l	d0,BLTDPT(a6)
	move.l	d0,BLTAPT(a6)
	move.w	#$2016,BLTSIZE(a6)		; 128 lines x 22 words
	rts
NumPoints:
	dc.w	$000c
AngleSteps:					; per frame
	dc.w	$0000,$0000,$fffc
Distance:
	dc.w	$0040
CentreX:
	dc.w	$0028
CentreY:
	dc.w	$0058
Screen1:
	dc.l	PointScreenA
Screen2:
	dc.l	PointScreenB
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
Points:						; x,y,z: 12 points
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

*----------------------------------------------------------------------------
* The diagonal stripes just move up, one line per frame, and start again after 31.
*----------------------------------------------------------------------------
MoveStripes:
	movem.l	d0-d7/a0-a6,-(sp)
	move.w	StripesPos(pc),d0
	subq.w	#1,d0
	bpl.s	.set
	moveq	#30,d0				; back to the last position
.set
	move.w	d0,StripesPos
	muls.w	#44,d0				; 44 bytes per line
	addi.l	#StripesGfx,d0			; first plane
	move.w	d0,CL_Stripes1Lo
	swap	d0
	move.w	d0,CL_Stripes1Hi
	swap	d0
	addi.l	#$1b54,d0			; second plane
	move.w	d0,CL_Stripes2Lo
	swap	d0
	move.w	d0,CL_Stripes2Hi
	movem.l	(sp)+,d0-d7/a0-a6
	rts
StripesPos:
	dc.w	0

*----------------------------------------------------------------------------
* The scroller: one pixel per frame.  The buffer has 46 bytes per line, but 44 are shown:
* the new letter is put into the word behind the right edge - which also is the first
* word of the next line, and that one is hidden, too.
*----------------------------------------------------------------------------
PointScroll:
	movem.l	d0-d7/a0-a6,-(sp)
	subq.b	#1,PointCount			; is the last letter complete?
	beq.s	.new
.move
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.move
	move.l	#$f9f00000,BLTCON0(a6)		; from the next word, shifted by 15:
	move.l	#$fffffffe,BLTAFWM(a6)		; that is one pixel to the left
	move.l	#0,BLTAMOD(a6)
	move.l	#PointBuffer2,BLTAPT(a6)
	move.l	#PointBuffer,BLTDPT(a6)
	move.w	#$657,BLTSIZE(a6)		; (12 lines * 2 planes) + 1
	movem.l	(sp)+,d0-d7/a0-a6
	rts
.new
	move.l	PointPtr(pc),a0
	moveq	#0,d0
.get
	move.b	(a0)+,d0
	cmpi.b	#$ff,d0				; end: start again
	bne.s	.letter
	lea	PointText(pc),a0
	bra.s	.get
.letter
	move.l	a0,PointPtr
	move.b	PointWidths(pc,d0.w),PointCount	; its width
	subq.b	#1,PointCount
	lea	PointFont(pc),a0		; and its picture
	add.w	d0,d0
	add.l	d0,a0
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.l	#$dfc0000,BLTCON0(a6)		; OR it into the buffer
	move.l	#$ffffffff,BLTAFWM(a6)
	move.l	#$96002c,BLTAMOD(a6)		; 75 letters: 150 bytes per line
	move.w	#$2c,BLTBMOD(a6)
	move.l	a0,BLTAPT(a6)
	move.l	#PointBuffer3,BLTBPT(a6)
	move.l	#PointBuffer3,BLTDPT(a6)
	move.w	#$601,BLTSIZE(a6)		; 12 lines * 2 planes
	bra.w	.move
PointWidths:
	dc.b	$07,$08,$08,$08,$08,$08,$08,$08
	dc.b	$08,$04,$05,$08,$04,$0c,$08,$08
	dc.b	$08,$08,$08,$08,$08,$08,$08,$0c
	dc.b	$08,$08,$08,$08,$08,$08,$08,$08
	dc.b	$08,$08,$08,$06,$08,$08,$08,$0c
	dc.b	$08,$08,$08,$08,$08,$08,$08,$08
	dc.b	$08,$0c,$08,$08,$08,$04,$04,$07
	dc.b	$07,$07,$04,$05,$05,$04,$04,$04
	dc.b	$09,$07,$08,$07,$07,$07,$07,$07
	dc.b	$05,$05,$08,$07
PointCount:
	dc.b	$64,$00
PointPtr:
	dc.l	PointText
PointBuffer:
	dc.w	0
PointBuffer2:
	ds.w	22
PointBuffer3:					; first word behind the right edge
	ds.w	576
CL_Point:
	dc.w	DIWSTRT,$6861
	dc.w	DIWSTOP,$e8d1
	dc.w	DDFSTRT,$0030
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$0000
	dc.w	BPL2MOD,$0000
	dc.w	BPLCON0,$3200			; 3 bitplanes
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
	dc.w	COLOR01,$0537
	dc.w	COLOR02,$0426
	dc.w	COLOR03,$0315
	dc.w	COLOR04,$0735
	dc.w	COLOR05,$0735
	dc.w	COLOR06,$0735
	dc.w	COLOR07,$0735
	dc.w	COLOR08,$0fff
	dc.w	COLOR09,$0fff
	dc.w	COLOR10,$0fff
	dc.w	COLOR11,$0fff
	dc.w	COLOR12,$0fff
	dc.w	COLOR13,$0fff
	dc.w	COLOR14,$0fff
	dc.w	COLOR15,$0fff
	dc.w	COLOR16,$0444
	dc.w	COLOR17,$0444
	dc.w	COLOR18,$0444
	dc.w	COLOR19,$0444
	dc.w	COLOR20,$0444
	dc.w	COLOR21,$0444
	dc.w	COLOR22,$0444
	dc.w	COLOR23,$0444
	dc.w	COLOR24,$0000
	dc.w	COLOR25,$0000
	dc.w	COLOR26,$0000
	dc.w	COLOR27,$0000
	dc.w	COLOR28,$0000
	dc.w	COLOR29,$0000
	dc.w	COLOR30,$0000
	dc.w	COLOR31,$0000
	dc.w	$600f,$fffe			; wait line 96
	dc.w	BPL3PTH
CL_StarHi:
	dc.w	$0001
	dc.w	BPL3PTL
CL_StarLo:
	dc.w	$8bdc
	dc.w	BPL1PTH
CL_Stripes1Hi:
	dc.w	$0001
	dc.w	BPL1PTL
CL_Stripes1Lo:
	dc.w	$5534
	dc.w	BPL2PTH
CL_Stripes2Hi:
	dc.w	$0001
	dc.w	BPL2PTL
CL_Stripes2Lo:
	dc.w	$7088
	dc.w	$680f,$fffe			; wait line 104
	dc.w	COLOR00,$0204
	dc.w	$d00f,$fffe			; wait line 208
	dc.w	BPLCON0,$5200			; 5 bitplanes

*----------------------------------------------------------------------------
* The 12 lines of the scroller.  As one word per line must be skipped (and both planes are
* in one block), all the pointers are set again in every line.
*----------------------------------------------------------------------------
CL_PointText:
line	set	0
	rept	12
	dc.w	($d0+line)<<8|$0f,$fffe
	dc.w	BPL4PTH,(PointBuffer2+line*92)>>16,BPL4PTL,(PointBuffer2+line*92)&$ffff
	dc.w	BPL5PTH,(PointBuffer2+line*92+46)>>16,BPL5PTL,(PointBuffer2+line*92+46)&$ffff
line	set	line+1
	endr
CL_PointTextOff:
	dc.w	$dc0f,$fffe			; wait line 220
	dc.w	BPLCON0,$3200			; 3 bitplanes
	dc.w	$e80f,$fffe			; wait line 232
	dc.w	COLOR00,$0000
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list
CL_PointBlack:
	dc.w	DIWSTRT,$1c61
	dc.w	DIWSTOP,$34d1
	dc.w	DDFSTRT,$0030
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$0000
	dc.w	BPL2MOD,$0000
	dc.w	BPLCON0,$0200			; 0 bitplanes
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
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0000
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$ffff,$fffe			; end of list
CL_PointOpen:
	dc.w	DIWSTRT,$1c61
	dc.w	DIWSTOP,$34d1
	dc.w	DDFSTRT,$0030
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$0000
	dc.w	BPL2MOD,$0000
	dc.w	BPLCON0,$0200			; 0 bitplanes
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
CL_OpenTop:
	dc.w	$7d0f,$fffe			; wait line 125
	dc.w	COLOR00
CL_OpenColour:
	dc.w	$0000
CL_OpenBottom:
	dc.w	$d30f,$fffe			; wait line 211
	dc.w	COLOR00,$0000
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$ffff,$fffe			; end of list
PointText:
	dc.b	"What the fuck is going on!!!   LEMON-POINT (.) is back on "
	dc.b	"the screen with a stupid intro that serves no purpose...   "
	dc.b	"The MAD music you can hear is by NUKE and the rest (not a "
	dc.b	"lot) is by PARADROID   ^^^   The music was a work related "
	dc.b	"joke, but as it was so crazy we used it hear... By the way, "
	dc.b	"this is Paradroid on the keys and I have just spoke to "
	dc.b	"Majic Mushroom on the phone, he told me that another group "
	dc.b	"has been formed using the letters from the word MELON... "
	dc.b	"Why bother, we in Lemon. first did it as a joke when we "
	dc.b	"were Anarchy members, it just turned out that when we left "
	dc.b	"we wanted to keep the name, why does this mean other people "
	dc.b	"should do the same thing, do they think they will get some "
	dc.b	"FAME because of the title of the group, I hope not!!!   "
	dc.b	"There is only one MELON and we are not trying to copy them, "
	dc.b	"we don't need to... We are our own group with our own "
	dc.b	"ideas, you may think this intro looks like the Melon style "
	dc.b	"but so what, so does nearly all stuff these days and the "
	dc.b	"main reason is that they are piss-easy to make in less than "
	dc.b	"an hour, just right for when you feel lazy...   This is "
	dc.b	"probably the last thing I will make that looks this way as "
	dc.b	"all it seems to do is cause trouble, and thats not what I "
	dc.b	"want to see in the scene...                    ^^^   "
	dc.b	"MEGA-GIGA-GREETINGS goto Chris + Ian, unlucky lads but it "
	dc.b	"seems you got greeted in a demo, at least it wasn't in the "
	dc.b	"main part   "
	dc.b	"^^^",$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	dc.b	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	dc.b	$ff,$00
NoSprite:
	dc.l	0
PointFont:					; 75 letters, 16 pixels, 12 lines, 2 planes
	incbin	"data/point_font.bin"		; 3648 bytes
StripesGfx:					; 2 planes, 128 + 31 lines
	incbin	"data/point_stripes.bin"	; 13992 bytes

*----------------------------------------------------------------------------
* The two screens.  I saved the intro from memory after a test, so they still are filled
* by the star.
*----------------------------------------------------------------------------
PointScreenA:
	dcb.w	2816,$ffff
PointScreenB:
	dcb.w	2816,$ffff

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
	incbin	"data/music_point.bin"		; 165702 bytes
