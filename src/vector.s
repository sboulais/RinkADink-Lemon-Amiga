*----------------------------------------------------------------------------
* vector.s - Credits, line vectors and the falling star
*----------------------------------------------------------------------------

	include	"hardware.i"

SCREENB		equ	$5e2b4		; free memory behind this part
ANIMATION1	equ	$58000		; the three animations in the extra memory
ANIMATION2	equ	$65cd9
ANIMATION3	equ	$70ece

	org	$3c000


*----------------------------------------------------------------------------
* The credits with their turntable, three animations with lines, and the way
* to them: a square.  All of it was unpacked while the addresses were shown.
*----------------------------------------------------------------------------
Vectors:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	d0,ExtMem			; where to find everything
	move.l	d1,FrameRoutine
	move.l	d2,FramePtr
	move.l	d3,UnpackPtr
	move.l	d4,DiskPtr
	move.l	d5,SixthPtr
	bsr.w	WaitVBL
	move.l	#CL_DiscRises,COP1LC(a6)
	move.w	d0,COPJMP1(a6)			; start: only COLOR00
	move.l	FramePtr(pc),a5
; All the colour fades are calculated in advance.
	clr.l	(a5)
	lea	NameFade1,a0			; first name: 16 steps, 7 colours
	lea	NameBlack,a1
	lea	NameColours1,a2
	moveq	#16,d0
	moveq	#7,d1
	bsr.w	MakeFade
	lea	NameFade2,a0			; second name
	lea	NameBlack,a1
	lea	NameColours2,a2
	moveq	#16,d0
	moveq	#7,d1
	bsr.w	MakeFade
	lea	NameFade3,a0			; third name
	lea	NameBlack,a1
	lea	NameColours3,a2
	moveq	#16,d0
	moveq	#7,d1
	bsr.w	MakeFade
	lea	DiscFade,a0			; white -> black disc
	lea	DiscWhite,a1
	lea	DiscColours,a2
	moveq	#32,d0
	moveq	#3,d1
	bsr.w	MakeFade
	lea	AnimFade1,a0			; animations: black -> green
	lea	AnimBlack,a1
	lea	AnimGreen,a2
	moveq	#32,d0
	moveq	#5,d1
	bsr.w	MakeFade
	lea	AnimFade2,a0
	lea	AnimGreen,a1			; green -> white
	lea	AnimWhite,a2
	moveq	#16,d0
	moveq	#5,d1
	bsr.w	MakeFade
	lea	AnimFade3,a0
	lea	AnimWhite,a1			; white -> blue
	lea	AnimBlue,a2
	moveq	#16,d0
	moveq	#5,d1
	bsr.w	MakeFade
	lea	AnimFade4,a0
	lea	AnimBlue,a1			; blue -> white
	lea	AnimWhite,a2
	moveq	#16,d0
	moveq	#5,d1
	bsr.w	MakeFade
	lea	AnimFade5,a0			; white -> yellow
	lea	AnimWhite,a1
	lea	AnimYellow,a2
	moveq	#16,d0
	moveq	#5,d1
	bsr.w	MakeFade
	lea	AnimFade6,a0			; yellow -> black
	lea	AnimYellow,a1
	lea	AnimBlack,a2
	moveq	#32,d0
	moveq	#5,d1
	bsr.w	MakeFade
	lea	StarFade,a0			; star: black -> green background
	lea	StarBlack,a1
	lea	StarGreen,a2
	moveq	#32,d0
	moveq	#1,d1
	bsr.w	MakeFade
.wait2
	cmpi.l	#2,(a5)
	blt.s	.wait2
	beq.s	.intime				; exactly in time
.toolate
	clr.w	CUSTOM+COLOR00			; too slow: black flash until the
	btst.b	#6,CIAAPRA			; left button is pressed
	bne.s	.toolate
.intime
	bsr.w	DiscRises			; the disc rises
	move.l	#TitleCode,TitlePtr		; "CODE"
	bsr.w	MoveTitle			; moves in and wobbles
	move.l	#NameParadroid,NamePtr		; Paradroid
	move.l	#NameFade1,NameFadePtr
	bsr.w	ShowName			; the name: from far away and back
	bsr.w	MoveTitle			; "CODE" moves out
	move.l	#TitleMusic,TitlePtr		; "MUSIC"
	bsr.w	MoveTitle
	move.l	#NameNuke,NamePtr		; Nuke
	move.l	#NameFade2,NameFadePtr
	bsr.w	ShowName
	bsr.w	MoveTitle
	move.l	#TitleGfx,TitlePtr		; "GFX"
	bsr.w	MoveTitle
	move.l	#NameFacetDanny,NamePtr		; Facet + Danny
	move.l	#NameFade3,NameFadePtr
	bsr.w	ShowName
	bsr.w	MoveTitle
	bsr.w	DiscLeaves			; the disc leaves
	bsr.w	SquareToWindow			; the square
	bsr.w	ShowAnimations			; animations
	bsr.w	FallingStar			; falling star
	movem.l	(sp)+,d0-d7/a0-a6
	rts
ExtMem:						; extra memory: the animations are there
	dc.l	0
FrameRoutine:
	dc.l	0
FramePtr:					; pointer to the frame counter
	dc.l	0
UnpackPtr:					; (not used here)
	dc.l	0
DiskPtr:					; (nor this one)
	dc.l	0
SixthPtr:					; (the main program does not even set this one)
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
* Wait for the top of the frame: clear the request, then poll it.
*----------------------------------------------------------------------------
WaitVBL:
	move.w	#$20,INTREQ(a6)			; clear requests VERTB
.loop
	btst.b	#5,INTREQR+1(a6)		; wait for the vertical blank
	beq.s	.loop
	rts

*----------------------------------------------------------------------------
* The black disc rises from below, out of a white flash.
*----------------------------------------------------------------------------
DiscRises:
	lea	DiscPositions(pc),a0
	lea	DiscFade(pc),a1
.step
	bsr.w	WaitVBL
	move.w	(a1),CL_DiscCol0		; the colours
	move.w	(a1)+,CL_DiscCol2
	move.w	(a1)+,CL_DiscCol4
	move.w	(a1)+,CL_DiscCol4b
	move.w	(a0)+,d0			; position: 120 lines down to 0
	move.w	d0,d1
	addi.b	#40,d0				; top: bitplanes on
	addi.b	#$82,d1				; bottom: repeat the last line
	move.b	d0,CL_DiscTop
	move.b	d1,CL_DiscBottom
	cmpi.w	#-1,(a0)
	bne.s	.step
	rts
DiscPositions:
	dc.w	$0078,$0072,$006c,$0066,$0060,$005b,$0055,$004f
	dc.w	$004a,$0044,$003f,$003a,$0035,$0030,$002c,$0027
	dc.w	$0023,$001f,$001b,$0017,$0014,$0011,$000e,$000b
	dc.w	$0009,$0007,$0005,$0003,$0002,$0001,$0000,$0000
	dc.w	$ffff
DiscWhite:
	dc.w	$0fff,$0fff,$0fff
DiscColours:
	dc.w	$0324,$0888,$0000
DiscFade:					; 32 steps of 3 colours
	ds.w	96

*----------------------------------------------------------------------------
* A name comes from far away, very slowly at the end, and goes back.
*----------------------------------------------------------------------------
ShowName:
	move.w	#-1,NameDistance		; far away
	move.w	#0,NameBright			; and dark
	lea	NameBrights(pc),a4
	lea	NameDistances(pc),a5
.frame
	bsr.w	WaitVBL
	move.l	#CL_Credits,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	bsr.w	DrawName			; one picture
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	tst.w	(a5)				; end of the table
	beq.s	.done
	move.w	(a4)+,NameBright		; brightness
	move.w	(a5)+,NameDistance		; distance
	bra.s	.frame
.done
	rts
NameBlack:
	ds.w	15
NameColours1:					; pastel: the plasma for the names
	dc.w	$0b9a,$0b99,$0b98,$0b88,$0a88,$0988,$0445
NameColours2:
	dc.w	$0b9a,$0b99,$0b98,$0b88,$0a88,$0988,$0445
NameColours3:
	dc.w	$0b9a,$0b99,$0b98,$0b88,$0a88,$0988,$0445
NameFade1:					; 16 steps of 7 colours each
	ds.w	112
NameFade2:
	ds.w	112
NameFade3:
	ds.w	112

*----------------------------------------------------------------------------
* Titles on the disc.  Called once to bring one in, and once more to get rid of it.
*----------------------------------------------------------------------------
MoveTitle:
	bsr.w	WaitVBL
	move.l	#CL_Credits,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	cmpi.w	#2,TitleState
	beq.s	.leave				; is there a title at all?
	move.w	#112,TitleX			; start at the right side
	clr.w	TitleState
.in
	bsr.w	WaitVBL
	bsr.w	DrawTitle
	cmpi.w	#2,TitleState
	bne.s	.in				; until it is standing still
	rts
.leave
	bsr.w	WaitVBL
	move.l	#CL_Credits,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
.out
	bsr.w	WaitVBL
	bsr.w	DrawTitle
	cmpi.w	#3,TitleState
	bne.s	.out				; until it has gone
	rts

*----------------------------------------------------------------------------
* The disc leaves through the top of the screen, faster and faster.
*----------------------------------------------------------------------------
DiscLeaves:
	bsr.w	WaitVBL
	move.l	#CL_DiscLeaves,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
.frame
	bsr.w	WaitVBL
	move.w	CL_LeaveHi(pc),d0		; first line of the picture
	swap	d0
	move.w	CL_LeaveLo(pc),d0
	move.w	DiscSpeed(pc),d1
	sub.b	d1,CL_LeaveEnd			; end of the picture: further up
	muls.w	#84,d1				; 3 planes * 28 bytes
	add.l	d1,d0
	cmpi.l	#DiscLastLine,d0		; not further than the last line
	ble.s	.set
	move.l	#DiscLastLine,d0
	move.b	#28,CL_LeaveEnd
.set
	lea	CL_LeaveHi(pc),a0
	moveq	#2,d1
.plane
	move.w	d0,4(a0)
	swap	d0
	move.w	d0,(a0)
	swap	d0
	addi.l	#28,d0
	addq.l	#8,a0
	dbf	d1,.plane
	addi.w	#1,DiscSpeed
	cmpi.w	#8,DiscSpeed
	ble.s	.speed				; up to 8 lines per frame
	move.w	#8,DiscSpeed
.speed
	cmpi.b	#28,CL_LeaveEnd
	bne.s	.frame
	rts
DiscSpeed:
	dc.w	0
CL_DiscLeaves:
	dc.w	DIWSTRT,$1c61
	dc.w	DIWSTOP,$34d1
	dc.w	DDFSTRT,$0050
	dc.w	DDFSTOP,$00b8
	dc.w	BPL1MOD,$0038
	dc.w	BPL2MOD,$0038
	dc.w	BPLCON0,$3200			; 3 bitplanes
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
	dc.w	COLOR02,$0888
	dc.w	COLOR03,$0324
	dc.w	COLOR04,$0000
	dc.w	$1b0f,$fffe			; wait line 27
	dc.w	BPL1PTH
CL_LeaveHi:
	dc.w	$0004
	dc.w	BPL1PTL
CL_LeaveLo:
	dc.w	$32a2
	dc.w	BPL2PTH,(DiscSpace+28)>>16,BPL2PTL,(DiscSpace+28)&$ffff
	dc.w	BPL3PTH,(DiscSpace+56)>>16,BPL3PTL,(DiscSpace+56)&$ffff
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0324
CL_LeaveEnd:
	dc.w	$820f,$fffe			; wait line 130
	dc.w	BPL1MOD,$ffe4
	dc.w	BPL2MOD,$ffe4
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list

*----------------------------------------------------------------------------
* One frame of a title.  It moves in, stops, and wobbles like jelly: line y is moved
* by y * y * amplitude * wave.
*----------------------------------------------------------------------------
DrawTitle:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	TitleScreen2(pc),d0		; swap the two buffers
	move.l	TitleScreen1(pc),TitleScreen2
	move.l	d0,TitleScreen1
	addi.l	#18,d0				; the left margin: 18 bytes
	moveq	#2,d1
	lea	CL_TitlePlanes(pc),a0
.plane
	move.w	d0,4(a0)
	swap	d0
	move.w	d0,(a0)
	swap	d0
	addi.l	#64,d0				; 64 bytes per line and plane
	addq.l	#8,a0
	dbf	d1,.plane
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	#0,BLTCON1(a6)
	move.w	#$fffe,BLTAMOD(a6)
	move.w	#$2c,BLTDMOD(a6)		; the source is one word narrower
	move.l	#$ffff0000,BLTAFWM(a6)		; than the blit: mask the last word
	move.l	TitleScreen2(pc),a0
	lea	$1e(a0),a0
	move.l	TitlePtr(pc),a1			; title
	lea	TitleShifts(pc),a3
	move.w	TitleX(pc),d5			; x position
	move.w	#202,d6				; 3 planes * 10 words
	moveq	#47,d7				; 48 lines
	clr.w	TitleLine
	cmpi.w	#1,TitleState
	bne.s	.line				; wobbling?
	move.l	TitleWavePtr(pc),a5
	move.w	(a5),TitleWave			; next value of the wave
	addq.w	#6,a5
	move.l	a5,TitleWavePtr
.line
	move.w	d5,d0
	cmpi.w	#1,TitleState
	bne.s	.straight
	move.w	TitleLine,d2
	muls.w	d2,d2				; y * y
	move.w	TitleAmplitude(pc),d3
	muls.w	TitleWave(pc),d3		; * amplitude * wave
	swap	d3
	muls.w	d2,d3
	swap	d3
	tst.w	d3
	bpl.s	.positive			; round towards zero
	addq.w	#1,d0
.positive
	add.w	d3,d0
.straight
	moveq	#15,d1
	and.b	d0,d1				; shift: x & 15
	add.w	d1,d1
	asr.w	#4,d0				; and the word
	add.w	d0,d0
	lea	2(a0,d0.w),a2
.wait2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait2
	move.w	0(a3,d1.w),BLTCON0(a6)
	movem.l	a1-a2,BLTAPT(a6)		; one line of the title
	move.w	d6,BLTSIZE(a6)
	lea	$c0(a0),a0			; next line on the screen
	lea	$36(a1),a1			; 3 * 18 bytes
	addq.w	#1,TitleLine
	dbf	d7,.line
	tst.w	TitleState
	bne.s	.state1
	subq.w	#8,TitleX			; state 0: 8 pixels to the left
	cmpi.w	#-80,TitleX			; arrived?
	bne.s	.state1
	move.w	#-72,TitleX
	move.w	#1,TitleState			; state 1: wobble
	move.l	#TitleWaves,TitleWavePtr
	move.w	#$1000,TitleAmplitude		; amplitude
	bra.s	.done
.state1
	cmpi.w	#1,TitleState
	bne.s	.state2
	subi.w	#52,TitleAmplitude		; less and less
	bpl.s	.done
	move.w	#2,TitleState			; state 2: stands still
	clr.w	TitleSpeed
	bra.s	.done
.state2
	cmpi.w	#2,TitleState
	bne.s	.done
	addq.w	#1,TitleSpeed			; faster and faster to the left
	cmpi.w	#8,TitleSpeed
	ble.s	.faster
	move.w	#8,TitleSpeed
.faster
	move.w	TitleSpeed(pc),d0
	sub.w	d0,TitleX
	cmpi.w	#$ff00,TitleX			; gone?
	bgt.s	.done
	move.w	#3,TitleState			; state 3
.done
	movem.l	(sp)+,d0-d7/a0-a6
	rts
TitleShifts:					; BLTCON0: x & 15, A -> D
	dc.w	$09f0,$19f0,$29f0,$39f0,$49f0,$59f0,$69f0,$79f0
	dc.w	$89f0,$99f0,$a9f0,$b9f0,$c9f0,$d9f0,$e9f0,$f9f0
TitleState:					; 0 in, 1 wobble, 2 stands or leaves, 3 gone
	dc.w	0
TitleX:
	dc.w	$0070
TitleWave:
	dc.w	0
TitleSpeed:
	dc.w	0
TitleWavePtr:
	dc.l	TitleWaves
TitlePtr:
	dc.l	0
TitleScreen1:
	dc.l	TitleScreenA
TitleScreen2:
	dc.l	TitleScreenB
TitleLine:
	dc.w	0
TitleAmplitude:
	dc.w	$0100
TitleWaves:
	dc.w	$0000,$fcdd,$f9bb,$f69d,$f385,$f074,$ed6d,$ea71
	dc.w	$e783,$e4a4,$e1d6,$df1a,$dc73,$d9e1,$d767,$d506
	dc.w	$d2c0,$d095,$ce88,$cc99,$caca,$c91c,$c790,$c626
	dc.w	$c4e0,$c3bf,$c2c2,$c1ec,$c13c,$c0b2,$c050,$c015
	dc.w	$c001,$c015,$c050,$c0b2,$c13c,$c1ec,$c2c2,$c3bf
	dc.w	$c4e0,$c626,$c790,$c91c,$caca,$cc99,$ce88,$d095
	dc.w	$d2c0,$d506,$d767,$d9e1,$dc72,$df1a,$e1d6,$e4a4
	dc.w	$e783,$ea71,$ed6d,$f074,$f385,$f69d,$f9bb,$fcdd
	dc.w	$0000,$0324,$0646,$0964,$0c7c,$0f8d,$1294,$1590
	dc.w	$187e,$1b5d,$1e2b,$20e7,$238f,$2620,$289a,$2afb
	dc.w	$2d41,$2f6c,$3179,$3368,$3537,$36e5,$3871,$39db
	dc.w	$3b21,$3c42,$3d3f,$3e15,$3ec5,$3f4f,$3fb1,$3fec
	dc.w	$4000,$3fec,$3fb1,$3f4f,$3ec5,$3e15,$3d3f,$3c42
	dc.w	$3b21,$39db,$3871,$36e5,$3537,$3368,$3179,$2f6c
	dc.w	$2d41,$2afb,$289a,$2620,$238e,$20e7,$1e2b,$1b5d
	dc.w	$187e,$1590,$1294,$0f8d,$0c7c,$0964,$0646,$0324
	dc.w	$0000,$fcdd,$f9bb,$f69d,$f385,$f074,$ed6d,$ea71
	dc.w	$e783,$e4a4,$e1d6,$df1a,$dc73,$d9e1,$d767,$d506
	dc.w	$d2c0,$d095,$ce88,$cc99,$caca,$c91c,$c790,$c626
	dc.w	$c4e0,$c3bf,$c2c2,$c1ec,$c13c,$c0b2,$c050,$c015
	dc.w	$c001,$c015,$c050,$c0b2,$c13c,$c1ec,$c2c2,$c3bf
	dc.w	$c4e0,$c626,$c790,$c91c,$caca,$cc99,$ce88,$d095
	dc.w	$d2c0,$d506,$d767,$d9e1,$dc72,$df1a,$e1d6,$e4a4
	dc.w	$e783,$ea71,$ed6d,$f074,$f385,$f69d,$f9bb,$fcdd
	dc.w	$0000,$0324,$0646,$0964,$0c7c,$0f8d,$1294,$1590
	dc.w	$187e,$1b5d,$1e2b,$20e7,$238f,$2620,$289a,$2afb
	dc.w	$2d41,$2f6c,$3179,$3368,$3537,$36e5,$3871,$39db
	dc.w	$3b21,$3c42,$3d3f,$3e15,$3ec5,$3f4f,$3fb1,$3fec
	dc.w	$4000,$3fec,$3fb1,$3f4f,$3ec5,$3e15,$3d3f,$3c42
	dc.w	$3b21,$39db,$3871,$36e5,$3537,$3368,$3179,$2f6c
	dc.w	$2d41,$2afb,$289a,$2620,$238e,$20e7,$1e2b,$1b5d
	dc.w	$187e,$1590,$1294,$0f8d,$0c7c,$0964,$0646,$0324
	dc.w	$0000,$fcdd,$f9bb,$f69d,$f385,$f074,$ed6d,$ea71
	dc.w	$e783,$e4a4,$e1d6,$df1a,$dc73,$d9e1,$d767,$d506
	dc.w	$d2c0,$d095,$ce88,$cc99,$caca,$c91c,$c790,$c626
	dc.w	$c4e0,$c3bf,$c2c2,$c1ec,$c13c,$c0b2,$c050,$c015
	dc.w	$c001,$c015,$c050,$c0b2,$c13c,$c1ec,$c2c2,$c3bf
	dc.w	$c4e0,$c626,$c790,$c91c,$caca,$cc99,$ce88,$d095
	dc.w	$d2c0,$d506,$d767,$d9e1,$dc72,$df1a,$e1d6,$e4a4
	dc.w	$e783,$ea71,$ed6d,$f074,$f385,$f69d,$f9bb,$fcdd
	dc.w	$0000,$0324,$0646,$0964,$0c7c,$0f8d,$1294,$1590
	dc.w	$187e,$1b5d,$1e2b,$20e7,$238f,$2620,$289a,$2afb
	dc.w	$2d41,$2f6c,$3179,$3368,$3537,$36e5,$3871,$39db
	dc.w	$3b21,$3c42,$3d3f,$3e15,$3ec5,$3f4f,$3fb1,$3fec
	dc.w	$4000,$3fec,$3fb1,$3f4f,$3ec5,$3e15,$3d3f,$3c42
	dc.w	$3b21,$39db,$3871,$36e5,$3537,$3368,$3179,$2f6c
	dc.w	$2d41,$2afb,$289a,$2620,$238e,$20e7,$1e2b,$1b5d
	dc.w	$187e,$1590,$1294,$0f8d,$0c7c,$0964,$0646,$0324
	dc.w	$0000,$fcdd,$f9bb,$f69d,$f385,$f074,$ed6d,$ea71
	dc.w	$e783,$e4a4,$e1d6,$df1a,$dc73,$d9e1,$d767,$d506
	dc.w	$d2c0,$d095,$ce88,$cc99,$caca,$c91c,$c790,$c626
	dc.w	$c4e0,$c3bf,$c2c2,$c1ec,$c13c,$c0b2,$c050,$c015
	dc.w	$c001,$c015,$c050,$c0b2,$c13c,$c1ec,$c2c2,$c3bf
	dc.w	$c4e0,$c626,$c790,$c91c,$caca,$cc99,$ce88,$d095
	dc.w	$d2c0,$d506,$d767,$d9e1,$dc72,$df1a,$e1d6,$e4a4
	dc.w	$e783,$ea71,$ed6d,$f074,$f385,$f69d,$f9bb,$fcdd
	dc.w	$0000,$0324,$0646,$0964,$0c7c,$0f8d,$1294,$1590
	dc.w	$187e,$1b5d,$1e2b,$20e7,$238f,$2620,$289a,$2afb
	dc.w	$2d41,$2f6c,$3179,$3368,$3537,$36e5,$3871,$39db
	dc.w	$3b21,$3c42,$3d3f,$3e15,$3ec5,$3f4f,$3fb1,$3fec
	dc.w	$4000,$3fec,$3fb1,$3f4f,$3ec5,$3e15,$3d3f,$3c42
	dc.w	$3b21,$39db,$3871,$36e5,$3537,$3368,$3179,$2f6c
	dc.w	$2d41,$2afb,$289a,$2620,$238e,$20e7,$1e2b,$1b5d
	dc.w	$187e,$1590,$1294,$0f8d,$0c7c,$0964,$0646,$0324
CL_DiscRises:
	dc.w	DIWSTRT,$2861
	dc.w	DIWSTOP,$34d1
	dc.w	DDFSTRT,$0050
	dc.w	DDFSTOP,$00b8
	dc.w	BPL1MOD,$0038
	dc.w	BPL2MOD,$0038
	dc.w	BPLCON0,$0200			; 0 bitplanes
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
	dc.w	BPL1PTH,DiscGfx>>16,BPL1PTL,DiscGfx&$ffff
	dc.w	BPL2PTH,(DiscGfx+28)>>16,BPL2PTL,(DiscGfx+28)&$ffff
	dc.w	BPL3PTH,(DiscGfx+56)>>16,BPL3PTL,(DiscGfx+56)&$ffff
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00
CL_DiscCol0:
	dc.w	$0fff
	dc.w	COLOR03
CL_DiscCol2:
	dc.w	$0fff
	dc.w	COLOR02
CL_DiscCol4:
	dc.w	$0fff
	dc.w	COLOR04
CL_DiscCol4b:
	dc.w	$0fff
CL_DiscTop:
	dc.w	$280f,$fffe			; wait line 40
	dc.w	BPLCON0,$3200			; 3 bitplanes
CL_DiscBottom:
	dc.w	$820f,$fffe			; wait line 130
	dc.w	BPL1MOD,$ffe4
	dc.w	BPL2MOD,$ffe4
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list

*----------------------------------------------------------------------------
* One picture of a zooming name: 96 * 20 pixels in 8 colours, in every size.
*
* HOW: a name is stored as a list of its EDGES - a pixel is set if it differs from
* the one at its left.  To make it wider, the blitter puts each of the 96 columns, only
* one dot wide, somewhere else, and then it fills the gaps in one go (exclusive
* fill).  The height costs nothing: the copper shows each of the 20 lines again
* and again, until its next WAIT.  Only these 21 WAITs have to be changed.
*----------------------------------------------------------------------------
DrawName:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	NameScreen2(pc),d0		; swap screens
	move.l	NameScreen1(pc),NameScreen2
	move.l	d0,NameScreen1
	move.l	NameRows2(pc),d0		; and their copper lists
	move.l	NameRows1(pc),NameRows2
	move.l	d0,NameRows1
	move.w	d0,CL_NameLo			; jump at the end of the main list
	swap	d0
	move.w	d0,CL_NameHi
.wait1
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait1
	move.w	#0,BLTDMOD(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.l	NameScreen2(pc),BLTDPT(a6)
	move.w	#$f16,BLTSIZE(a6)		; 20 lines * 3 planes, 22 words
	move.l	NameFadePtr(pc),a0		; colours of this brightness
	move.w	NameBright(pc),d0
	mulu.w	#14,d0
	add.l	d0,a0
	lea	CL_NameColours,a1
	moveq	#6,d1
.colour
	move.w	(a0)+,(a1)
	addq.l	#4,a1
	dbf	d1,.colour
	movem.w	NameSize(pc),d1-d3		; half width, half height, distance
	muls.w	#$200,d1			; perspective: size * 512
	muls.w	#$200,d2
	addi.w	#$200,d3			; / (512 + distance)
	beq.s	.behind
	divs.w	d3,d1
	divs.w	d3,d2
.behind
	movem.w	d1-d2,NameWidthNow
	lea	NameColumns,a0			; x position of the 96 columns:
	move.w	#176,d0				; from centre - width
	moveq	#95,d7
	move.w	NameWidthNow(pc),d1		; to centre + width
	move.w	d1,d2
	not.w	d2
	add.w	d0,d1
	add.w	d0,d2
	move.w	d2,d3
	sub.w	d1,d3
	ext.l	d1
	ext.l	d3				; 24.8 fixed point
	asl.l	#8,d1
	asl.l	#8,d3
	divs.w	#96,d3				; steps
	ext.l	d3
.column
	move.l	d1,d4
	asr.l	#8,d4
	move.w	d4,(a0)+
	add.l	d3,d1
	dbf	d7,.column
	lea	NameColumns,a0
	move.l	NameScreen2(pc),a1
	move.l	NamePtr(pc),a2			; the name
	lea	NameShifts,a3
.wait2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait2
	move.l	#$ffffffff,BLTAFWM(a6)
	move.w	#$be,BLTAMOD(a6)
	move.w	#$2a,BLTBMOD(a6)		; the source is 96 words wide
	move.w	#$2a,BLTDMOD(a6)
	move.w	#$15f,d5			; right edge of the screen
	move.w	#$f01,d6			; 60 lines * 1 word
	moveq	#95,d7
.copy
	move.w	(a0)+,d0
	bmi.s	.next				; left of the screen: leave it out
	cmp.w	d5,d0
	ble.s	.inside
	move.w	d5,d0				; right of it: the end of the line
.inside
	moveq	#15,d1
	and.w	d0,d1
	add.b	d1,d1				; shift: x & 15
	asr.w	#4,d0
	add.w	d0,d0
	lea	0(a1,d0.w),a5
.wait3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait3
	move.l	a2,BLTAPT(a6)
	move.l	a5,BLTBPT(a6)			; column of edges, one bit
	move.l	a5,BLTDPT(a6)			; exclusive or with the screen,
	move.w	0(a3,d1.w),BLTCON0(a6)		; as the columns can share a pixel
	move.w	d6,BLTSIZE(a6)
.next
	addq.l	#2,a2
	dbf	d7,.copy
.wait4
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait4
	move.l	#$9f0001a,BLTCON0(a6)		; now fill, all three planes
	move.l	#0,BLTAMOD(a6)
	move.l	#$ffffffff,BLTAFWM(a6)
	move.l	NameScreen2(pc),d0
	addi.l	#$a4e,d0			; last word (descending)
	move.l	d0,BLTDPT(a6)
	move.l	d0,BLTAPT(a6)
	move.w	#$f16,BLTSIZE(a6)		; 60 lines x 22 words
	move.l	NameRows2(pc),a0		; now the height: 21 WAITs
	move.w	#80,d0				; centre
	moveq	#20,d7
	move.w	NameHeightNow(pc),d1
	move.w	d1,d2
	not.w	d2
	add.w	d0,d1
	add.w	d0,d2
	move.w	d2,d3
	sub.w	d1,d3
	ext.l	d1
	ext.l	d3
	asl.l	#8,d1
	asl.l	#8,d3
	divs.w	#19,d3				; / 19
	ext.l	d3
	move.l	#$ffdffffe,d5			; WAIT for the end of line 255
.row
	move.l	d1,d4
	asr.l	#8,d4
	addi.w	#132,d4				; position in the copper list
	move.b	d4,(a0)				; line of this WAIT
	lea	$20(a0),a0
	move.l	#$1fe0000,-$24(a0)		; normally the MOVE before is a NOP
	cmpi.w	#255,d4				; first one below line 255?
	ble.s	.above
	move.l	d5,-$24(a0)			; then it becomes the $ffdf WAIT
	move.l	#$1fe0000,d5
.above
	add.l	d3,d1
	dbf	d7,.row
	move.l	d5,(a0)				; or it comes at the end
	movem.l	(sp)+,d0-d7/a0-a6
	rts
NameShifts:					; BLTCON0: x & 15, A xor B
	dc.w	$0d3c,$1d3c,$2d3c,$3d3c,$4d3c,$5d3c,$6d3c,$7d3c
	dc.w	$8d3c,$9d3c,$ad3c,$bd3c,$cd3c,$dd3c,$ed3c,$fd3c
NameScreen1:
	dc.l	NameScreenA
NameScreen2:
	dc.l	NameScreenB
NameRows1:
	dc.l	CL_NameRows1
NameRows2:
	dc.l	CL_NameRows2
NameSize:					; half width, half height
	dc.w	$ffd0,$fff6
NameDistance:
	dc.w	$ffff
NameBright:
	dc.w	0
NameWidthNow:
	dc.w	0
NameHeightNow:
	dc.w	0
NamePtr:
	dc.l	NameParadroid
NameFadePtr:
	dc.l	NameFade1
NameColumns:
	dc.w	$0000,$0003,$0006,$0009,$000c,$000f,$0012,$0015
	dc.w	$0018,$001b,$001e,$0021,$0024,$0027,$002a,$002d
	dc.w	$0030,$0033,$0036,$0039,$003c,$003f,$0042,$0045
	dc.w	$0048,$004b,$004e,$0051,$0054,$0057,$005a,$005d
	dc.w	$0060,$0063,$0066,$0069,$006c,$006f,$0072,$0075
	dc.w	$0078,$007b,$007e,$0081,$0084,$0087,$008a,$008d
	dc.w	$0090,$0093,$0096,$0099,$009c,$009f,$00a2,$00a5
	dc.w	$00a8,$00ab,$00ae,$00b1,$00b4,$00b7,$00ba,$00bd
	dc.w	$00c0,$00c3,$00c6,$00c9,$00cc,$00cf,$00d2,$00d5
	dc.w	$00d8,$00db,$00de,$00e1,$00e4,$00e7,$00ea,$00ed
	dc.w	$00f0,$00f3,$00f6,$00f9,$00fc,$00ff,$0102,$0105
	dc.w	$0108,$010b,$010e,$0111,$0114,$0117,$011a,$011d
NameDistances:					; 0 = end
	dc.w	$ffff,$fff8,$fff1,$ffea,$ffe2,$ffdb,$ffd4,$ffcc
	dc.w	$ffc5,$ffbe,$ffb7,$ffaf,$ffa8,$ffa1,$ff9a,$ff93
	dc.w	$ff8c,$ff84,$ff7d,$ff76,$ff6f,$ff69,$ff62,$ff5b
	dc.w	$ff54,$ff4d,$ff47,$ff40,$ff39,$ff33,$ff2c,$ff26
	dc.w	$ff1f,$ff19,$ff13,$ff0d,$ff07,$ff01,$fefb,$fef5
	dc.w	$feef,$fee9,$fee3,$fede,$fed8,$fed3,$fecd,$fec8
	dc.w	$fec3,$febe,$feb9,$feb4,$feaf,$feaa,$fea5,$fea1
	dc.w	$fe9c,$fe98,$fe93,$fe8f,$fe8b,$fe87,$fe83,$fe7f
	dc.w	$fe7c,$fe78,$fe74,$fe71,$fe6e,$fe6b,$fe67,$fe64
	dc.w	$fe62,$fe5f,$fe5c,$fe5a,$fe57,$fe55,$fe53,$fe51
	dc.w	$fe4f,$fe4d,$fe4b,$fe4a,$fe48,$fe47,$fe45,$fe44
	dc.w	$fe43,$fe42,$fe42,$fe41,$fe41,$fe41,$fe41,$fe41
	dc.w	$fe41,$fe41,$fe42,$fe42,$fe43,$fe44,$fe45,$fe47
	dc.w	$fe48,$fe4a,$fe4b,$fe4d,$fe4f,$fe51,$fe53,$fe55
	dc.w	$fe57,$fe5a,$fe5c,$fe5f,$fe62,$fe64,$fe67,$fe6b
	dc.w	$fe6e,$fe71,$fe74,$fe78,$fe7c,$fe7f,$fe83,$fe87
	dc.w	$fe8b,$fe8f,$fe93,$fe98,$fe9c,$fea1,$fea5,$feaa
	dc.w	$feaf,$feb4,$feb9,$febe,$fec3,$fec8,$fecd,$fed3
	dc.w	$fed8,$fede,$fee3,$fee9,$feef,$fef5,$fefb,$ff01
	dc.w	$ff07,$ff0d,$ff13,$ff19,$ff20,$ff26,$ff2c,$ff33
	dc.w	$ff39,$ff40,$ff47,$ff4d,$ff54,$ff5b,$ff62,$ff69
	dc.w	$ff6f,$ff76,$ff7d,$ff84,$ff8c,$ff93,$ff9a,$ffa1
	dc.w	$ffa8,$ffaf,$ffb7,$ffbe,$ffc5,$ffcc,$ffd4,$ffdb
	dc.w	$ffe2,$ffea,$fff1,$fff8,$0000
NameBrights:
	dc.w	$0000,$0000,$0001,$0001,$0002,$0002,$0003,$0003
	dc.w	$0004,$0004,$0005,$0005,$0006,$0006,$0007,$0007
	dc.w	$0008,$0008,$0009,$0009,$000a,$000a,$000b,$000b
	dc.w	$000c,$000c,$000d,$000d,$000e,$000e,$000f,$000f
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000f,$000f
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000f,$000f
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000f,$000f
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000f,$000f
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000f,$000f
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000f,$000f
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000f,$000f
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000f,$000f
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000f,$000f
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000f,$000f
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000f,$000f
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000f,$000f
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000f,$000f
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000f,$000f
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000f,$000f
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000e,$000e
	dc.w	$000d,$000d,$000c,$000c,$000b,$000b,$000a,$000a
	dc.w	$0009,$0009,$0008,$0008,$0007,$0007,$0006,$0006
	dc.w	$0005,$0005,$0004,$0004,$0003,$0003,$0002,$0002
	dc.w	$0001,$0001,$0000,$0000

*----------------------------------------------------------------------------
* Two screens of 20 lines with 3 planes, each with an empty line in front.
*----------------------------------------------------------------------------
NameEmpty:
	ds.w	66
NameScreenA:
	ds.w	1320
NameEmptyA:
	ds.w	66
NameScreenB:
	ds.w	1320
NameEmptyB:
	ds.w	66

*----------------------------------------------------------------------------
* The disc with a title and a name.  Two playfields: the names (planes 1,3,5) in front of
* the disc (planes 2,4); at the top, the title is in front.
*----------------------------------------------------------------------------
CL_Credits:
	dc.w	DIWSTRT,$2871
	dc.w	DIWSTOP,$34d1
	dc.w	DDFSTRT,$0050
	dc.w	DDFSTOP,$00b8
	dc.w	BPL1MOD,$0038
	dc.w	BPL2MOD,$0038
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
	dc.w	COLOR00,$0000
	dc.w	COLOR03,$0324
	dc.w	COLOR09,$0fff
	dc.w	COLOR10,$0000
	dc.w	COLOR11,$0324
	dc.w	BPL1PTH,DiscGfx>>16,BPL1PTL,DiscGfx&$ffff
	dc.w	BPL2PTH,(DiscGfx+28)>>16,BPL2PTL,(DiscGfx+28)&$ffff
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0324
	dc.w	COLOR01,$0fff
	dc.w	COLOR02,$0888
	dc.w	COLOR04,$0000
	dc.w	COLOR04,$0888
	dc.w	COLOR05,$0666
	dc.w	COLOR06,$0444
	dc.w	COLOR07,$0222
CL_DiscLines1:
line	set	$28
	rept	31
	dc.w	line<<8|$5d,$fffe,COLOR00,$000	; black behind the disc
	dc.w	line<<8|$bf,$fffe,COLOR00,$324
line	set	line+1
	endr
CL_Title:
	dc.w	$475f,$fffe			; wait line 71
	dc.w	COLOR00,$0000
	dc.w	$47bf,$fffe			; wait line 71
	dc.w	COLOR00,$0324
	dc.w	COLOR01,$0eee
	dc.w	COLOR02,$0ccc
	dc.w	COLOR03,$0aaa
	dc.w	BPL1PTH
CL_TitlePlanes:
	dc.w	$0004
	dc.w	BPL1PTL,$fb40
	dc.w	BPL3PTH,(TitleScreenA+82)>>16,BPL3PTL,(TitleScreenA+82)&$ffff
	dc.w	BPL5PTH,(TitleScreenA+146)>>16,BPL5PTL,(TitleScreenA+146)&$ffff
	dc.w	BPL2PTH,(DiscGfx+2688)>>16,BPL2PTL,(DiscGfx+2688)&$ffff
	dc.w	BPL4PTH,(DiscGfx+2716)>>16,BPL4PTL,(DiscGfx+2716)&$ffff
	dc.w	BPLCON0,$5600			; 5 bitplanes, dual playfield
	dc.w	BPLCON2,$0040
CL_TitleOn:
	dc.w	BPL1MOD,$00a4
CL_DiscLines3:
line	set	$48
	rept	48
	dc.w	line<<8|$5d,$fffe,COLOR00,$000	; black behind the disc
	dc.w	line<<8|$bf,$fffe,COLOR00,$324
line	set	line+1
	endr
CL_TitleOff:
	dc.w	COLOR01,$0fff
	dc.w	COLOR02,$0888
	dc.w	COLOR03,$0324
	dc.w	BPL1PTH,(DiscGfx+6720)>>16,BPL1PTL,(DiscGfx+6720)&$ffff
	dc.w	BPL2PTH,(DiscGfx+6748)>>16,BPL2PTL,(DiscGfx+6748)&$ffff
	dc.w	BPLCON0,$2200			; 2 bitplanes
	dc.w	BPLCON2,$0000
	dc.w	BPL1MOD,$0038
CL_DiscLines4:
line	set	$78
	rept	10
	dc.w	line<<8|$5f,$fffe,COLOR00,$000	; black behind the disc
	dc.w	line<<8|$bf,$fffe,COLOR00,$324
line	set	line+1
	endr
CL_Name:
	dc.w	BPL2PTH,DiscFloor>>16,BPL2PTL,DiscFloor&$ffff
	dc.w	BPL4PTH,(DiscFloor+44)>>16,BPL4PTL,(DiscFloor+44)&$ffff
	dc.w	BPL1PTH,NameEmpty>>16,BPL1PTL,NameEmpty&$ffff
	dc.w	BPL3PTH,NameEmpty>>16,BPL3PTL,NameEmpty&$ffff
	dc.w	BPL5PTH,NameEmpty>>16,BPL5PTL,NameEmpty&$ffff
	dc.w	$8201,$fffe			; wait line 130
	dc.w	BPLCON0,$5600			; 5 bitplanes, dual playfield
	dc.w	DDFSTRT,$0030
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$ffd4
	dc.w	$830f,$fffe			; wait line 131
	dc.w	COLOR01
CL_NameColours:
	dc.w	$0000
	dc.w	COLOR02,$0000
	dc.w	COLOR03,$0000
	dc.w	COLOR04,$0000
	dc.w	COLOR05,$0000
	dc.w	COLOR06,$0000
	dc.w	COLOR07,$0000
	dc.w	COP2LCH
CL_NameHi:
	dc.w	$0003
	dc.w	COP2LCL
CL_NameLo:
	dc.w	$f318
	dc.w	COPJMP2,$0000
	dc.w	$1fe,$0000
CL_CreditsEnd:
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list
	dc.w	BLTDDAT,$0000

*----------------------------------------------------------------------------
* The two lists for the names: 21 WAITs, each with the addresses of one line.
*----------------------------------------------------------------------------
CL_NameRows1:
line	set	0
	rept	21
	dc.w	($96+line)<<8|$0f,$fffe	; changed: a line of the name
	dc.w	BPL1PTH,(NameScreenA+line*132)>>16,BPL1PTL,(NameScreenA+line*132)&$ffff
	dc.w	BPL3PTH,(NameScreenA+line*132+44)>>16,BPL3PTL,(NameScreenA+line*132+44)&$ffff
	dc.w	BPL5PTH,(NameScreenA+line*132+88)>>16,BPL5PTL,(NameScreenA+line*132+88)&$ffff
	dc.w	$1fe,$0000		; or the WAIT for line 255
line	set	line+1
	endr
	dc.w	$ffdf,$fffe
	dc.w	COP2LC,CL_CreditsEnd>>16,COP2LC+2,CL_CreditsEnd&$ffff
	dc.w	COPJMP2,$0000
	dc.l	0
CL_NameRows2:
line	set	0
	rept	21
	dc.w	($96+line)<<8|$0f,$fffe	; changed: a line of the name
	dc.w	BPL1PTH,(NameScreenB+line*132)>>16,BPL1PTL,(NameScreenB+line*132)&$ffff
	dc.w	BPL3PTH,(NameScreenB+line*132+44)>>16,BPL3PTL,(NameScreenB+line*132+44)&$ffff
	dc.w	BPL5PTH,(NameScreenB+line*132+88)>>16,BPL5PTL,(NameScreenB+line*132+88)&$ffff
	dc.w	$1fe,$0000		; or the WAIT for line 255
line	set	line+1
	endr
	dc.w	$ffdf,$fffe
	dc.w	COP2LC,CL_CreditsEnd>>16,COP2LC+2,CL_CreditsEnd&$ffff
	dc.w	COPJMP2,$0000

*----------------------------------------------------------------------------
* Three animations with lines, 256 frames each, from the disk.
*----------------------------------------------------------------------------
ShowAnimations:
	bsr.w	WaitVBL
	move.l	#CL_Anim,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	lea	AnimFade1,a0
	move.l	#ANIMATION1,d0			; first one
	add.l	ExtMem,d0
	move.l	d0,AnimPtr
	move.l	d0,AnimStart
	bsr.w	FadeAnim32			; fade in
	move.w	#249,d7				; 250 frames
.first
	bsr.w	WaitVBL
	bsr.w	DrawFrame
	dbf	d7,.first
	bsr.w	FadeAnim16			; white flash
	move.l	#ANIMATION2,d0			; second one
	add.l	ExtMem,d0
	move.l	d0,AnimStart
	move.l	d0,AnimPtr
	bsr.w	FadeAnim16			; and to the next colour
	move.w	#249,d7
.second
	bsr.w	WaitVBL
	bsr.w	DrawFrame
	dbf	d7,.second
	bsr.w	FadeAnim16			; white flash
	move.l	#ANIMATION3,d0			; third one
	add.l	ExtMem,d0
	move.l	d0,AnimStart
	move.l	d0,AnimPtr
	bsr.w	FadeAnim16
	move.w	#249,d7
.third
	bsr.w	WaitVBL
	bsr.w	DrawFrame
	dbf	d7,.third
	bsr.w	FadeAnim32			; everything black
	rts

*----------------------------------------------------------------------------
* Fade to the next palette while the animation goes on, 32 steps.  a0 = palettes:
* background and four brightnesses.
*----------------------------------------------------------------------------
FadeAnim32:
	moveq	#31,d7
.step
	bsr.w	WaitVBL
	movem.w	(a0)+,d0-d4
	move.w	d0,BLTADAT(a6)			; blitter constant = background: into
	move.w	#$12,BLTDMOD(a6)
	move.l	#$1f00000,BLTCON0(a6)		; COLOR00 of all the 224 lines,
	move.l	#CL_AnimBack,BLTDPT(a6)
	move.w	#$3801,BLTSIZE(a6)		; 20 bytes apart in the copper list
	lea	CL_AnimColours(pc),a1
	move.w	d4,(a1)				; 15 colours for 4 planes: only the
	move.w	d4,4(a1)			; number of bits is important
	move.w	d3,8(a1)
	move.w	d4,$c(a1)
	move.w	d3,$10(a1)
	move.w	d3,$14(a1)
	move.w	d2,$18(a1)
	move.w	d4,$1c(a1)
	move.w	d3,$20(a1)
	move.w	d3,$24(a1)
	move.w	d2,$28(a1)
	move.w	d3,$2c(a1)
	move.w	d2,$30(a1)
	move.w	d2,$34(a1)
	move.w	d1,$38(a1)
	bsr.s	DrawFrame
	dbf	d7,.step
	rts

*----------------------------------------------------------------------------
* The same with 16 steps.
*----------------------------------------------------------------------------
FadeAnim16:
	moveq	#15,d7
.step
	bsr.w	WaitVBL
	movem.w	(a0)+,d0-d4
	move.w	d0,BLTADAT(a6)			; background
	move.w	#$12,BLTDMOD(a6)
	move.l	#$1f00000,BLTCON0(a6)		; channels D, D=A
	move.l	#CL_AnimBack,BLTDPT(a6)
	move.w	#$3801,BLTSIZE(a6)		; 224 lines x 1 words
	lea	CL_AnimColours(pc),a1
	move.w	d4,(a1)				; colours
	move.w	d4,4(a1)
	move.w	d3,8(a1)
	move.w	d4,$c(a1)
	move.w	d3,$10(a1)
	move.w	d3,$14(a1)
	move.w	d2,$18(a1)
	move.w	d4,$1c(a1)
	move.w	d3,$20(a1)
	move.w	d3,$24(a1)
	move.w	d2,$28(a1)
	move.w	d3,$2c(a1)
	move.w	d2,$30(a1)
	move.w	d2,$34(a1)
	move.w	d1,$38(a1)
	bsr.s	DrawFrame
	dbf	d7,.step
	rts

*----------------------------------------------------------------------------
* One frame of the animation, a list of lines: x1,y1,x2,y2 as bytes.
*
* HOW: the lines look so smooth because the picture is shown FOUR times: planes 1 and 2
* show it as it is, planes 3 and 4 one line below, and the scroll register moves
* planes 1 and 3 one pixel to the right.  So the colour of a pixel is the number of bits
* that are set in a square of 2*2: anti-aliasing for free!
*----------------------------------------------------------------------------
DrawFrame:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	AnimScreen2(pc),d0
	move.l	AnimScreen1(pc),AnimScreen2	; swap screens
	move.l	d0,AnimScreen1
	move.l	d0,d1
	addi.l	#28,d1				; one line further down
	move.w	d0,CL_Anim1Lo
	move.w	d0,CL_Anim2Lo
	move.w	d1,CL_Anim3Lo
	move.w	d1,CL_Anim4Lo
	swap	d0
	swap	d1
	move.w	d0,CL_Anim1Hi
	move.w	d0,CL_Anim2Hi
	move.w	d1,CL_Anim3Hi
	move.w	d1,CL_Anim4Hi
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	#0,BLTDMOD(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.l	AnimScreen2(pc),BLTDPT(a6)	; clear: 224 lines * 14 words
	move.w	#$380e,BLTSIZE(a6)		; 224 lines x 14 words
.wait2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait2
	move.l	AnimScreen2(pc),a0
	move.l	AnimPtr(pc),a1			; where we are in the animation
	move.w	#0,BLTCON1(a6)
	move.w	#$1c,BLTCMOD(a6)
	move.w	#$1c,BLTDMOD(a6)
	move.l	#$ffff8000,BLTBDAT(a6)
	move.l	#$ffffffff,BLTAFWM(a6)		; solid lines
.line
	cmpi.b	#$fe,(a1)
	beq.s	.restart			; end of the animation?
	cmpi.b	#$ff,(a1)
	beq.s	.endframe			; end of the frame?
	moveq	#0,d0
	moveq	#0,d1
	moveq	#0,d2
	moveq	#0,d3
	move.b	(a1)+,d0			; x1
	move.b	(a1)+,d1			; y1
	move.b	(a1)+,d2			; x2
	move.b	(a1)+,d3			; y2
	bsr.s	AnimLine
	bra.s	.line
.restart
	move.l	AnimStart(pc),a1
	bra.s	.line
.endframe
	addq.l	#1,a1
	move.l	a1,AnimPtr
.wait3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait3
	movem.l	(sp)+,d0-d7/a0-a6
	rts
Unused:
	dc.w	0
AnimScreen1:
	dc.l	AnimScreenA
AnimScreen2:
	dc.l	AnimScreenB
AnimStart:
	dc.l	$00c58000
AnimPtr:
	dc.l	$00c58000

*----------------------------------------------------------------------------
* A normal line.   d0,d1 - d2,d3    a0 = screen, 28 bytes per line
*----------------------------------------------------------------------------
AnimLine:
	movem.l	d0-d7/a0-a6,-(sp)
	cmp.w	d1,d3
	bgt.s	.down				; always from top to bottom
	exg	d0,d2
	exg	d1,d3
.down
	cmp.w	d0,d2
	bne.s	.notpoint
	cmp.w	d1,d3
	beq.w	.done
.notpoint
	move.w	d1,d4
	muls.w	#28,d4				; address = y*28 + x/8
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
	add.l	a0,d4
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	d2,BLTAPTL(a6)			; Bresham: start value,
	sub.w	d3,d2
	addq.w	#1,d3				; length,
	lsl.w	#6,d3
	ori.b	#2,d3
	movem.w	d1-d2,BLTBMOD(a6)		; steps,
	move.b	#0,BLTCON1(a6)
	move.b	AnimOctants(pc,d5.w),BLTCON1+1(a6)	; octant
	move.w	AnimShifts(pc,d0.w),BLTCON0(a6)
	move.l	d4,BLTCPT(a6)			; address
	move.l	d4,BLTDPT(a6)
	move.w	d3,BLTSIZE(a6)			; go
.done
	movem.l	(sp)+,d0-d7/a0-a6
	rts
AnimOctants:					; BLTCON1: octant + LINE
	dc.b	$01,$41,$11,$51,$09,$49,$15,$55
AnimShifts:					; BLTCON0: x & 15, A+C+D, or
	dc.w	$0aea,$1aea,$2aea,$3aea,$4aea,$5aea,$6aea,$7aea
	dc.w	$8aea,$9aea,$aaea,$baea,$caea,$daea,$eaea,$faea

*----------------------------------------------------------------------------
* The window for the animations.  Its left and bottom edge are two sprites; the other
* two sides are made by COLOR00.
*----------------------------------------------------------------------------
CL_Anim:
	dc.w	DIWSTRT,$3771
	dc.w	DIWSTOP,$19d1
	dc.w	DDFSTRT,$0050
	dc.w	DDFSTOP,$00b8
	dc.w	BPL1MOD,$0000
	dc.w	BPL2MOD,$0000
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	BPLCON1,$0001
	dc.w	BPLCON2,$0024
	dc.w	COLOR00,$0000
	dc.w	SPR0PTH,WindowLeft>>16,SPR0PTL,WindowLeft&$ffff
	dc.w	SPR1PTH,WindowBottom>>16,SPR1PTL,WindowBottom&$ffff
	dc.w	SPR2PTH,NoSprite>>16,SPR2PTL,NoSprite&$ffff
	dc.w	SPR3PTH,NoSprite>>16,SPR3PTL,NoSprite&$ffff
	dc.w	SPR4PTH,NoSprite>>16,SPR4PTL,NoSprite&$ffff
	dc.w	SPR5PTH,NoSprite>>16,SPR5PTL,NoSprite&$ffff
	dc.w	SPR6PTH,NoSprite>>16,SPR6PTL,NoSprite&$ffff
	dc.w	SPR7PTH,NoSprite>>16,SPR7PTL,NoSprite&$ffff
	dc.w	$1b0f,$fffe			; wait line 27
	dc.w	COLOR01
CL_AnimColours:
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
	dc.w	COLOR17,$0ff0
	dc.w	COLOR18,$0513
	dc.w	COLOR19,$0fff
	dc.w	BPL1PTH
CL_Anim1Hi:
	dc.w	$0005
	dc.w	BPL1PTL
CL_Anim1Lo:
	dc.w	$513c
	dc.w	BPL2PTH
CL_Anim2Hi:
	dc.w	$0005
	dc.w	BPL2PTL
CL_Anim2Lo:
	dc.w	$513c
	dc.w	BPL3PTH
CL_Anim3Hi:
	dc.w	$0005
	dc.w	BPL3PTL
CL_Anim3Lo:
	dc.w	$513c
	dc.w	BPL4PTH
CL_Anim4Hi:
	dc.w	$0005
	dc.w	BPL4PTL
CL_Anim4Lo:
	dc.w	$513c
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0513
	dc.w	$370f,$fffe			; wait line 55
	dc.w	BPL1DAT,$0000
	dc.w	$3757,$fffe			; wait line 55
	dc.w	COLOR00,$0fff
	dc.w	$37b1,$fffe			; wait line 55
	dc.w	BPL1DAT,$0000
	dc.w	$37c9,$fffe			; wait line 55
	dc.w	COLOR00,$0513
	dc.w	$380f,$fffe			; wait line 56
	dc.w	BPLCON0,$4200			; 4 bitplanes
CL_AnimLines:
	dc.w	$3857,$fffe,COLOR00

*----------------------------------------------------------------------------
* FadeAnim32 and FadeAnim16 write the background into this word and every 20 bytes.
*----------------------------------------------------------------------------
CL_AnimBack:
	dc.w	$000,$38c9,$fffe,COLOR00,$513,$38e1,$fffe
line	set	$39
	rept	223
	dc.w	(line&$ff)<<8|$57,$fffe,COLOR00,$000	; left edge
	dc.w	(line&$ff)<<8|$c9,$fffe,COLOR00,$513	; right edge
	dc.w	(line&$ff)<<8|$e1,$fffe	; (this one also crosses line 255)
line	set	line+1
	endr
CL_AnimEnd:
	dc.w	$180f,$fffe			; wait line 24
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	$1857,$fffe			; wait line 24
	dc.w	COLOR00,$0fff
	dc.w	$18b1,$fffe			; wait line 24
	dc.w	BPL1DAT,$0000
	dc.w	$18c9,$fffe			; wait line 24
	dc.w	COLOR00,$0513
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list

*----------------------------------------------------------------------------
* A square: it comes from an outline, tumbles, and becomes the window of the animations.
*----------------------------------------------------------------------------
SquareToWindow:
	moveq	#1,d7				; fill both of the screens
.first
	bsr.w	WaitVBL
	bsr.w	DrawSquare
	dbf	d7,.first
	bsr.w	WaitVBL
	move.l	#CL_Square,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	bsr.w	DrawSquare
	lea	SquareWave1(pc),a4		; two waves for the distance
	lea	SquareWave2(pc),a5
.frame
	bsr.w	WaitVBL
	bsr.w	DrawSquare
	tst.w	AngleSteps1+4
	beq.s	.shaped				; does it turn already?
	lea	Points1+2(pc),a0		; its shape: from a rectangle that
	cmpi.w	#-113,(a0)			; is as high as the screen
	beq.s	.shaped
	addq.w	#2,(a0)				; to a square
	addq.w	#2,6(a0)
	subq.w	#2,$c(a0)
	subq.w	#2,$12(a0)
.shaped
	move.w	(a4)+,d0
	add.w	(a5)+,d0
	addi.w	#$200,d0
	move.w	d0,Distance1			; + 512
	cmpi.w	#92,(a4)
	bne.s	.noturn				; here it starts to turn backwards
	move.w	#-6,AngleSteps1+4
.noturn
	tst.w	(a4)
	bpl.s	.frame				; end of the table?
	clr.w	AngleSteps1+4			; stand still
	lea	SquareColours(pc),a0		; background: like the next effect
.colour
	bsr.w	WaitVBL
	move.w	(a0)+,CL_SquareBack
	bsr.w	DrawSquare
	tst.w	(a0)
	bpl.s	.colour
	rts
SquareColours:
	dc.w	$0778,$0ccc,$0fff,$0ede,$0dcd,$0cbc,$0bab,$0b9a
	dc.w	$0a89,$0978,$0867,$0856,$0755,$0634,$0523,$0513
	dc.w	$0513,$0513,$0513,$0513,$0513,$0513,$0513,$0513
	dc.w	$0513,$0513,$0513,$0513,$0513,$0513,$0513,$ffff
SquareWave1:					; distance: -1 = end
	dc.w	$0050,$0052,$0054,$0055,$0057,$0059,$005a,$005c
	dc.w	$005e,$005f,$0061,$0062,$0064,$0065,$0067,$0068
	dc.w	$0069,$006b,$006c,$006d,$006e,$0070,$0071,$0072
	dc.w	$0073,$0074,$0075,$0076,$0077,$0077,$0078,$0079
	dc.w	$007a,$007a,$007b,$007c,$007c,$007d,$007d,$007e
	dc.w	$007e,$007e,$007f,$007f,$007f,$007f,$007f,$007f
	dc.w	$007f,$007f,$007f,$007f,$007f,$007f,$007f,$007f
	dc.w	$007e,$007e,$007e,$007d,$007d,$007c,$007c,$007b
	dc.w	$007a,$007a,$0079,$0078,$0077,$0077,$0076,$0075
	dc.w	$0074,$0073,$0072,$0071,$0070,$006e,$006d,$006c
	dc.w	$006b,$0069,$0068,$0067,$0065,$0064,$0062,$0061
	dc.w	$005f,$005e,$005c,$005a,$0059,$0057,$0055,$0054
	dc.w	$0052,$0050,$004e,$004c,$004a,$0048,$0046,$0045
	dc.w	$0043,$0041,$003e,$003c,$003a,$0038,$0036,$0034
	dc.w	$0032,$0030,$002d,$002b,$0029,$0027,$0025,$0022
	dc.w	$0020,$001e,$001b,$0019,$0017,$0015,$0012,$0010
	dc.w	$000e,$000b,$0009,$0007,$0004,$0002,$0000,$ffff
SquareWave2:
	dc.w	$0000,$0006,$000b,$0011,$0017,$001d,$0023,$0029
	dc.w	$002f,$0035,$003b,$0041,$0047,$004c,$0052,$0058
	dc.w	$005d,$0063,$0068,$006e,$0073,$0079,$007e,$0083
	dc.w	$0088,$008d,$0092,$0097,$009c,$00a0,$00a5,$00aa
	dc.w	$00ae,$00b2,$00b7,$00bb,$00bf,$00c3,$00c7,$00ca
	dc.w	$00ce,$00d1,$00d5,$00d8,$00db,$00de,$00e1,$00e4
	dc.w	$00e7,$00e9,$00eb,$00ee,$00f0,$00f2,$00f4,$00f5
	dc.w	$00f7,$00f8,$00fa,$00fb,$00fc,$00fd,$00fe,$00fe
	dc.w	$00ff,$00ff,$00ff,$0100,$00ff,$00ff,$00ff,$00fe
	dc.w	$00fe,$00fd,$00fc,$00fb,$00fa,$00f8,$00f7,$00f5
	dc.w	$00f4,$00f2,$00f0,$00ee,$00eb,$00e9,$00e7,$00e4
	dc.w	$00e1,$00de,$00db,$00d8,$00d5,$00d1,$00ce,$00ca
	dc.w	$00c7,$00c3,$00bf,$00bb,$00b7,$00b2,$00ae,$00aa
	dc.w	$00a5,$00a0,$009c,$0097,$0092,$008d,$0088,$0083
	dc.w	$007e,$0079,$0073,$006e,$0068,$0063,$005d,$0058
	dc.w	$0052,$004c,$0047,$0041,$003b,$0035,$002f,$0029
	dc.w	$0023,$001d,$0017,$0011,$000b,$0006,$0000,$ffff

*----------------------------------------------------------------------------
* One frame of the square.
*----------------------------------------------------------------------------
DrawSquare:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	Screen21(pc),d0			; swap the two screens
	move.l	Screen11(pc),Screen21
	move.l	d0,Screen11
	move.l	d0,d1
	move.w	d0,CL_SquareLo1
	swap	d0
	move.w	d0,CL_SquareHi1
	swap	d0
	addi.l	#$3020,d0			; second plane
	addi.l	#$3020,d1
	move.w	d0,CL_SquareLo2
	swap	d0
	move.w	d0,CL_SquareHi2
	swap	d0
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	#0,BLTDMOD(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.l	Screen21,BLTDPT(a6)		; clear: 560 lines * 44 bytes
	move.w	#$8c16,BLTSIZE(a6)		; 560 lines x 22 words
	bsr.w	RotatePoints1			; rotate the 4 points
	bsr.w	DrawPolygon1			; outlines
	bsr.w	FillScreen1			; fill
	movem.l	(sp)+,d0-d7/a0-a6
	rts

*----------------------------------------------------------------------------
* Rotate the points around the Z axis and project them.  In the original version
* all three angles were wanted: they are still counted and looked up, but only the
* third one is used.
*   Points: x,y,z    NumPoints    result: x,y in Points2D
*----------------------------------------------------------------------------
RotatePoints1:
	lea	Cosine1(pc),a0			; cosine = sine + 90 degrees
	lea	Sine1(pc),a1
	lea	Points1(pc),a2
	lea	Points2D1(pc),a3
	move.w	NumPoints1(pc),d7
	subq.w	#1,d7
	movem.w	AngleSteps1(pc),d1-d3		; angles = angles + steps
	add.w	d1,AngleX1
	add.w	d2,AngleY1
	add.w	d3,AngleZ1
	andi.b	#3,AngleX1			; modulo 512 steps
	andi.b	#3,AngleY1
	andi.b	#3,AngleZ1
	movem.w	AngleX1(pc),d0-d2		; look all of them up
	move.w	0(a0,d0.w),CosX1
	move.w	0(a1,d0.w),SinX1
	move.w	0(a0,d1.w),CosY1
	move.w	0(a1,d1.w),SinY1
	move.w	0(a0,d2.w),CosZ1
	move.w	0(a1,d2.w),SinZ1
.point
	movem.w	(a2)+,d0-d2
	move.w	d0,d3
	move.w	d1,d4
	movem.w	CosZ1(pc),d5-d6			; the only angle that matters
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
	add.w	Distance1(pc),d2		; / (z + distance)
	beq.s	.behind
	divs.w	d2,d0				; (never divide by zero)
	divs.w	d2,d1
.behind
	add.w	CentreX1(pc),d0			; centre
	add.w	CentreY1(pc),d1
	move.w	d0,(a3)+
	move.w	d1,(a3)+
	dbf	d7,.point
	rts

*----------------------------------------------------------------------------
* Lookup results of the three angles: cosine and sine.
*----------------------------------------------------------------------------
CosX1:
	dc.w	0
SinX1:
	dc.w	0
CosY1:
	dc.w	0
SinY1:
	dc.w	0
CosZ1:
	dc.w	0
SinZ1:
	dc.w	0

*----------------------------------------------------------------------------
* A quarter of sine, and then 512 steps of cosine: with the overlap one table does
* both.  1.15 format.
*----------------------------------------------------------------------------
Sine1:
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
Cosine1:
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
DrawPolygon1:
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	DrawPolygon1
	move.w	#0,BLTCON1(a6)			; no fill mode
	move.w	#$2c,BLTCMOD(a6)		; 44 bytes per line
	move.w	#$2c,BLTDMOD(a6)
	move.l	#$ffff8000,BLTBDAT(a6)		; textured lines: solid
	move.l	#$ffffffff,BLTAFWM(a6)
	lea	Points2D1(pc),a0
	lea	PointPairs1(pc),a1		; (left over: not used)
	lea	Polygon1(pc),a2
	lea	LineTable1(pc),a5
	move.l	(a0)+,d0			; first point = last point: close it
	move.l	d0,(a2)+
	move.l	(a0)+,(a2)+
	move.l	(a0)+,(a2)+
	move.l	(a0)+,(a2)+
	move.l	d0,(a2)+			; the first point again
	moveq	#3,d7
	lea	Polygon1(pc),a0
	bsr.w	ClipPolygon1
	rts

*----------------------------------------------------------------------------
* Clip the lines of the polygon (a0 = points, d7 = lines - 1) one after the other
* and draw them.  Where a line leaves the screen on the right the fill would
* not stop: such crossings are put onto the stack, and always two of them are
* joined with a vertical line along the edge.
*----------------------------------------------------------------------------
ClipPolygon1:
	movem.l	d0-d3/d5-d7/a0-a1,-(sp)
	lea	ClipFlags1(pc),a1		; outcodes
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
	bsr.w	DrawLine1			; for the filled plane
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
	bsr.w	DrawBorder1
	dbf	d7,.border
.noborder
	movem.l	(sp)+,d0-d3/d5-d7/a0-a1
	rts
ClipFlags1:					; crossings.w, first point.4b, second point.4b
	ds.w	5

*----------------------------------------------------------------------------
* A line for the blitter fill: one dot per scanline only (SING), exclusive or.
*   d0,d1 - d2,d3    a5 = table of the line addresses
*----------------------------------------------------------------------------
DrawLine1:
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
	add.l	Screen21(pc),d4			; + screen
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	d2,BLTAPTL(a6)			; Bresham: start value,
	sub.w	d3,d2
	lsl.w	#6,d3				; length,
	ori.b	#2,d3
	move.w	LineShifts1(pc,d0.w),BLTCON0(a6)
	move.b	LineOctants1(pc,d5.w),BLTCON1+1(a6)	; octant, address,
	move.l	d4,BLTCPT(a6)
	move.l	d4,BLTDPT(a6)
	movem.w	d1-d2,BLTBMOD(a6)		; and the two steps
	move.w	d3,BLTSIZE(a6)			; go
.none
	movem.l	(sp)+,d0-d7/a0-a6
	rts
LineOctants1:					; BLTCON1: octant + SING + LINE
	dc.b	$03,$43,$13,$53,$0b,$4b,$17,$57
LineShifts1:					; BLTCON0: x & 15, A+C+D, exclusive or
	dc.w	$0a4a,$1a4a,$2a4a,$3a4a,$4a4a,$5a4a,$6a4a,$7a4a
	dc.w	$8a4a,$9a4a,$aa4a,$ba4a,$ca4a,$da4a,$ea4a,$fa4a

*----------------------------------------------------------------------------
* A vertical line in the very last column, from d1 to d3.
*----------------------------------------------------------------------------
DrawBorder1:
	cmp.w	d1,d3
	bgt.s	.down
	exg	d1,d3
	beq.s	.none
.down
	sub.w	d1,d3
	add.w	d1,d1
	move.w	0(a5,d1.w),d1
	ext.l	d1
	add.l	Screen21(pc),d1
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
	add.l	Screen21(pc),d4			; + screen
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
FillScreen1:
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	FillScreen1
	move.l	#$9f0001a,BLTCON0(a6)		; A -> D, exclusive fill, descending
	move.l	#0,BLTAMOD(a6)
	move.l	#$ffffffff,BLTAFWM(a6)
	move.l	Screen21(pc),d0
	addi.l	#$301e,d0			; last word of the screen
	move.l	d0,BLTDPT(a6)
	move.l	d0,BLTAPT(a6)
	move.w	#$4616,BLTSIZE(a6)		; 280 lines x 22 words
	rts
NumPoints1:
	dc.w	$0004
AngleSteps1:					; per frame
	dc.w	$0000,$0000,$0000
Distance1:
	dc.w	$0250
CentreX1:
	dc.w	$00b0
CentreY1:
	dc.w	$008c
Screen11:
	dc.l	SCREENB
Screen21:
	dc.l	ScreenA
AngleX1:
	dc.w	0
AngleY1:
	dc.w	0
AngleZ1:
	dc.w	$0000
Points2D1:					; x,y of 100 points
	ds.w	200
Polygon1:					; the same, closed
	ds.w	200
Points1:					; x,y,z: 4 points
	dc.w	$ff8f,$ff0f,$0000
	dc.w	$0071,$ff0f,$0000
	dc.w	$0071,$00f1,$0000
	dc.w	$ff8f,$00f1,$0000
PointPairs1:					; lines as pairs of points: not used
	dc.w	$0000,$0004
	dc.w	$0004,$0008
	dc.w	$0008,$000c
	dc.w	$000c,$0000
	dc.w	$0000,$0004
LineTable1:					; offsets of the lines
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
CL_SquareBack:
	dc.w	$0324
	dc.w	BPL1PTH
CL_SquareHi1:
	dc.w	$0005
	dc.w	BPL1PTL
CL_SquareLo1:
	dc.w	$8274
	dc.w	BPL2PTH
CL_SquareHi2:
	dc.w	$0005
	dc.w	BPL2PTL
CL_SquareLo2:
	dc.w	$8274
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list

*----------------------------------------------------------------------------
* The way out: a star with 12 points falls towards us, until it covers the screen.
*----------------------------------------------------------------------------
FallingStar:
	bsr.w	WaitVBL
	bsr.w	DrawStar
	move.w	#9,d7
.wait
	bsr.w	WaitVBL				; ten frames of nothing
	dbf	d7,.wait
	bsr.w	WaitVBL
	move.l	#CL_Star,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	bsr.w	DrawStar
	lea	StarFade,a0			; green background
	moveq	#31,d7
.colour
	bsr.w	WaitVBL
	move.l	#CL_Star,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.w	(a0)+,CL_StarBack
	bsr.w	DrawStar
	subi.w	#16,Distance2			; nearer
	dbf	d7,.colour
.nearer
	bsr.w	WaitVBL
	bsr.w	DrawStar
	cmpi.w	#240,Distance2
	beq.s	.done				; near enough
	subi.w	#16,Distance2
	bra.s	.nearer
.done
	rts

*----------------------------------------------------------------------------
* One frame of the star.
*----------------------------------------------------------------------------
DrawStar:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	Screen22(pc),d0			; swap the two screens
	move.l	Screen12(pc),Screen22
	move.l	d0,Screen12
	move.w	d0,CL_StarLo
	swap	d0
	move.w	d0,CL_StarHi
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	#0,BLTDMOD(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.l	Screen22(pc),BLTDPT(a6)		; clear: 280 lines * 44 bytes
	move.w	#$4616,BLTSIZE(a6)		; 280 lines x 22 words
	bsr.w	RotatePoints2			; rotate the 12 points
	bsr.w	DrawPolygon2			; outline
	bsr.w	FillScreen2			; fill
	movem.l	(sp)+,d0-d7/a0-a6
	rts

*----------------------------------------------------------------------------
* Rotate the points around the Z axis and project them.  In the original version
* all three angles were wanted: they are still counted and looked up, but only the
* third one is used.
*   Points: x,y,z    NumPoints    result: x,y in Points2D
*----------------------------------------------------------------------------
RotatePoints2:
	lea	Cosine2(pc),a0			; cosine = sine + 90 degrees
	lea	Sine2(pc),a1
	lea	Points2(pc),a2
	lea	Points2D2(pc),a3
	move.w	NumPoints2(pc),d7
	subq.w	#1,d7
	movem.w	AngleSteps2(pc),d1-d3		; angles = angles + steps
	add.w	d1,AngleX2
	add.w	d2,AngleY2
	add.w	d3,AngleZ2
	andi.b	#3,AngleX2			; modulo 512 steps
	andi.b	#3,AngleY2
	andi.b	#3,AngleZ2
	movem.w	AngleX2(pc),d0-d2		; look all of them up
	move.w	0(a0,d0.w),CosX2
	move.w	0(a1,d0.w),SinX2
	move.w	0(a0,d1.w),CosY2
	move.w	0(a1,d1.w),SinY2
	move.w	0(a0,d2.w),CosZ2
	move.w	0(a1,d2.w),SinZ2
.point
	movem.w	(a2)+,d0-d2
	move.w	d0,d3
	move.w	d1,d4
	movem.w	CosZ2(pc),d5-d6			; the only angle that matters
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
	add.w	Distance2(pc),d2		; / (z + distance)
	beq.s	.behind
	divs.w	d2,d0				; (never divide by zero)
	divs.w	d2,d1
.behind
	add.w	CentreX2(pc),d0			; centre
	add.w	CentreY2(pc),d1
	move.w	d0,(a3)+
	move.w	d1,(a3)+
	dbf	d7,.point
	rts

*----------------------------------------------------------------------------
* Lookup results of the three angles: cosine and sine.
*----------------------------------------------------------------------------
CosX2:
	dc.w	0
SinX2:
	dc.w	0
CosY2:
	dc.w	0
SinY2:
	dc.w	0
CosZ2:
	dc.w	0
SinZ2:
	dc.w	0

*----------------------------------------------------------------------------
* A quarter of sine, and then 512 steps of cosine: with the overlap one table does
* both.  1.15 format.
*----------------------------------------------------------------------------
Sine2:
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
Cosine2:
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
DrawPolygon2:
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	DrawPolygon2
	move.w	#0,BLTCON1(a6)			; no fill mode
	move.w	#$2c,BLTCMOD(a6)		; 44 bytes per line
	move.w	#$2c,BLTDMOD(a6)
	move.l	#$ffff8000,BLTBDAT(a6)		; textured lines: solid
	move.l	#$ffffffff,BLTAFWM(a6)
	lea	Points2D2(pc),a0
	lea	PointPairs2(pc),a1		; (left over: not used)
	lea	Polygon2(pc),a2
	lea	LineTable2(pc),a5
	move.l	(a0)+,d0			; first point = last point: close it
	move.l	d0,(a2)+
	rept	11
	move.l	(a0)+,(a2)+
	endr
	move.l	d0,(a2)+			; the first point again
	moveq	#11,d7
	lea	Polygon2(pc),a0
	bsr.w	ClipPolygon2
	rts

*----------------------------------------------------------------------------
* Clip the lines of the polygon (a0 = points, d7 = lines - 1) one after the other
* and draw them.  Where a line leaves the screen on the right the fill would
* not stop: such crossings are put onto the stack, and always two of them are
* joined with a vertical line along the edge.
*----------------------------------------------------------------------------
ClipPolygon2:
	movem.l	d0-d3/d5-d7/a0-a1,-(sp)
	lea	ClipFlags2(pc),a1		; outcodes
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
	bsr.w	DrawLine2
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
	bsr.w	DrawBorder2
	dbf	d7,.border
.noborder
	movem.l	(sp)+,d0-d3/d5-d7/a0-a1
	rts
ClipFlags2:					; crossings.w, first point.4b, second point.4b
	ds.w	5

*----------------------------------------------------------------------------
* A line for the blitter fill: one dot per scanline only (SING), exclusive or.
*   d0,d1 - d2,d3    a5 = table of the line addresses
*----------------------------------------------------------------------------
DrawLine2:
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
	add.l	Screen22(pc),d4			; + screen
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	d2,BLTAPTL(a6)			; Bresham: start value,
	sub.w	d3,d2
	lsl.w	#6,d3				; length,
	ori.b	#2,d3
	move.w	LineShifts2(pc,d0.w),BLTCON0(a6)
	move.b	LineOctants2(pc,d5.w),BLTCON1+1(a6)	; octant, address,
	move.l	d4,BLTCPT(a6)
	move.l	d4,BLTDPT(a6)
	movem.w	d1-d2,BLTBMOD(a6)		; and the two steps
	move.w	d3,BLTSIZE(a6)			; go
.none
	movem.l	(sp)+,d0-d7/a0-a6
	rts
LineOctants2:					; BLTCON1: octant + SING + LINE
	dc.b	$03,$43,$13,$53,$0b,$4b,$17,$57
LineShifts2:					; BLTCON0: x & 15, A+C+D, exclusive or
	dc.w	$0a4a,$1a4a,$2a4a,$3a4a,$4a4a,$5a4a,$6a4a,$7a4a
	dc.w	$8a4a,$9a4a,$aa4a,$ba4a,$ca4a,$da4a,$ea4a,$fa4a

*----------------------------------------------------------------------------
* A vertical line in the very last column, from d1 to d3.
*----------------------------------------------------------------------------
DrawBorder2:
	cmp.w	d1,d3
	bgt.s	.down
	exg	d1,d3
	beq.s	.none
.down
	sub.w	d1,d3
	add.w	d1,d1
	move.w	0(a5,d1.w),d1
	ext.l	d1
	add.l	Screen22(pc),d1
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
FillScreen2:
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	FillScreen2
	move.l	#$9f0001a,BLTCON0(a6)		; A -> D, exclusive fill, descending
	move.l	#0,BLTAMOD(a6)
	move.l	#$ffffffff,BLTAFWM(a6)
	move.l	Screen22(pc),d0
	addi.l	#$301e,d0			; last word of the screen
	move.l	d0,BLTDPT(a6)
	move.l	d0,BLTAPT(a6)
	move.w	#$4616,BLTSIZE(a6)		; 280 lines x 22 words
	rts
NumPoints2:
	dc.w	$000c
AngleSteps2:					; per frame
	dc.w	$0000,$0000,$0006
Distance2:
	dc.w	$0500
CentreX2:
	dc.w	$00b0
CentreY2:
	dc.w	$008c
Screen12:
	dc.l	ScreenA
Screen22:
	dc.l	SCREENB
AngleX2:
	dc.w	0
AngleY2:
	dc.w	0
AngleZ2:
	dc.w	$0060
Points2D2:					; x,y of 100 points
	ds.w	200
Polygon2:					; the same, closed
	ds.w	200
Points2:					; x,y,z: 12 points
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
PointPairs2:					; lines as pairs of points: not used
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
LineTable2:					; offsets of the lines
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
CL_Star:
	dc.w	DIWSTRT,$1c71
	dc.w	DIWSTOP,$34d1
	dc.w	DDFSTRT,$0030
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$ffd4
	dc.w	BPL2MOD,$0000
	dc.w	BPLCON0,$3600			; 3 bitplanes, dual playfield
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0040
	dc.w	SPR0PTH,NoSprite>>16,SPR0PTL,NoSprite&$ffff
	dc.w	SPR1PTH,NoSprite>>16,SPR1PTL,NoSprite&$ffff
	dc.w	SPR2PTH,NoSprite>>16,SPR2PTL,NoSprite&$ffff
	dc.w	SPR3PTH,NoSprite>>16,SPR3PTL,NoSprite&$ffff
	dc.w	SPR4PTH,NoSprite>>16,SPR4PTL,NoSprite&$ffff
	dc.w	SPR5PTH,NoSprite>>16,SPR5PTL,NoSprite&$ffff
	dc.w	SPR6PTH,NoSprite>>16,SPR6PTL,NoSprite&$ffff
	dc.w	SPR7PTH,NoSprite>>16,SPR7PTL,NoSprite&$ffff
	dc.w	COLOR01,$0fff
	dc.w	COLOR02,$0000
	dc.w	BPL1PTH,StarFrame>>16,BPL1PTL,StarFrame&$ffff
	dc.w	BPL3PTH,(StarFrame+44)>>16,BPL3PTL,(StarFrame+44)&$ffff
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0513
	dc.w	COLOR09
CL_StarBack:
	dc.w	$0000
	dc.w	BPL2PTH
CL_StarHi:
	dc.w	$0000
	dc.w	BPL2PTL
CL_StarLo:
	dc.w	$0000
	dc.w	$360f,$fffe			; wait line 54
	dc.w	BPL1MOD,$002c
	dc.w	$370f,$fffe			; wait line 55
	dc.w	BPL1MOD,$ffd4
	dc.w	COLOR02,$0fff
	dc.w	$380f,$fffe			; wait line 56
	dc.w	COLOR02,$0000
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$180f,$fffe			; wait line 24
	dc.w	BPL1MOD,$002c
	dc.w	COLOR02,$0fff
	dc.w	$190f,$fffe			; wait line 25
	dc.w	BPL1MOD,$ffd4
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list
NoSprite:
	dc.l	0
DiscSpace:					; 12 empty lines above the disc
	ds.w	504
DiscGfx:					; 90 lines, 3 planes * 28 bytes
	incbin	"data/vector_disc.bin"		; 7560 bytes
DiscLastLine:					; shown again and again
	dc.w	$ffff,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$ffff
	dc.w	$fffe,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$7fff
	dc.w	$0000,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$0000
DiscFloor:					; the same line, 44 bytes wide
	dc.w	$ffff,$ffff,$ffff,$ffff,$ffff,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$ffff,$ffff,$ffff,$ffff,$ffff
	dc.w	$ffff,$ffff,$ffff,$ffff,$fffe,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff
	dc.w	$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$7fff,$ffff,$ffff,$ffff,$ffff
StarFrame:					; lines for the frame of the star
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0001,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$8000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff
	dc.w	$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000

*----------------------------------------------------------------------------
* The three titles: 48 lines, 3 planes * 18 bytes.
*----------------------------------------------------------------------------
TitleCode:
	incbin	"data/vector_code.bin"		; 2592 bytes
TitleMusic:
	incbin	"data/vector_music.bin"		; 2592 bytes
TitleGfx:
	incbin	"data/vector_gfx.bin"		; 2592 bytes

*----------------------------------------------------------------------------
* And the names, as edges: only bit 15 of each word is used.  20 lines, 3 planes, 96 words.
*----------------------------------------------------------------------------
NameParadroid:
	incbin	"data/vector_paradroid.bin"	; 11520 bytes
NameNuke:
	incbin	"data/vector_nuke.bin"		; 11520 bytes
NameFacetDanny:
	incbin	"data/vector_facet.bin"		; 11520 bytes
TitleScreenA:					; 256 * 48 pixels, 3 planes
	ds.w	4704
TitleScreenB:
	ds.w	4704

*----------------------------------------------------------------------------
* Left and bottom edge of the animation window.
*----------------------------------------------------------------------------
WindowLeft:
	dc.w	$3857,$1803
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$8000,$8000
	dc.w	$0000,$0000
WindowBottom:
	dc.w	$37c8,$1902
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$8000,$ffff
	dc.w	$0000,$0000
AnimBlack:					; background and four brightnesses
	ds.w	5
AnimWhite:
	dc.w	$0fff,$0fff,$0fff,$0fff,$0fff
AnimGreen:
	dc.w	$0000,$04e8,$03b6,$0284,$0152
AnimBlue:
	dc.w	$0000,$059f,$047c,$0359,$0236
AnimYellow:
	dc.w	$0000,$0eb4,$0b83,$0862,$0541
AnimFade1:					; 32 steps
	ds.w	160
AnimFade2:					; 16 steps
	ds.w	80
AnimFade3:
	ds.w	80
AnimFade4:
	ds.w	80
AnimFade5:
	ds.w	80
AnimFade6:					; 32 steps
	ds.w	160
StarBlack:
	dc.w	0
StarGreen:
	dc.w	$0253
StarFade:					; 32 steps
	ds.w	32

*----------------------------------------------------------------------------
* From here on only screens: two for the animations, and two for the square and the star.
*----------------------------------------------------------------------------
AnimScreenA:
	ds.w	3150
AnimScreenB:
	ds.w	3150
ScreenA:					; (the other one is SCREENB, behind the part)
	ds.w	12320
