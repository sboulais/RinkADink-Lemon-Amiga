*----------------------------------------------------------------------------
* end.s - Game over: the end, a full screen rotozoomer and a lot to read
*----------------------------------------------------------------------------

	include	"hardware.i"

GAMESCREEN	equ	$5fb8c		; free memory behind this part: "GAME",
OVERSCREEN	equ	$66324		; "over",
TEXTSCREEN	equ	$6cabc		; and two copies of the text, 304 lines each
TEXTSCREEN2	equ	$6f0bc
SLOWMEM		equ	$c00000		; see TexturePtr!

	org	$3c000


*----------------------------------------------------------------------------
* "Game over" swings into the screen, then a rotozoomer with 44 * 46 blocks and the last text
* of the demo.  This part never returns.
*----------------------------------------------------------------------------
TheEnd:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	d0,ExtMem			; where to find everything
	move.l	d1,FrameRoutine
	move.l	d2,FramePtr
	move.l	d3,UnpackPtr
	move.l	d4,DiskPtr
	bsr.w	WaitVBL
	move.l	FramePtr(pc),a5
	clr.l	(a5)
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.l	#$1000000,BLTCON0(a6)		; clear all the screens:
	move.w	#0,BLTDMOD(a6)
	move.l	#GAMESCREEN,BLTDPT(a6)
	move.w	#$9600,BLTSIZE(a6)		; 600 lines * 64 words
	lea	GameFade,a0			; colours -> background, 16 steps
	lea	GameColours,a1
	lea	GameBack,a2
	moveq	#16,d0
	moveq	#8,d1
	bsr.w	MakeFade
.wait2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait2
	move.l	FramePtr(pc),a0
.wait2f
	cmpi.l	#2,(a0)
	blt.s	.wait2f
	beq.s	.intime				; exactly in time
.toolate
	clr.w	CUSTOM+COLOR00			; black flash: too slow
	btst.b	#6,CIAAPRA			; left mouse button pressed?
	bne.s	.toolate
.intime
	bsr.w	WaitVBL
	move.l	#CL_GameOver,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.l	#EndInt,VEC_LEVEL3.w		; our own interrupt routine
	bsr.w	GameOver			; "Game over"
	bra.w	EndZoom				; and the rest, for ever
ExtMem:						; not used, but it should be: see TexturePtr
	dc.l	0
FrameRoutine:
	dc.l	0
FramePtr:
	dc.l	0
UnpackPtr:
	dc.l	0
DiskPtr:
	dc.l	0

EndInt:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	CUSTOM,a6
	jsr	ScrollText			; next step of the text
	move.l	FrameRoutine(pc),a6		; music and frame counter; + 4: skip
	addq.l	#4,a6				; the MOVEM there
	jmp	(a6)

*----------------------------------------------------------------------------
* Convert the text to character codes, once.
*----------------------------------------------------------------------------
ConvertEndText:
	lea	EndCharSet(pc),a0
	lea	ScrollerText,a1
	moveq	#56,d7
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
EndCharSet:
	dc.b	" ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,![]-+=/?:;()<>#'*"
	dc.b	"    "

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
* Random numbers, 0 to d0, like in the logo part.  Not used here.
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
	tst.w	d5				; maximum $ffff: all the 16 bits
	bne.s	.scale
	swap	d0
	bra.s	.done
.scale
	mulu.w	d5,d0
.done
	swap	d0
	movem.l	(sp)+,d4-d5
	rts
Seed:
	dc.l	$b42e37ca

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
* "GAME" comes from one side and "over" from the other; they swing to and fro, less and
* less, then they get the colour of the background and leave.
*----------------------------------------------------------------------------
GameOver:
	bsr.w	WaitVBL
	move.l	#CL_GameOver,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	bsr.w	DrawGameOver
	move.w	#185,d7				; 186 frames
.frame
	bsr.w	WaitVBL
	bsr.w	DrawGameOver
	cmpi.w	#100,SwingSize			; amplitude
	beq.s	.small
	subq.w	#2,SwingSize			; smaller, down to 100
.small
	dbf	d7,.frame
	lea	GameFade,a0			; colours
	moveq	#0,d6				; speed: 16.16
	moveq	#15,d7
.fade
	bsr.w	WaitVBL
	move.w	(a0)+,CL_GameColours
	move.w	(a0)+,CL_GameCol1
	move.w	(a0)+,CL_GameCol2
	move.w	(a0)+,CL_GameCol3
	move.w	(a0)+,CL_GameCol4
	move.w	(a0)+,CL_GameCol5
	move.w	(a0)+,CL_GameCol6
	move.w	(a0)+,CL_GameCol7
	swap	d6				; speed: whole lines
	sub.b	d6,CL_GameTop			; "GAME" goes up,
	sub.b	d6,CL_GameBottom
	add.b	d6,CL_OverTop			; "over" down
	add.b	d6,CL_OverBottom
	swap	d6
	bsr.w	DrawGameOver
	addi.l	#$4321,d6			; faster and faster,
	cmpi.l	#$30000,d6			; up to 3 lines per frame
	ble.s	.slow
	move.l	#$30000,d6
.slow
	dbf	d7,.fade
	rts

EndZoom:
	bsr.w	WaitVBL
	move.l	#CL_End,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.w	#1,ScrollOn			; start the text
	move.l	FramePtr,a5
	clr.l	(a5)
	bsr.w	ConvertEndText			; character codes
	move.l	FramePtr,a5
.wait
	cmpi.l	#300,(a5)			; 300 frames for the first lines
	blt.s	.wait
	move.w	#4,WaveSpeed			; speed of the zoom
	moveq	#50,d7				; 51 pictures
.first
	bsr.w	WaitVBL
	bsr.w	DrawEndZoom
	dbf	d7,.first
	move.l	#$20000,Unused1			; (these two are not used)
	move.l	#$50000,Unused2
.forever
	bsr.w	WaitVBL
	bsr.w	DrawEndZoom
	bra.s	.forever			; until somebody switches it off

*----------------------------------------------------------------------------
* Draw both words at their positions.
*----------------------------------------------------------------------------
DrawGameOver:
	movem.l	d0-d7/a0-a6,-(sp)
	addq.w	#6,SwingAngle			; next step of the swing
	andi.b	#3,SwingAngle			; modulo 512 steps
	lea	SwingCosine(pc),a0
	move.w	SwingAngle(pc),d0
	move.w	0(a0,d0.w),d0
	muls.w	SwingSize(pc),d0		; cosine * amplitude
	swap	d0
	move.w	d0,SwingNow
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.l	#$ffffffff,BLTAFWM(a6)
	move.w	#0,BLTCON1(a6)
	move.l	#$4a,BLTAMOD(a6)		; 104 bytes per line
	subi.w	#112,d0
	lea	GAMESCREEN+52,a0		; "GAME"
	lea	GameGfx,a1
	bsr.s	.draw
	move.w	SwingNow(pc),d0
	neg.w	d0				; "over": the same mirrored
	subi.w	#112,d0
	lea	OVERSCREEN+52,a0
	lea	OverGfx,a1
	bsr.s	.draw
	movem.l	(sp)+,d0-d7/a0-a6
	rts
.draw
	moveq	#15,d1				; shift: x & 15
	and.b	d0,d1
	add.w	d1,d1
	asr.w	#4,d0				; and the word
	add.w	d0,d0
	lea	0(a0,d0.w),a0
.wait2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait2
	move.l	a1,BLTAPT(a6)			; picture
	move.l	a0,BLTDPT(a6)			; screen
	move.w	SwingShifts(pc,d1.w),BLTCON0(a6)
	move.w	#$3fcf,BLTSIZE(a6)		; 85 lines * 3 planes, 15 words
	rts
SwingSize:
	dc.w	$0280
SwingAngle:
	dc.w	$0010
SwingNow:
	dc.w	$ff9c
SwingShifts:					; BLTCON0: x & 15, A -> D
	dc.w	$09f0,$19f0,$29f0,$39f0,$49f0,$59f0,$69f0,$79f0
	dc.w	$89f0,$99f0,$a9f0,$b9f0,$c9f0,$d9f0,$e9f0,$f9f0
SwingCosine:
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
* One picture of the rotozoomer.  Like in the big one the pixels are COLOR00 MOVEs in the copper
* list, 8 * 6 pixels each, but here all of them are written by the blitter: BLTADAT
* = colour, BLTSIZE = 1 word * 6 lines.  BLTDPT goes on to the next block by itself.
* There is no waiting for the blitter; the CPU needs more time than it for each block.
*----------------------------------------------------------------------------
DrawEndZoom:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	Lists2,d0			; swap the two copper lists
	move.l	Lists1,Lists2
	move.l	d0,Lists1
	move.w	d0,CL_ZoomLo
	swap	d0
	move.w	d0,CL_ZoomHi
	lea	ZoomWave,a0			; zoom: a slow wave
	move.w	WaveAngle,d0
	add.w	WaveSpeed,d0			; one step further
	move.w	d0,WaveAngle
	andi.w	#$3fe,d0
	move.w	0(a0,d0.w),d0
	add.w	ZoomMin,d0			; + minimum
	move.w	d0,ZoomNow
	move.l	#$2000,d0			; move through the texture; the
	move.l	#$1000,d1			; bigger the pixels, the slower
	move.w	ZoomNow,d2
	add.w	d2,d2
	add.w	d2,d2
	muls.w	d2,d0
	muls.w	d2,d1
	moveq	#8,d2
	asr.l	d2,d0
	asr.l	d2,d1
	add.l	d0,TextureU
	add.l	d1,TextureV
	subq.w	#1,TurnWait			; change of the rotation speed:
	bne.s	.same
	move.w	#1,TurnWait
	subq.w	#1,TurnCount			; 64 pictures more and more,
	bne.s	.changed
	neg.w	TurnChange			; then hold it, then the other way
	move.w	#64,TurnCount
	move.w	#100,TurnWait
.changed
	move.w	TurnChange,d0
	add.w	d0,TurnSpeed
.same
	move.l	#$1f00000,BLTCON0(a6)		; only D: constant from BLTADAT
	move.l	#$ffffffff,BLTAFWM(a6)
	move.w	#$b6,BLTDMOD(a6)		; next line: 184 bytes further
	lea	BLTADAT(a6),a4
	lea	BLTSIZE(a6),a5
	lea	BLTDPT(a6),a6
	lea	BigCosine,a0			; sine and cosine
	lea	BigSine,a1
	move.w	TurnAngle,d3
	add.w	TurnSpeed,d3			; turn
	move.w	d3,TurnAngle
	andi.w	#$1ffe,d3
	move.w	0(a0,d3.w),d2			; du = cos * zoom
	move.w	0(a1,d3.w),d3			; dv = sin * zoom
	move.w	ZoomNow,d4
	muls.w	d4,d2
	muls.w	d4,d3
	asr.l	#8,d2
	asr.l	#8,d3
	move.l	TexturePtr,a0			; texture + brightness
	add.l	TextureOffset,a0
	lea	TextureLines,a1
	move.l	Lists2,a2			; hidden copper list,
	lea	6(a2),a3			; first COLOR00 value
	movem.l	TextureU,d0-d1			; centre
	move.w	#254,d6				; 128 texels * 2
	move.w	#$101,d7			; (not used)
	rept	20
	add.l	d3,d0				; go back 20 columns, and
	sub.l	d2,d1
	sub.l	d2,d1
	endr
	rept	23
	sub.l	d2,d0				; 23 rows: the upper left corner
	sub.l	d3,d1
	endr
	move.w	#$400,DMACON(a6)		; no blitter priority: the CPU must
	moveq	#43,d7				; have its share.  44 columns
.column
	move.l	a3,(a6)				; top of the column
	movem.l	d0-d1,-(sp)
	rept	46
	move.l	d0,d4				; u
	swap	d4
	and.w	d6,d4
	move.l	d1,d5				; v
	swap	d5
	and.w	d6,d5
	add.w	0(a1,d5.w),d4			; address
	move.w	0(a0,d4.w),(a4)			; colour
	move.w	#$181,(a5)			; go: 1 word * 6 lines
	add.l	d2,d0				; next row
	add.l	d3,d1
	endr
	move.l	(sp)+,d0			; top of the next column.  The *2
	move.l	(sp)+,d1
	sub.l	d3,d0				; is for v above, and for u here: so
	sub.l	d3,d0				; the picture is skewed as it turns
	add.l	d2,d1
	addq.l	#4,a3
	dbf	d7,.column
	move.w	#$8400,DMACON(a6)		; blitter priority again
	movem.l	(sp)+,d0-d7/a0-a6
	rts
WaveAngle:
	dc.w	$0000
WaveSpeed:
	dc.w	$0000
ZoomMin:
	dc.w	$0000
TurnChange:
	dc.w	$fffe
TurnCount:
	dc.w	$0010
TurnWait:
	dc.w	$0001

*----------------------------------------------------------------------------
* WATCH OUT: the greetings part loads the texture into the extra memory, wherever that is, but
* this pointer is never set.  $c00000 is my own machine.  On any other one (1 MB of chip
* memory, or fast memory at $200000) the effect shows rubbish.  ExtMem should be copied
* to here before the first picture, as the big rotozoomer does.
*----------------------------------------------------------------------------
TexturePtr:
	dc.l	SLOWMEM
TextureOffset:					; (one brightness only)
	dc.l	0
TurnSpeed:
	dc.w	$ffe0
ZoomNow:
	dc.w	$1000
Unused1:
	dc.l	0
Unused2:
	dc.l	0
TextureU:
	dc.l	$00e50000
TextureV:
	dc.l	$00200000
TurnAngle:
	dc.w	$1800
Lists1:						; copper lists: visible,
	dc.l	CL_List1
Lists2:						; hidden
	dc.l	CL_List2

*----------------------------------------------------------------------------
* v * 128 * 2: offset of the texture line.  Only the first 256 bytes are ever used.
*----------------------------------------------------------------------------
TextureLines:
	dc.w	$0000,$0100,$0200,$0300,$0400,$0500,$0600,$0700
	dc.w	$0800,$0900,$0a00,$0b00,$0c00,$0d00,$0e00,$0f00
	dc.w	$1000,$1100,$1200,$1300,$1400,$1500,$1600,$1700
	dc.w	$1800,$1900,$1a00,$1b00,$1c00,$1d00,$1e00,$1f00
	dc.w	$2000,$2100,$2200,$2300,$2400,$2500,$2600,$2700
	dc.w	$2800,$2900,$2a00,$2b00,$2c00,$2d00,$2e00,$2f00
	dc.w	$3000,$3100,$3200,$3300,$3400,$3500,$3600,$3700
	dc.w	$3800,$3900,$3a00,$3b00,$3c00,$3d00,$3e00,$3f00
	dc.w	$4000,$4100,$4200,$4300,$4400,$4500,$4600,$4700
	dc.w	$4800,$4900,$4a00,$4b00,$4c00,$4d00,$4e00,$4f00
	dc.w	$5000,$5100,$5200,$5300,$5400,$5500,$5600,$5700
	dc.w	$5800,$5900,$5a00,$5b00,$5c00,$5d00,$5e00,$5f00
	dc.w	$6000,$6100,$6200,$6300,$6400,$6500,$6600,$6700
	dc.w	$6800,$6900,$6a00,$6b00,$6c00,$6d00,$6e00,$6f00
	dc.w	$7000,$7100,$7200,$7300,$7400,$7500,$7600,$7700
	dc.w	$7800,$7900,$7a00,$7b00,$7c00,$7d00,$7e00,$7f00
	dc.w	$0000,$0100,$0200,$0300,$0400,$0500,$0600,$0700
	dc.w	$0800,$0900,$0a00,$0b00,$0c00,$0d00,$0e00,$0f00
	dc.w	$1000,$1100,$1200,$1300,$1400,$1500,$1600,$1700
	dc.w	$1800,$1900,$1a00,$1b00,$1c00,$1d00,$1e00,$1f00
	dc.w	$2000,$2100,$2200,$2300,$2400,$2500,$2600,$2700
	dc.w	$2800,$2900,$2a00,$2b00,$2c00,$2d00,$2e00,$2f00
	dc.w	$3000,$3100,$3200,$3300,$3400,$3500,$3600,$3700
	dc.w	$3800,$3900,$3a00,$3b00,$3c00,$3d00,$3e00,$3f00
	dc.w	$4000,$4100,$4200,$4300,$4400,$4500,$4600,$4700
	dc.w	$4800,$4900,$4a00,$4b00,$4c00,$4d00,$4e00,$4f00
	dc.w	$5000,$5100,$5200,$5300,$5400,$5500,$5600,$5700
	dc.w	$5800,$5900,$5a00,$5b00,$5c00,$5d00,$5e00,$5f00
	dc.w	$6000,$6100,$6200,$6300,$6400,$6500,$6600,$6700
	dc.w	$6800,$6900,$6a00,$6b00,$6c00,$6d00,$6e00,$6f00
	dc.w	$7000,$7100,$7200,$7300,$7400,$7500,$7600,$7700
	dc.w	$7800,$7900,$7a00,$7b00,$7c00,$7d00,$7e00,$7f00
	dc.w	$0000,$0100,$0200,$0300,$0400,$0500,$0600,$0700
	dc.w	$0800,$0900,$0a00,$0b00,$0c00,$0d00,$0e00,$0f00
	dc.w	$1000,$1100,$1200,$1300,$1400,$1500,$1600,$1700
	dc.w	$1800,$1900,$1a00,$1b00,$1c00,$1d00,$1e00,$1f00
	dc.w	$2000,$2100,$2200,$2300,$2400,$2500,$2600,$2700
	dc.w	$2800,$2900,$2a00,$2b00,$2c00,$2d00,$2e00,$2f00
	dc.w	$3000,$3100,$3200,$3300,$3400,$3500,$3600,$3700
	dc.w	$3800,$3900,$3a00,$3b00,$3c00,$3d00,$3e00,$3f00
	dc.w	$4000,$4100,$4200,$4300,$4400,$4500,$4600,$4700
	dc.w	$4800,$4900,$4a00,$4b00,$4c00,$4d00,$4e00,$4f00
	dc.w	$5000,$5100,$5200,$5300,$5400,$5500,$5600,$5700
	dc.w	$5800,$5900,$5a00,$5b00,$5c00,$5d00,$5e00,$5f00
	dc.w	$6000,$6100,$6200,$6300,$6400,$6500,$6600,$6700
	dc.w	$6800,$6900,$6a00,$6b00,$6c00,$6d00,$6e00,$6f00
	dc.w	$7000,$7100,$7200,$7300,$7400,$7500,$7600,$7700
	dc.w	$7800,$7900,$7a00,$7b00,$7c00,$7d00,$7e00,$7f00
	dc.w	$0000,$0100,$0200,$0300,$0400,$0500,$0600,$0700
	dc.w	$0800,$0900,$0a00,$0b00,$0c00,$0d00,$0e00,$0f00
	dc.w	$1000,$1100,$1200,$1300,$1400,$1500,$1600,$1700
	dc.w	$1800,$1900,$1a00,$1b00,$1c00,$1d00,$1e00,$1f00
	dc.w	$2000,$2100,$2200,$2300,$2400,$2500,$2600,$2700
	dc.w	$2800,$2900,$2a00,$2b00,$2c00,$2d00,$2e00,$2f00
	dc.w	$3000,$3100,$3200,$3300,$3400,$3500,$3600,$3700
	dc.w	$3800,$3900,$3a00,$3b00,$3c00,$3d00,$3e00,$3f00
	dc.w	$4000,$4100,$4200,$4300,$4400,$4500,$4600,$4700
	dc.w	$4800,$4900,$4a00,$4b00,$4c00,$4d00,$4e00,$4f00
	dc.w	$5000,$5100,$5200,$5300,$5400,$5500,$5600,$5700
	dc.w	$5800,$5900,$5a00,$5b00,$5c00,$5d00,$5e00,$5f00
	dc.w	$6000,$6100,$6200,$6300,$6400,$6500,$6600,$6700
	dc.w	$6800,$6900,$6a00,$6b00,$6c00,$6d00,$6e00,$6f00
	dc.w	$7000,$7100,$7200,$7300,$7400,$7500,$7600,$7700
	dc.w	$7800,$7900,$7a00,$7b00,$7c00,$7d00,$7e00,$7f00
	dc.w	$0000,$0100,$0200,$0300,$0400,$0500,$0600,$0700
	dc.w	$0800,$0900,$0a00,$0b00,$0c00,$0d00,$0e00,$0f00
	dc.w	$1000,$1100,$1200,$1300,$1400,$1500,$1600,$1700
	dc.w	$1800,$1900,$1a00,$1b00,$1c00,$1d00,$1e00,$1f00
	dc.w	$2000,$2100,$2200,$2300,$2400,$2500,$2600,$2700
	dc.w	$2800,$2900,$2a00,$2b00,$2c00,$2d00,$2e00,$2f00
	dc.w	$3000,$3100,$3200,$3300,$3400,$3500,$3600,$3700
	dc.w	$3800,$3900,$3a00,$3b00,$3c00,$3d00,$3e00,$3f00
	dc.w	$4000,$4100,$4200,$4300,$4400,$4500,$4600,$4700
	dc.w	$4800,$4900,$4a00,$4b00,$4c00,$4d00,$4e00,$4f00
	dc.w	$5000,$5100,$5200,$5300,$5400,$5500,$5600,$5700
	dc.w	$5800,$5900,$5a00,$5b00,$5c00,$5d00,$5e00,$5f00
	dc.w	$6000,$6100,$6200,$6300,$6400,$6500,$6600,$6700
	dc.w	$6800,$6900,$6a00,$6b00,$6c00,$6d00,$6e00,$6f00
	dc.w	$7000,$7100,$7200,$7300,$7400,$7500,$7600,$7700
	dc.w	$7800,$7900,$7a00,$7b00,$7c00,$7d00,$7e00,$7f00
	dc.w	$0000,$0100,$0200,$0300,$0400,$0500,$0600,$0700
	dc.w	$0800,$0900,$0a00,$0b00,$0c00,$0d00,$0e00,$0f00
	dc.w	$1000,$1100,$1200,$1300,$1400,$1500,$1600,$1700
	dc.w	$1800,$1900,$1a00,$1b00,$1c00,$1d00,$1e00,$1f00
	dc.w	$2000,$2100,$2200,$2300,$2400,$2500,$2600,$2700
	dc.w	$2800,$2900,$2a00,$2b00,$2c00,$2d00,$2e00,$2f00
	dc.w	$3000,$3100,$3200,$3300,$3400,$3500,$3600,$3700
	dc.w	$3800,$3900,$3a00,$3b00,$3c00,$3d00,$3e00,$3f00
	dc.w	$4000,$4100,$4200,$4300,$4400,$4500,$4600,$4700
	dc.w	$4800,$4900,$4a00,$4b00,$4c00,$4d00,$4e00,$4f00
	dc.w	$5000,$5100,$5200,$5300,$5400,$5500,$5600,$5700
	dc.w	$5800,$5900,$5a00,$5b00,$5c00,$5d00,$5e00,$5f00
	dc.w	$6000,$6100,$6200,$6300,$6400,$6500,$6600,$6700
	dc.w	$6800,$6900,$6a00,$6b00,$6c00,$6d00,$6e00,$6f00
	dc.w	$7000,$7100,$7200,$7300,$7400,$7500,$7600,$7700
	dc.w	$7800,$7900,$7a00,$7b00,$7c00,$7d00,$7e00,$7f00
	dc.w	$0000,$0100,$0200,$0300,$0400,$0500,$0600,$0700
	dc.w	$0800,$0900,$0a00,$0b00,$0c00,$0d00,$0e00,$0f00
	dc.w	$1000,$1100,$1200,$1300,$1400,$1500,$1600,$1700
	dc.w	$1800,$1900,$1a00,$1b00,$1c00,$1d00,$1e00,$1f00
	dc.w	$2000,$2100,$2200,$2300,$2400,$2500,$2600,$2700
	dc.w	$2800,$2900,$2a00,$2b00,$2c00,$2d00,$2e00,$2f00
	dc.w	$3000,$3100,$3200,$3300,$3400,$3500,$3600,$3700
	dc.w	$3800,$3900,$3a00,$3b00,$3c00,$3d00,$3e00,$3f00
	dc.w	$4000,$4100,$4200,$4300,$4400,$4500,$4600,$4700
	dc.w	$4800,$4900,$4a00,$4b00,$4c00,$4d00,$4e00,$4f00
	dc.w	$5000,$5100,$5200,$5300,$5400,$5500,$5600,$5700
	dc.w	$5800,$5900,$5a00,$5b00,$5c00,$5d00,$5e00,$5f00
	dc.w	$6000,$6100,$6200,$6300,$6400,$6500,$6600,$6700
	dc.w	$6800,$6900,$6a00,$6b00,$6c00,$6d00,$6e00,$6f00
	dc.w	$7000,$7100,$7200,$7300,$7400,$7500,$7600,$7700
	dc.w	$7800,$7900,$7a00,$7b00,$7c00,$7d00,$7e00,$7f00
	dc.w	$0000,$0100,$0200,$0300,$0400,$0500,$0600,$0700
	dc.w	$0800,$0900,$0a00,$0b00,$0c00,$0d00,$0e00,$0f00
	dc.w	$1000,$1100,$1200,$1300,$1400,$1500,$1600,$1700
	dc.w	$1800,$1900,$1a00,$1b00,$1c00,$1d00,$1e00,$1f00
	dc.w	$2000,$2100,$2200,$2300,$2400,$2500,$2600,$2700
	dc.w	$2800,$2900,$2a00,$2b00,$2c00,$2d00,$2e00,$2f00
	dc.w	$3000,$3100,$3200,$3300,$3400,$3500,$3600,$3700
	dc.w	$3800,$3900,$3a00,$3b00,$3c00,$3d00,$3e00,$3f00
	dc.w	$4000,$4100,$4200,$4300,$4400,$4500,$4600,$4700
	dc.w	$4800,$4900,$4a00,$4b00,$4c00,$4d00,$4e00,$4f00
	dc.w	$5000,$5100,$5200,$5300,$5400,$5500,$5600,$5700
	dc.w	$5800,$5900,$5a00,$5b00,$5c00,$5d00,$5e00,$5f00
	dc.w	$6000,$6100,$6200,$6300,$6400,$6500,$6600,$6700
	dc.w	$6800,$6900,$6a00,$6b00,$6c00,$6d00,$6e00,$6f00
	dc.w	$7000,$7100,$7200,$7300,$7400,$7500,$7600,$7700
	dc.w	$7800,$7900,$7a00,$7b00,$7c00,$7d00,$7e00,$7f00
	dc.w	$0000,$0100,$0200,$0300,$0400,$0500,$0600,$0700
	dc.w	$0800,$0900,$0a00,$0b00,$0c00,$0d00,$0e00,$0f00
	dc.w	$1000,$1100,$1200,$1300,$1400,$1500,$1600,$1700
	dc.w	$1800,$1900,$1a00,$1b00,$1c00,$1d00,$1e00,$1f00
	dc.w	$2000,$2100,$2200,$2300,$2400,$2500,$2600,$2700
	dc.w	$2800,$2900,$2a00,$2b00,$2c00,$2d00,$2e00,$2f00
	dc.w	$3000,$3100,$3200,$3300,$3400,$3500,$3600,$3700
	dc.w	$3800,$3900,$3a00,$3b00,$3c00,$3d00,$3e00,$3f00
	dc.w	$4000,$4100,$4200,$4300,$4400,$4500,$4600,$4700
	dc.w	$4800,$4900,$4a00,$4b00,$4c00,$4d00,$4e00,$4f00
	dc.w	$5000,$5100,$5200,$5300,$5400,$5500,$5600,$5700
	dc.w	$5800,$5900,$5a00,$5b00,$5c00,$5d00,$5e00,$5f00
	dc.w	$6000,$6100,$6200,$6300,$6400,$6500,$6600,$6700
	dc.w	$6800,$6900,$6a00,$6b00,$6c00,$6d00,$6e00,$6f00
	dc.w	$7000,$7100,$7200,$7300,$7400,$7500,$7600,$7700
	dc.w	$7800,$7900,$7a00,$7b00,$7c00,$7d00,$7e00,$7f00
	dc.w	$0000,$0100,$0200,$0300,$0400,$0500,$0600,$0700
	dc.w	$0800,$0900,$0a00,$0b00,$0c00,$0d00,$0e00,$0f00
	dc.w	$1000,$1100,$1200,$1300,$1400,$1500,$1600,$1700
	dc.w	$1800,$1900,$1a00,$1b00,$1c00,$1d00,$1e00,$1f00
	dc.w	$2000,$2100,$2200,$2300,$2400,$2500,$2600,$2700
	dc.w	$2800,$2900,$2a00,$2b00,$2c00,$2d00,$2e00,$2f00
	dc.w	$3000,$3100,$3200,$3300,$3400,$3500,$3600,$3700
	dc.w	$3800,$3900,$3a00,$3b00,$3c00,$3d00,$3e00,$3f00
	dc.w	$4000,$4100,$4200,$4300,$4400,$4500,$4600,$4700
	dc.w	$4800,$4900,$4a00,$4b00,$4c00,$4d00,$4e00,$4f00
	dc.w	$5000,$5100,$5200,$5300,$5400,$5500,$5600,$5700
	dc.w	$5800,$5900,$5a00,$5b00,$5c00,$5d00,$5e00,$5f00
	dc.w	$6000,$6100,$6200,$6300,$6400,$6500,$6600,$6700
	dc.w	$6800,$6900,$6a00,$6b00,$6c00,$6d00,$6e00,$6f00
	dc.w	$7000,$7100,$7200,$7300,$7400,$7500,$7600,$7700
	dc.w	$7800,$7900,$7a00,$7b00,$7c00,$7d00,$7e00,$7f00
	dc.w	$0000,$0100,$0200,$0300,$0400,$0500,$0600,$0700
	dc.w	$0800,$0900,$0a00,$0b00,$0c00,$0d00,$0e00,$0f00
	dc.w	$1000,$1100,$1200,$1300,$1400,$1500,$1600,$1700
	dc.w	$1800,$1900,$1a00,$1b00,$1c00,$1d00,$1e00,$1f00
	dc.w	$2000,$2100,$2200,$2300,$2400,$2500,$2600,$2700
	dc.w	$2800,$2900,$2a00,$2b00,$2c00,$2d00,$2e00,$2f00
	dc.w	$3000,$3100,$3200,$3300,$3400,$3500,$3600,$3700
	dc.w	$3800,$3900,$3a00,$3b00,$3c00,$3d00,$3e00,$3f00
	dc.w	$4000,$4100,$4200,$4300,$4400,$4500,$4600,$4700
	dc.w	$4800,$4900,$4a00,$4b00,$4c00,$4d00,$4e00,$4f00
	dc.w	$5000,$5100,$5200,$5300,$5400,$5500,$5600,$5700
	dc.w	$5800,$5900,$5a00,$5b00,$5c00,$5d00,$5e00,$5f00
	dc.w	$6000,$6100,$6200,$6300,$6400,$6500,$6600,$6700
	dc.w	$6800,$6900,$6a00,$6b00,$6c00,$6d00,$6e00,$6f00
	dc.w	$7000,$7100,$7200,$7300,$7400,$7500,$7600,$7700
	dc.w	$7800,$7900,$7a00,$7b00,$7c00,$7d00,$7e00,$7f00
	dc.w	$0000,$0100,$0200,$0300,$0400,$0500,$0600,$0700
	dc.w	$0800,$0900,$0a00,$0b00,$0c00,$0d00,$0e00,$0f00
	dc.w	$1000,$1100,$1200,$1300,$1400,$1500,$1600,$1700
	dc.w	$1800,$1900,$1a00,$1b00,$1c00,$1d00,$1e00,$1f00
	dc.w	$2000,$2100,$2200,$2300,$2400,$2500,$2600,$2700
	dc.w	$2800,$2900,$2a00,$2b00,$2c00,$2d00,$2e00,$2f00
	dc.w	$3000,$3100,$3200,$3300,$3400,$3500,$3600,$3700
	dc.w	$3800,$3900,$3a00,$3b00,$3c00,$3d00,$3e00,$3f00
	dc.w	$4000,$4100,$4200,$4300,$4400,$4500,$4600,$4700
	dc.w	$4800,$4900,$4a00,$4b00,$4c00,$4d00,$4e00,$4f00
	dc.w	$5000,$5100,$5200,$5300,$5400,$5500,$5600,$5700
	dc.w	$5800,$5900,$5a00,$5b00,$5c00,$5d00,$5e00,$5f00
	dc.w	$6000,$6100,$6200,$6300,$6400,$6500,$6600,$6700
	dc.w	$6800,$6900,$6a00,$6b00,$6c00,$6d00,$6e00,$6f00
	dc.w	$7000,$7100,$7200,$7300,$7400,$7500,$7600,$7700
	dc.w	$7800,$7900,$7a00,$7b00,$7c00,$7d00,$7e00,$7f00
	dc.w	$0000,$0100,$0200,$0300,$0400,$0500,$0600,$0700
	dc.w	$0800,$0900,$0a00,$0b00,$0c00,$0d00,$0e00,$0f00
	dc.w	$1000,$1100,$1200,$1300,$1400,$1500,$1600,$1700
	dc.w	$1800,$1900,$1a00,$1b00,$1c00,$1d00,$1e00,$1f00
	dc.w	$2000,$2100,$2200,$2300,$2400,$2500,$2600,$2700
	dc.w	$2800,$2900,$2a00,$2b00,$2c00,$2d00,$2e00,$2f00
	dc.w	$3000,$3100,$3200,$3300,$3400,$3500,$3600,$3700
	dc.w	$3800,$3900,$3a00,$3b00,$3c00,$3d00,$3e00,$3f00
	dc.w	$4000,$4100,$4200,$4300,$4400,$4500,$4600,$4700
	dc.w	$4800,$4900,$4a00,$4b00,$4c00,$4d00,$4e00,$4f00
	dc.w	$5000,$5100,$5200,$5300,$5400,$5500,$5600,$5700
	dc.w	$5800,$5900,$5a00,$5b00,$5c00,$5d00,$5e00,$5f00
	dc.w	$6000,$6100,$6200,$6300,$6400,$6500,$6600,$6700
	dc.w	$6800,$6900,$6a00,$6b00,$6c00,$6d00,$6e00,$6f00
	dc.w	$7000,$7100,$7200,$7300,$7400,$7500,$7600,$7700
	dc.w	$7800,$7900,$7a00,$7b00,$7c00,$7d00,$7e00,$7f00
	dc.w	$0000,$0100,$0200,$0300,$0400,$0500,$0600,$0700
	dc.w	$0800,$0900,$0a00,$0b00,$0c00,$0d00,$0e00,$0f00
	dc.w	$1000,$1100,$1200,$1300,$1400,$1500,$1600,$1700
	dc.w	$1800,$1900,$1a00,$1b00,$1c00,$1d00,$1e00,$1f00
	dc.w	$2000,$2100,$2200,$2300,$2400,$2500,$2600,$2700
	dc.w	$2800,$2900,$2a00,$2b00,$2c00,$2d00,$2e00,$2f00
	dc.w	$3000,$3100,$3200,$3300,$3400,$3500,$3600,$3700
	dc.w	$3800,$3900,$3a00,$3b00,$3c00,$3d00,$3e00,$3f00
	dc.w	$4000,$4100,$4200,$4300,$4400,$4500,$4600,$4700
	dc.w	$4800,$4900,$4a00,$4b00,$4c00,$4d00,$4e00,$4f00
	dc.w	$5000,$5100,$5200,$5300,$5400,$5500,$5600,$5700
	dc.w	$5800,$5900,$5a00,$5b00,$5c00,$5d00,$5e00,$5f00
	dc.w	$6000,$6100,$6200,$6300,$6400,$6500,$6600,$6700
	dc.w	$6800,$6900,$6a00,$6b00,$6c00,$6d00,$6e00,$6f00
	dc.w	$7000,$7100,$7200,$7300,$7400,$7500,$7600,$7700
	dc.w	$7800,$7900,$7a00,$7b00,$7c00,$7d00,$7e00,$7f00
	dc.w	$0000,$0100,$0200,$0300,$0400,$0500,$0600,$0700
	dc.w	$0800,$0900,$0a00,$0b00,$0c00,$0d00,$0e00,$0f00
	dc.w	$1000,$1100,$1200,$1300,$1400,$1500,$1600,$1700
	dc.w	$1800,$1900,$1a00,$1b00,$1c00,$1d00,$1e00,$1f00
	dc.w	$2000,$2100,$2200,$2300,$2400,$2500,$2600,$2700
	dc.w	$2800,$2900,$2a00,$2b00,$2c00,$2d00,$2e00,$2f00
	dc.w	$3000,$3100,$3200,$3300,$3400,$3500,$3600,$3700
	dc.w	$3800,$3900,$3a00,$3b00,$3c00,$3d00,$3e00,$3f00
	dc.w	$4000,$4100,$4200,$4300,$4400,$4500,$4600,$4700
	dc.w	$4800,$4900,$4a00,$4b00,$4c00,$4d00,$4e00,$4f00
	dc.w	$5000,$5100,$5200,$5300,$5400,$5500,$5600,$5700
	dc.w	$5800,$5900,$5a00,$5b00,$5c00,$5d00,$5e00,$5f00
	dc.w	$6000,$6100,$6200,$6300,$6400,$6500,$6600,$6700
	dc.w	$6800,$6900,$6a00,$6b00,$6c00,$6d00,$6e00,$6f00
	dc.w	$7000,$7100,$7200,$7300,$7400,$7500,$7600,$7700
	dc.w	$7800,$7900,$7a00,$7b00,$7c00,$7d00,$7e00,$7f00
	dc.w	$0000,$0100,$0200,$0300,$0400,$0500,$0600,$0700
	dc.w	$0800,$0900,$0a00,$0b00,$0c00,$0d00,$0e00,$0f00
	dc.w	$1000,$1100,$1200,$1300,$1400,$1500,$1600,$1700
	dc.w	$1800,$1900,$1a00,$1b00,$1c00,$1d00,$1e00,$1f00
	dc.w	$2000,$2100,$2200,$2300,$2400,$2500,$2600,$2700
	dc.w	$2800,$2900,$2a00,$2b00,$2c00,$2d00,$2e00,$2f00
	dc.w	$3000,$3100,$3200,$3300,$3400,$3500,$3600,$3700
	dc.w	$3800,$3900,$3a00,$3b00,$3c00,$3d00,$3e00,$3f00
	dc.w	$4000,$4100,$4200,$4300,$4400,$4500,$4600,$4700
	dc.w	$4800,$4900,$4a00,$4b00,$4c00,$4d00,$4e00,$4f00
	dc.w	$5000,$5100,$5200,$5300,$5400,$5500,$5600,$5700
	dc.w	$5800,$5900,$5a00,$5b00,$5c00,$5d00,$5e00,$5f00
	dc.w	$6000,$6100,$6200,$6300,$6400,$6500,$6600,$6700
	dc.w	$6800,$6900,$6a00,$6b00,$6c00,$6d00,$6e00,$6f00
	dc.w	$7000,$7100,$7200,$7300,$7400,$7500,$7600,$7700
	dc.w	$7800,$7900,$7a00,$7b00,$7c00,$7d00,$7e00,$7f00

*----------------------------------------------------------------------------
* 4096 steps.  The second table is -sine, or cosine a quarter further.
*----------------------------------------------------------------------------
BigCosine:
	dc.w	$7fff,$7fff,$7fff,$7fff,$7ffe,$7ffe,$7ffe,$7ffd
	dc.w	$7ffd,$7ffc,$7ffb,$7ffa,$7ff9,$7ff8,$7ff7,$7ff6
	dc.w	$7ff5,$7ff4,$7ff3,$7ff1,$7ff0,$7fee,$7fec,$7feb
	dc.w	$7fe9,$7fe7,$7fe5,$7fe3,$7fe1,$7fdf,$7fdc,$7fda
	dc.w	$7fd8,$7fd5,$7fd2,$7fd0,$7fcd,$7fca,$7fc7,$7fc4
	dc.w	$7fc1,$7fbe,$7fbb,$7fb8,$7fb4,$7fb1,$7fad,$7faa
	dc.w	$7fa6,$7fa2,$7f9f,$7f9b,$7f97,$7f93,$7f8f,$7f8a
	dc.w	$7f86,$7f82,$7f7d,$7f79,$7f74,$7f70,$7f6b,$7f66
	dc.w	$7f61,$7f5c,$7f57,$7f52,$7f4d,$7f48,$7f42,$7f3d
	dc.w	$7f37,$7f32,$7f2c,$7f26,$7f21,$7f1b,$7f15,$7f0f
	dc.w	$7f09,$7f02,$7efc,$7ef6,$7eef,$7ee9,$7ee2,$7edc
	dc.w	$7ed5,$7ece,$7ec7,$7ec0,$7eb9,$7eb2,$7eab,$7ea4
	dc.w	$7e9c,$7e95,$7e8d,$7e86,$7e7e,$7e77,$7e6f,$7e67
	dc.w	$7e5f,$7e57,$7e4f,$7e47,$7e3e,$7e36,$7e2e,$7e25
	dc.w	$7e1d,$7e14,$7e0b,$7e02,$7dfa,$7df1,$7de8,$7ddf
	dc.w	$7dd5,$7dcc,$7dc3,$7db9,$7db0,$7da6,$7d9d,$7d93
	dc.w	$7d89,$7d80,$7d76,$7d6c,$7d62,$7d57,$7d4d,$7d43
	dc.w	$7d39,$7d2e,$7d24,$7d19,$7d0e,$7d04,$7cf9,$7cee
	dc.w	$7ce3,$7cd8,$7ccd,$7cc1,$7cb6,$7cab,$7c9f,$7c94
	dc.w	$7c88,$7c7d,$7c71,$7c65,$7c59,$7c4d,$7c41,$7c35
	dc.w	$7c29,$7c1d,$7c10,$7c04,$7bf8,$7beb,$7bde,$7bd2
	dc.w	$7bc5,$7bb8,$7bab,$7b9e,$7b91,$7b84,$7b77,$7b69
	dc.w	$7b5c,$7b4f,$7b41,$7b33,$7b26,$7b18,$7b0a,$7afc
	dc.w	$7aee,$7ae0,$7ad2,$7ac4,$7ab6,$7aa7,$7a99,$7a8b
	dc.w	$7a7c,$7a6d,$7a5f,$7a50,$7a41,$7a32,$7a23,$7a14
	dc.w	$7a05,$79f6,$79e6,$79d7,$79c8,$79b8,$79a9,$7999
	dc.w	$7989,$7979,$7969,$795a,$794a,$7939,$7929,$7919
	dc.w	$7909,$78f8,$78e8,$78d7,$78c7,$78b6,$78a5,$7894
	dc.w	$7884,$7873,$7862,$7850,$783f,$782e,$781d,$780b
	dc.w	$77fa,$77e8,$77d7,$77c5,$77b3,$77a1,$778f,$777d
	dc.w	$776b,$7759,$7747,$7735,$7722,$7710,$76fd,$76eb
	dc.w	$76d8,$76c6,$76b3,$76a0,$768d,$767a,$7667,$7654
	dc.w	$7641,$762d,$761a,$7607,$75f3,$75e0,$75cc,$75b8
	dc.w	$75a5,$7591,$757d,$7569,$7555,$7541,$752c,$7518
	dc.w	$7504,$74ef,$74db,$74c6,$74b2,$749d,$7488,$7474
	dc.w	$745f,$744a,$7435,$7420,$740a,$73f5,$73e0,$73ca
	dc.w	$73b5,$739f,$738a,$7374,$735e,$7349,$7333,$731d
	dc.w	$7307,$72f1,$72db,$72c4,$72ae,$7298,$7281,$726b
	dc.w	$7254,$723e,$7227,$7210,$71f9,$71e2,$71cb,$71b4
	dc.w	$719d,$7186,$716f,$7157,$7140,$7129,$7111,$70f9
	dc.w	$70e2,$70ca,$70b2,$709a,$7083,$706b,$7052,$703a
	dc.w	$7022,$700a,$6ff1,$6fd9,$6fc1,$6fa8,$6f8f,$6f77
	dc.w	$6f5e,$6f45,$6f2c,$6f13,$6efa,$6ee1,$6ec8,$6eaf
	dc.w	$6e96,$6e7c,$6e63,$6e49,$6e30,$6e16,$6dfd,$6de3
	dc.w	$6dc9,$6daf,$6d95,$6d7b,$6d61,$6d47,$6d2d,$6d13
	dc.w	$6cf8,$6cde,$6cc3,$6ca9,$6c8e,$6c74,$6c59,$6c3e
	dc.w	$6c23,$6c08,$6bed,$6bd2,$6bb7,$6b9c,$6b81,$6b65
	dc.w	$6b4a,$6b2f,$6b13,$6af7,$6adc,$6ac0,$6aa4,$6a89
	dc.w	$6a6d,$6a51,$6a35,$6a19,$69fc,$69e0,$69c4,$69a8
	dc.w	$698b,$696f,$6952,$6936,$6919,$68fc,$68df,$68c3
	dc.w	$68a6,$6889,$686c,$684f,$6831,$6814,$67f7,$67da
	dc.w	$67bc,$679f,$6781,$6764,$6746,$6728,$670a,$66ec
	dc.w	$66cf,$66b1,$6693,$6674,$6656,$6638,$661a,$65fb
	dc.w	$65dd,$65bf,$65a0,$6581,$6563,$6544,$6525,$6506
	dc.w	$64e8,$64c9,$64aa,$648b,$646b,$644c,$642d,$640e
	dc.w	$63ee,$63cf,$63af,$6390,$6370,$6350,$6331,$6311
	dc.w	$62f1,$62d1,$62b1,$6291,$6271,$6251,$6231,$6210
	dc.w	$61f0,$61d0,$61af,$618f,$616e,$614e,$612d,$610c
	dc.w	$60eb,$60ca,$60aa,$6089,$6068,$6046,$6025,$6004
	dc.w	$5fe3,$5fc1,$5fa0,$5f7f,$5f5d,$5f3c,$5f1a,$5ef8
	dc.w	$5ed7,$5eb5,$5e93,$5e71,$5e4f,$5e2d,$5e0b,$5de9
	dc.w	$5dc7,$5da4,$5d82,$5d60,$5d3d,$5d1b,$5cf8,$5cd6
	dc.w	$5cb3,$5c91,$5c6e,$5c4b,$5c28,$5c05,$5be2,$5bbf
	dc.w	$5b9c,$5b79,$5b56,$5b33,$5b0f,$5aec,$5ac9,$5aa5
	dc.w	$5a82,$5a5e,$5a3a,$5a17,$59f3,$59cf,$59ab,$5987
	dc.w	$5963,$593f,$591b,$58f7,$58d3,$58af,$588b,$5866
	dc.w	$5842,$581e,$57f9,$57d5,$57b0,$578b,$5767,$5742
	dc.w	$571d,$56f8,$56d3,$56ae,$5689,$5664,$563f,$561a
	dc.w	$55f5,$55cf,$55aa,$5585,$555f,$553a,$5514,$54ef
	dc.w	$54c9,$54a3,$547e,$5458,$5432,$540c,$53e6,$53c0
	dc.w	$539a,$5374,$534e,$5328,$5302,$52db,$52b5,$528f
	dc.w	$5268,$5242,$521b,$51f5,$51ce,$51a7,$5181,$515a
	dc.w	$5133,$510c,$50e5,$50be,$5097,$5070,$5049,$5022
	dc.w	$4ffb,$4fd3,$4fac,$4f85,$4f5d,$4f36,$4f0e,$4ee7
	dc.w	$4ebf,$4e97,$4e70,$4e48,$4e20,$4df8,$4dd0,$4da8
	dc.w	$4d81,$4d58,$4d30,$4d08,$4ce0,$4cb8,$4c90,$4c67
	dc.w	$4c3f,$4c17,$4bee,$4bc6,$4b9d,$4b75,$4b4c,$4b23
	dc.w	$4afb,$4ad2,$4aa9,$4a80,$4a57,$4a2e,$4a05,$49dc
	dc.w	$49b3,$498a,$4961,$4938,$490e,$48e5,$48bc,$4892
	dc.w	$4869,$4840,$4816,$47ed,$47c3,$4799,$4770,$4746
	dc.w	$471c,$46f2,$46c8,$469e,$4675,$464b,$4621,$45f6
	dc.w	$45cc,$45a2,$4578,$454e,$4523,$44f9,$44cf,$44a4
	dc.w	$447a,$444f,$4425,$43fa,$43d0,$43a5,$437a,$4350
	dc.w	$4325,$42fa,$42cf,$42a4,$4279,$424e,$4223,$41f8
	dc.w	$41cd,$41a2,$4177,$414c,$4121,$40f5,$40ca,$409f
	dc.w	$4073,$4048,$401c,$3ff1,$3fc5,$3f99,$3f6e,$3f42
	dc.w	$3f16,$3eeb,$3ebf,$3e93,$3e67,$3e3b,$3e0f,$3de3
	dc.w	$3db7,$3d8b,$3d5f,$3d33,$3d07,$3cdb,$3cae,$3c82
	dc.w	$3c56,$3c2a,$3bfd,$3bd1,$3ba4,$3b78,$3b4b,$3b1f
	dc.w	$3af2,$3ac5,$3a99,$3a6c,$3a3f,$3a13,$39e6,$39b9
	dc.w	$398c,$395f,$3932,$3905,$38d8,$38ab,$387e,$3851
	dc.w	$3824,$37f7,$37c9,$379c,$376f,$3741,$3714,$36e7
	dc.w	$36b9,$368c,$365e,$3631,$3603,$35d6,$35a8,$357a
	dc.w	$354d,$351f,$34f1,$34c4,$3496,$3468,$343a,$340c
	dc.w	$33de,$33b0,$3382,$3354,$3326,$32f8,$32ca,$329c
	dc.w	$326e,$323f,$3211,$31e3,$31b4,$3186,$3158,$3129
	dc.w	$30fb,$30cd,$309e,$3070,$3041,$3012,$2fe4,$2fb5
	dc.w	$2f87,$2f58,$2f29,$2efa,$2ecc,$2e9d,$2e6e,$2e3f
	dc.w	$2e10,$2de1,$2db2,$2d83,$2d54,$2d25,$2cf6,$2cc7
	dc.w	$2c98,$2c69,$2c3a,$2c0b,$2bdc,$2bac,$2b7d,$2b4e
	dc.w	$2b1e,$2aef,$2ac0,$2a90,$2a61,$2a31,$2a02,$29d3
	dc.w	$29a3,$2973,$2944,$2914,$28e5,$28b5,$2885,$2856
	dc.w	$2826,$27f6,$27c6,$2797,$2767,$2737,$2707,$26d7
	dc.w	$26a7,$2677,$2647,$2618,$25e8,$25b7,$2587,$2557
	dc.w	$2527,$24f7,$24c7,$2497,$2467,$2437,$2406,$23d6
	dc.w	$23a6,$2375,$2345,$2315,$22e5,$22b4,$2284,$2253
	dc.w	$2223,$21f2,$21c2,$2191,$2161,$2130,$2100,$20cf
	dc.w	$209f,$206e,$203d,$200d,$1fdc,$1fab,$1f7b,$1f4a
	dc.w	$1f19,$1ee8,$1eb8,$1e87,$1e56,$1e25,$1df4,$1dc3
	dc.w	$1d93,$1d62,$1d31,$1d00,$1ccf,$1c9e,$1c6d,$1c3c
	dc.w	$1c0b,$1bda,$1ba9,$1b78,$1b46,$1b15,$1ae4,$1ab3
	dc.w	$1a82,$1a51,$1a20,$19ee,$19bd,$198c,$195b,$1929
	dc.w	$18f8,$18c7,$1895,$1864,$1833,$1801,$17d0,$179f
	dc.w	$176d,$173c,$170a,$16d9,$16a7,$1676,$1644,$1613
	dc.w	$15e1,$15b0,$157e,$154d,$151b,$14ea,$14b8,$1486
	dc.w	$1455,$1423,$13f1,$13c0,$138e,$135c,$132b,$12f9
	dc.w	$12c7,$1296,$1264,$1232,$1200,$11cf,$119d,$116b
	dc.w	$1139,$1107,$10d6,$10a4,$1072,$1040,$100e,$0fdc
	dc.w	$0faa,$0f79,$0f47,$0f15,$0ee3,$0eb1,$0e7f,$0e4d
	dc.w	$0e1b,$0de9,$0db7,$0d85,$0d53,$0d21,$0cef,$0cbd
	dc.w	$0c8b,$0c59,$0c27,$0bf5,$0bc3,$0b91,$0b5f,$0b2d
	dc.w	$0afb,$0ac9,$0a97,$0a64,$0a32,$0a00,$09ce,$099c
	dc.w	$096a,$0938,$0906,$08d3,$08a1,$086f,$083d,$080b
	dc.w	$07d9,$07a7,$0774,$0742,$0710,$06de,$06ac,$0679
	dc.w	$0647,$0615,$05e3,$05b1,$057e,$054c,$051a,$04e8
	dc.w	$04b5,$0483,$0451,$041f,$03ec,$03ba,$0388,$0356
	dc.w	$0324,$02f1,$02bf,$028d,$025a,$0228,$01f6,$01c4
	dc.w	$0191,$015f,$012d,$00fb,$00c8,$0096,$0064,$0032
BigSine:
	incbin	"data/end_sine.bin"		; 8192 bytes
ZoomWave:					; 512 steps
	dc.w	$0001,$0001,$0001,$0001,$0001,$0002,$0003,$0004
	dc.w	$0006,$0008,$000a,$000c,$000e,$0011,$0013,$0016
	dc.w	$0019,$001d,$0020,$0024,$0028,$002c,$0030,$0035
	dc.w	$0039,$003e,$0043,$0049,$004e,$0054,$005a,$0060
	dc.w	$0066,$006c,$0073,$007a,$0081,$0088,$008f,$0097
	dc.w	$009e,$00a6,$00ae,$00b6,$00bf,$00c7,$00d0,$00d9
	dc.w	$00e2,$00eb,$00f5,$00fe,$0108,$0112,$011c,$0126
	dc.w	$0131,$013b,$0146,$0151,$015c,$0167,$0172,$017e
	dc.w	$0189,$0195,$01a1,$01ad,$01b9,$01c5,$01d2,$01de
	dc.w	$01eb,$01f8,$0205,$0212,$021f,$022c,$023a,$0247
	dc.w	$0255,$0263,$0271,$027f,$028d,$029b,$02a9,$02b8
	dc.w	$02c6,$02d5,$02e3,$02f2,$0301,$0310,$031f,$032e
	dc.w	$033d,$034d,$035c,$036c,$037b,$038b,$039a,$03aa
	dc.w	$03ba,$03ca,$03d9,$03e9,$03f9,$0409,$0419,$042a
	dc.w	$043a,$044a,$045a,$046a,$047b,$048b,$049b,$04ac
	dc.w	$04bc,$04cd,$04dd,$04ee,$04fe,$050f,$051f,$0530
	dc.w	$0540,$0550,$0561,$0571,$0582,$0592,$05a3,$05b3
	dc.w	$05c4,$05d4,$05e5,$05f5,$0605,$0616,$0626,$0636
	dc.w	$0646,$0656,$0667,$0677,$0687,$0697,$06a7,$06b6
	dc.w	$06c6,$06d6,$06e6,$06f5,$0705,$0714,$0724,$0733
	dc.w	$0743,$0752,$0761,$0770,$077f,$078e,$079d,$07ab
	dc.w	$07ba,$07c8,$07d7,$07e5,$07f3,$0801,$080f,$081d
	dc.w	$082b,$0839,$0846,$0854,$0861,$086e,$087b,$0888
	dc.w	$0895,$08a2,$08ae,$08bb,$08c7,$08d3,$08df,$08eb
	dc.w	$08f7,$0902,$090e,$0919,$0924,$092f,$093a,$0945
	dc.w	$094f,$095a,$0964,$096e,$0978,$0982,$098b,$0995
	dc.w	$099e,$09a7,$09b0,$09b9,$09c1,$09ca,$09d2,$09da
	dc.w	$09e2,$09e9,$09f1,$09f8,$09ff,$0a06,$0a0d,$0a14
	dc.w	$0a1a,$0a20,$0a26,$0a2c,$0a32,$0a37,$0a3d,$0a42
	dc.w	$0a47,$0a4b,$0a50,$0a54,$0a58,$0a5c,$0a60,$0a63
	dc.w	$0a67,$0a6a,$0a6d,$0a6f,$0a72,$0a74,$0a76,$0a78
	dc.w	$0a7a,$0a7c,$0a7d,$0a7e,$0a7f,$0a80,$0a80,$0a80
	dc.w	$0a81,$0a80,$0a80,$0a80,$0a7f,$0a7e,$0a7d,$0a7c
	dc.w	$0a7a,$0a78,$0a76,$0a74,$0a72,$0a6f,$0a6d,$0a6a
	dc.w	$0a67,$0a63,$0a60,$0a5c,$0a58,$0a54,$0a50,$0a4b
	dc.w	$0a47,$0a42,$0a3d,$0a37,$0a32,$0a2c,$0a26,$0a20
	dc.w	$0a1a,$0a14,$0a0d,$0a06,$09ff,$09f8,$09f1,$09e9
	dc.w	$09e2,$09da,$09d2,$09ca,$09c1,$09b9,$09b0,$09a7
	dc.w	$099e,$0995,$098b,$0982,$0978,$096e,$0964,$095a
	dc.w	$094f,$0945,$093a,$092f,$0924,$0919,$090e,$0902
	dc.w	$08f7,$08eb,$08df,$08d3,$08c7,$08bb,$08ae,$08a2
	dc.w	$0895,$0888,$087b,$086e,$0861,$0854,$0846,$0839
	dc.w	$082b,$081d,$080f,$0801,$07f3,$07e5,$07d7,$07c8
	dc.w	$07ba,$07ab,$079d,$078e,$077f,$0770,$0761,$0752
	dc.w	$0743,$0733,$0724,$0714,$0705,$06f5,$06e6,$06d6
	dc.w	$06c6,$06b6,$06a7,$0697,$0687,$0677,$0667,$0656
	dc.w	$0646,$0636,$0626,$0616,$0605,$05f5,$05e5,$05d4
	dc.w	$05c4,$05b3,$05a3,$0592,$0582,$0571,$0561,$0550
	dc.w	$0540,$0530,$051f,$050f,$04fe,$04ee,$04dd,$04cd
	dc.w	$04bc,$04ac,$049b,$048b,$047b,$046a,$045a,$044a
	dc.w	$043a,$042a,$0419,$0409,$03f9,$03e9,$03d9,$03ca
	dc.w	$03ba,$03aa,$039a,$038b,$037b,$036c,$035c,$034d
	dc.w	$033d,$032e,$031f,$0310,$0301,$02f2,$02e3,$02d5
	dc.w	$02c6,$02b8,$02a9,$029b,$028d,$027f,$0271,$0263
	dc.w	$0255,$0247,$023a,$022c,$021f,$0212,$0205,$01f8
	dc.w	$01eb,$01de,$01d2,$01c5,$01b9,$01ad,$01a1,$0195
	dc.w	$0189,$017e,$0172,$0167,$015c,$0151,$0146,$013b
	dc.w	$0131,$0126,$011c,$0112,$0108,$00fe,$00f5,$00eb
	dc.w	$00e2,$00d9,$00d0,$00c7,$00bf,$00b6,$00ae,$00a6
	dc.w	$009e,$0097,$008f,$0088,$0081,$007a,$0073,$006c
	dc.w	$0066,$0060,$005a,$0054,$004e,$0049,$0043,$003e
	dc.w	$0039,$0035,$0030,$002c,$0028,$0024,$0020,$001d
	dc.w	$0019,$0016,$0013,$0011,$000e,$000c,$000a,$0008
	dc.w	$0006,$0004,$0003,$0002,$0001,$0001,$0001,$0001
CL_End:
	dc.w	DIWSTRT,$2071
	dc.w	DIWSTOP,$30d1
	dc.w	DDFSTRT,$0048
	dc.w	DDFSTOP,$00c0
	dc.w	BPL1MOD,$0000
	dc.w	BPL2MOD,$0000
	dc.w	BPLCON0,$1200			; 1 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0024
	dc.w	SPR0PTH,NoSprite>>16,SPR0PTL,NoSprite&$ffff
	dc.w	SPR1PTH,NoSprite>>16,SPR1PTL,NoSprite&$ffff
	dc.w	SPR2PTH,NoSprite>>16,SPR2PTL,NoSprite&$ffff
	dc.w	SPR3PTH,NoSprite>>16,SPR3PTL,NoSprite&$ffff
	dc.w	SPR4PTH,NoSprite>>16,SPR4PTL,NoSprite&$ffff
	dc.w	SPR5PTH,NoSprite>>16,SPR5PTL,NoSprite&$ffff
	dc.w	SPR6PTH,NoSprite>>16,SPR6PTL,NoSprite&$ffff
	dc.w	SPR7PTH,NoSprite>>16,SPR7PTL,NoSprite&$ffff
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0fff
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0000
	dc.w	$1d0d,$fffe			; wait line 29
	dc.w	BPL1PTH
CL_TextHi:
	dc.w	$0006
	dc.w	BPL1PTL
CL_TextLo:
	dc.w	$ccbc
	dc.w	COP2LCH
CL_ZoomHi:
	dc.w	$0004
	dc.w	COP2LCL
CL_ZoomLo:
	dc.w	$0c5a
	dc.w	COPJMP2,$0000
CL_ZoomEnd:
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list

*----------------------------------------------------------------------------
* The two lists for the picture: 276 lines with 46 instructions each.
*----------------------------------------------------------------------------
CL_List1:
line	set	$1e
	rept	276
	dc.w	(line&$ff)<<8|$37,$fffe
	dcb.l	44,COLOR00<<16|$a76
	dc.w	COLOR00,$000
line	set	line+1
	endr
	dc.w	COP2LC,CL_ZoomEnd>>16,COP2LC+2,CL_ZoomEnd&$ffff
	dc.w	COPJMP2,$0000
CL_List2:
line	set	$1e
	rept	276
	dc.w	(line&$ff)<<8|$37,$fffe
	dcb.l	44,COLOR00<<16|$a76
	dc.w	COLOR00,$000
line	set	line+1
	endr
	dc.w	COP2LC,CL_ZoomEnd>>16,COP2LC+2,CL_ZoomEnd&$ffff
	dc.w	COPJMP2,$0000
CL_GameOver:
	dc.w	DIWSTRT,$2871
	dc.w	DIWSTOP,$28d1
	dc.w	DDFSTRT,$0030
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$010c
	dc.w	BPL2MOD,$010c
	dc.w	BPLCON0,$0200			; 0 bitplanes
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
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00
CL_GameColours:
	dc.w	$0253
	dc.w	COLOR01
CL_GameCol1:
	dc.w	$0c85
	dc.w	COLOR02
CL_GameCol2:
	dc.w	$0b75
	dc.w	COLOR03
CL_GameCol3:
	dc.w	$0a75
	dc.w	COLOR04
CL_GameCol4:
	dc.w	$0864
	dc.w	COLOR05
CL_GameCol5:
	dc.w	$0754
	dc.w	COLOR06
CL_GameCol6:
	dc.w	$0643
	dc.w	COLOR07
CL_GameCol7:
	dc.w	$0543
	dc.w	BPL1PTH,$0005
	dc.w	BPL1PTL,$fbaa
	dc.w	BPL2PTH,$0005
	dc.w	BPL2PTL,$fc12
	dc.w	BPL3PTH,$0005
	dc.w	BPL3PTL,$fc7a
CL_GameTop:
	dc.w	$4c0f,$fffe			; wait line 76
	dc.w	BPLCON0,$3200			; 3 bitplanes
CL_GameBottom:
	dc.w	$a10f,$fffe			; wait line 161
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	BPL1PTH,$0006
	dc.w	BPL1PTL,$6342
	dc.w	BPL2PTH,$0006
	dc.w	BPL2PTL,$63aa
	dc.w	BPL3PTH,$0006
	dc.w	BPL3PTL,$6412
CL_OverTop:
	dc.w	$ab0f,$fffe			; wait line 171
	dc.w	BPLCON0,$3200			; 3 bitplanes
	dc.w	$ffe1,$fffe			; wait line 255
CL_OverBottom:
	dc.w	$000f,$fffe			; wait line 0
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list

*----------------------------------------------------------------------------
* The scrolling text, one line per frame.  Each frame draws two characters into
* the hidden line, in 16 frames the 32 characters are complete.  The screen is twice
* as high as the window, and everything is drawn twice, so nothing is ever copied.
*----------------------------------------------------------------------------
ScrollText:
	movem.l	d0-d7/a0-a6,-(sp)
	tst.w	ScrollOn			; not yet
	beq.w	.done
	btst.b	#6,CIAAPRA			; a mouse button holds the text
	beq.w	.done
	btst.b	#2,CUSTOM+POTGOR		; right mouse button pressed?
	beq.w	.done
	move.l	ScrollPos(pc),d0		; one line up
	addi.l	#32,d0
	cmpi.l	#TEXTSCREEN2,d0			; end of the first copy?
	bne.s	.set
	move.l	#TEXTSCREEN,d0			; then it is the same as the start
.set
	move.l	d0,ScrollPos
	move.w	d0,CL_TextLo
	swap	d0
	move.w	d0,CL_TextHi
	move.l	ScrollPtr(pc),a0		; text
	lea	ScrollFont(pc),a1
	movem.l	ScrollLine(pc),a3-a4		; both copies of the new line
	moveq	#0,d1
	moveq	#0,d2
	move.b	(a0)+,d1			; two characters
	move.b	(a0)+,d2
	lea	0(a1,d2.w),a2
	lea	0(a1,d1.w),a1
	move.b	0(a1),0(a3)			; 15 lines * 2 characters * 2 copies
	move.b	0(a2),1(a3)
	move.b	0(a1),0(a4)
	move.b	0(a2),1(a4)
	move.b	$38(a1),$20(a3)
	move.b	$38(a2),$21(a3)
	move.b	$38(a1),$20(a4)
	move.b	$38(a2),$21(a4)
	move.b	$70(a1),$40(a3)
	move.b	$70(a2),$41(a3)
	move.b	$70(a1),$40(a4)
	move.b	$70(a2),$41(a4)
	move.b	$a8(a1),$60(a3)
	move.b	$a8(a2),$61(a3)
	move.b	$a8(a1),$60(a4)
	move.b	$a8(a2),$61(a4)
	move.b	$e0(a1),$80(a3)
	move.b	$e0(a2),$81(a3)
	move.b	$e0(a1),$80(a4)
	move.b	$e0(a2),$81(a4)
	move.b	$118(a1),$a0(a3)
	move.b	$118(a2),$a1(a3)
	move.b	$118(a1),$a0(a4)
	move.b	$118(a2),$a1(a4)
	move.b	$150(a1),$c0(a3)
	move.b	$150(a2),$c1(a3)
	move.b	$150(a1),$c0(a4)
	move.b	$150(a2),$c1(a4)
	move.b	$188(a1),$e0(a3)
	move.b	$188(a2),$e1(a3)
	move.b	$188(a1),$e0(a4)
	move.b	$188(a2),$e1(a4)
	move.b	$1c0(a1),$100(a3)
	move.b	$1c0(a2),$101(a3)
	move.b	$1c0(a1),$100(a4)
	move.b	$1c0(a2),$101(a4)
	move.b	$1f8(a1),$120(a3)
	move.b	$1f8(a2),$121(a3)
	move.b	$1f8(a1),$120(a4)
	move.b	$1f8(a2),$121(a4)
	move.b	$230(a1),$140(a3)
	move.b	$230(a2),$141(a3)
	move.b	$230(a1),$140(a4)
	move.b	$230(a2),$141(a4)
	move.b	$268(a1),$160(a3)
	move.b	$268(a2),$161(a3)
	move.b	$268(a1),$160(a4)
	move.b	$268(a2),$161(a4)
	move.b	$2a0(a1),$180(a3)
	move.b	$2a0(a2),$181(a3)
	move.b	$2a0(a1),$180(a4)
	move.b	$2a0(a2),$181(a4)
	move.b	$2d8(a1),$1a0(a3)
	move.b	$2d8(a2),$1a1(a3)
	move.b	$2d8(a1),$1a0(a4)
	move.b	$2d8(a2),$1a1(a4)
	move.b	$310(a1),$1c0(a3)
	move.b	$310(a2),$1c1(a3)
	move.b	$310(a1),$1c0(a4)
	move.b	$310(a2),$1c1(a4)
	addq.l	#2,a3
	addq.l	#2,a4
	tst.b	(a0)
	bpl.s	.store				; end of the line?
	cmpi.b	#$fe,(a0)
	bne.s	.restart			; $fe: next line of the text
	addq.l	#1,a0
	bra.s	.nextline
.restart
	lea	ScrollerText(pc),a0		; $ff: from the start
.nextline
	move.l	ScrollLinePtr(pc),a1
	tst.l	(a1)				; next line of the screens
	bpl.s	.got
	lea	ScrollLines(pc),a1
.got
	move.l	(a1)+,a3
	move.l	(a1)+,a4
	move.l	a1,ScrollLinePtr
.store
	move.l	a0,ScrollPtr
	movem.l	a3-a4,ScrollLine
.done
	movem.l	(sp)+,d0-d7/a0-a6
	rts
ScrollOn:
	dc.w	0
ScrollPos:
	dc.l	TEXTSCREEN+$200
ScrollPtr:
	dc.l	ScrollerText
ScrollLinePtr:
	dc.l	ScrollLines
ScrollLine:
	dc.l	TEXTSCREEN
	dc.l	TEXTSCREEN2
ScrollLines:
line	set	1
	rept	18
	dc.l	TEXTSCREEN+line*$200,TEXTSCREEN2+line*$200
line	set	line+1
	endr
	dc.l	TEXTSCREEN,TEXTSCREEN2,-1,-1
ScrollerText:
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"OH DEAR, THE END OF THE DEMO IS ",$fe
	dc.b	"   HERE ALREADY. BUT THEN IT'S  ",$fe
	dc.b	"QUALITY NOT QUANTITY YOU WANT TO",$fe
	dc.b	"          SEE ISN'T IT...       ",$fe
	dc.b	"                                ",$fe
	dc.b	" HERE ARE THE CREDITS AGAIN FOR ",$fe
	dc.b	"THOSE WHO MIGHT HAVE MISSED THEM",$fe
	dc.b	"                                ",$fe
	dc.b	"  CODE + DESIGN .... PARADROID  ",$fe
	dc.b	"  TITLE PIC .... FACET + DANNY  ",$fe
	dc.b	"  OTHER GFX ............ FACET  ",$fe
	dc.b	"  MUSIC ................. NUKE  ",$fe
	dc.b	"                                ",$fe
	dc.b	"   - -- ---------------- -- -   ",$fe
	dc.b	"                                ",$fe
	dc.b	"<< MOUSE BUTTONS TO HOLD TEXT >>",$fe
	dc.b	"                                ",$fe
	dc.b	"   - -- ---------------- -- -   ",$fe
	dc.b	"                                ",$fe
	dc.b	"THIS PRODUCTION WAS MEANT TO BE ",$fe
	dc.b	" RELEASED AT THE DESTINY PARTY  ",$fe
	dc.b	"IN ENGLAND BUT SEEING AS ALL THE",$fe
	dc.b	"COMPETITIONS HAD BEEN CANCELLED ",$fe
	dc.b	"I DECIDED TO LEAVE AND FINISH IT",$fe
	dc.b	"           AT HOME...           ",$fe
	dc.b	"                                ",$fe
	dc.b	" THE REASON GIVEN FOR THE COMPS ",$fe
	dc.b	"BEING CANCELLED WAS THAT A HARD ",$fe
	dc.b	"DRIVE HAD BEEN STOLEN, THE THING",$fe
	dc.b	" THAT I DON'T UNDERSTAND IS THAT",$fe
	dc.b	"WE WERE TOLD THAT EVERYTHING AT ",$fe
	dc.b	"   THE PARTY WAS INSURED, THIS  ",$fe
	dc.b	"WOULD MEAN THEY WOULD GET THE   ",$fe
	dc.b	" MONEY BACK ANYWAY, WHY DID THEY",$fe
	dc.b	"   TAKE ALL THE MONEY FROM THE  ",$fe
	dc.b	"COMPS... HERE IS ONE REASON THAT",$fe
	dc.b	"           I CAN GIVE!          ",$fe
	dc.b	"                                ",$fe
	dc.b	" DURING THE FIRST DAY A KEY HAD ",$fe
	dc.b	" GONE MISSING  (THEY SAY IT WAS ",$fe
	dc.b	" STOLEN)  FOR ONE OF THE DOORS, ",$fe
	dc.b	"AFTER A LONG SEARCH THEY DECIDED",$fe
	dc.b	" TO BREAK THE LOCK AND PAY FOR  ",$fe
	dc.b	"      THE DAMAGE OUT OF THE     ",$fe
	dc.b	"PRIZE MONEY,  LATER THAT EVENING",$fe
	dc.b	"THE KEY WAS FOUND UNDER DESTINYS",$fe
	dc.b	" KIT, TANTALUS/DESTINY WAS TOLD ",$fe
	dc.b	" BY ONE OF THE OTHER ORGANISERS ",$fe
	dc.b	"    AND THIS WAS HIS REPLY:-    ",$fe
	dc.b	"                                ",$fe
	dc.b	"(I WILL USE THE CLOSEST WORDS I ",$fe
	dc.b	"  ACTUALLY HEARD FROM TANTALUS  ",$fe
	dc.b	"   WHILE I STOOD CLOSE BY...)   ",$fe
	dc.b	"                                ",$fe
	dc.b	"              ----              ",$fe
	dc.b	"WELL TO BE HONEST, WE ARE CLOSE ",$fe
	dc.b	"TO THE RED AS IT IS SO KEEP THIS",$fe
	dc.b	" QUIET, THESE PARTIES COST MONEY",$fe
	dc.b	"            YOU KNOW...         ",$fe
	dc.b	"              ----              ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"HEY TANTALUS, I GUESS YOU DIDN'T",$fe
	dc.b	"SEE ME STANDING THERE AS I THINK",$fe
	dc.b	"  YOU WOULD NOT HAVE SAID IT... ",$fe
	dc.b	"  WERE YOUR COMMENTS ALSO THE   ",$fe
	dc.b	"REASON FOR KEEPING ALL THE PRIZE",$fe
	dc.b	"MONEY, IT WAS OBVIOUS THAT I WAS",$fe
	dc.b	"GOING TO WIN THE COMP DUE TO THE",$fe
	dc.b	" LACK OF COMPETITION, NOW I AND ",$fe
	dc.b	"   A LOT OF OTHER PEOPLE HAVE   ",$fe
	dc.b	"  NOTHING TO SHOW FOR OUR HARD  ",$fe
	dc.b	"   WORK YOU FUCKING BASTARD!!!  ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"NO DISRESPECT TO GLITCH WHO WAS ",$fe
	dc.b	"THE UNFORTUNATE VICTIM OF HAVING",$fe
	dc.b	"HIS HARD DRIVE STOLEN, IT'S JUST",$fe
	dc.b	" THAT TANTALUS IS GOING TO GET  ",$fe
	dc.b	"ALL THE MONEY BACK FOR IT ANYWAY",$fe
	dc.b	"  FROM THE INSURANCE COMPANY... ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"     MESSAGE TO SHAGRATT/LSD    ",$fe
	dc.b	"                                ",$fe
	dc.b	"I CAN'T WAIT FOR JESUS ON E'S 2.",$fe
	dc.b	" I JUST LOVE ALL THOSE FLASHING ",$fe
	dc.b	"COLOURS, BOB ROUTINES, ANIMATION",$fe
	dc.b	" AND ALL THE OTHER HARDCORE CODE",$fe
	dc.b	"      YOU MUST HAVE USED...     ",$fe
	dc.b	"DO YOU REALLY BELIEVE YOU SHOULD",$fe
	dc.b	" BE ABOVE ME IN THE UK CHART?! I",$fe
	dc.b	"  KNOW IT'S NOT YOUR FAULT THAT ",$fe
	dc.b	"ALL THOSE SAD LITTLE KIDS THINK ",$fe
	dc.b	" YOUR THE FUCKING BEST BUT YOU  ",$fe
	dc.b	"  COULD AT LEAST TELL THEM HOW  ",$fe
	dc.b	"    SHIT YOUR ROUTINES ARE!!!   ",$fe
	dc.b	"                                ",$fe
	dc.b	"IF YOU WANT TO REPLY TO THIS CAN",$fe
	dc.b	"  YOU DO IT IN A GOOD DISK MAG. ",$fe
	dc.b	"                                ",$fe
	dc.b	"RAW RULES - GRAPEVINE SUCKS SHIT",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"  - -- --- ---------- --- -- -  ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"  MESSAGE TO TELEMACH/(F)LAME   ",$fe
	dc.b	"                                ",$fe
	dc.b	"HOW CAN YOU BE SUCH A SAD TWAT!!",$fe
	dc.b	" I HOPE IT WAS ONLY DEVPAC YOU  ",$fe
	dc.b	"  TOOK OFF MY HARD DRIVE WHEN I ",$fe
	dc.b	"  WALKED INTO THE ROOM, I DON'T ",$fe
	dc.b	" WANT TO HEAR THAT MY SOURCE WAS",$fe
	dc.b	"     PRINTED IN GRAPEVINE...    ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	" PARADROID'S PARTY GREETS GO TO ",$fe
	dc.b	"THESE GUYS FOR MAKING THE PARTY ",$fe
	dc.b	"       SLIGHTLY BEARABLE:-      ",$fe
	dc.b	"                                ",$fe
	dc.b	" DATA . MUNGO . TDK . GRAFFITI  ",$fe
	dc.b	"GEMINI . DOOD . FLAPJACK CHARLIE",$fe
	dc.b	" RAVEN . MUTANT MANGO . HYDLIDE ",$fe
	dc.b	"     NOVA . MEGAWOG . EVIL C    ",$fe
	dc.b	"                                ",$fe
	dc.b	" AND TO THE GUYS IN FAIRLIGHT I ",$fe
	dc.b	"  NEVER GOT TO MEET, I HOPE YOU ",$fe
	dc.b	"           LIKE THIS            ",$fe
	dc.b	"    SPLATTERHOUSE EXCLUSIVE!    ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	" THATS ENOUGH FROM ME SO I WILL ",$fe
	dc.b	"  HAND OVER TO THE FUNGUS MAN.  ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	" HELLO, MAJIC MUSHROOM HERE.... ",$fe
	dc.b	"                                ",$fe
	dc.b	"HMM, I REALLY ENJOYED THE PARTY.",$fe
	dc.b	"  THE PARTY I MEAN IS THE ONE   ",$fe
	dc.b	"  IN AARS, DENMARK LAST XMAS!!  ",$fe
	dc.b	"                                ",$fe
	dc.b	"      NOT THE DESTINY PARTY     ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"A COUPLE OF MESSAGES AND GREETZ ",$fe
	dc.b	"FROM ME THEN I WILL BUGGER OFF. ",$fe
	dc.b	"                                ",$fe
	dc.b	"       TELEMACH/(F)LAME         ",$fe
	dc.b	" YOU DRUNKEN CUNT. WHY DID YOU  ",$fe
	dc.b	"NOT DIE FROM ALCOHOL POISONING? ",$fe
	dc.b	"                                ",$fe
	dc.b	"    COLIN/EX WORLD OF TWIST     ",$fe
	dc.b	" I WISH YOU CAME TO THE PARTY,  ",$fe
	dc.b	" YOU WOULD HAVE SORTED OUT A    ",$fe
	dc.b	"   COUPLE OF SHITEBOXES!!       ",$fe
	dc.b	"                                ",$fe
	dc.b	"     GREETINGS FROM ME TO:      ",$fe
	dc.b	"  SPLATT!, HOGSTER, EXECUTIONER ",$fe
	dc.b	" CEMI, GEMINI, FLAPJACK CHARLIE ",$fe
	dc.b	"  KERMIT, 8-BALL, MUTANT MANGO  ",$fe
	dc.b	"   DOOD, RAVEN, NOVA, HYDLIDE   ",$fe
	dc.b	"                                ",$fe
	dc.b	"           MJM OUT.....         ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"      <<< RINK A DINK! >>>      ",$fe
	dc.b	"  AN EX-PARTY RELEASE IN 1993.  ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$fe
	dc.b	"                                ",$ff
NoSprite:
	dc.l	0
GameColours:
	dc.w	$0253,$0c85,$0b75,$0a75,$0864,$0754,$0643,$0543
GameBack:
	dc.w	$0a76,$0a76,$0a76,$0a76,$0a76,$0a76,$0a76,$0a76
GameFade:					; 16 steps
	ds.w	128
GameGfx:					; 85 lines, 3 planes * 30 bytes
	incbin	"data/end_game.bin"		; 7650 bytes
OverGfx:
	incbin	"data/end_over.bin"		; 7650 bytes
ScrollFont:					; 56 characters, 8 * 15 pixels
	incbin	"data/end_font.bin"		; 840 bytes
