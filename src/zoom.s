*----------------------------------------------------------------------------
* zoom.s - The rotozoomer
*----------------------------------------------------------------------------

	include	"hardware.i"

SCREEN		equ	$5f212		; free memory behind this part

	org	$3c000


*----------------------------------------------------------------------------
* A picture turns and zooms: 192 * 192 pixels in blocks of 4 * 4, any of 4096 colours, 25
* times per second on a 68000.  "THIS IS 68000 AND AMIGA HARDWARE IN PERFECT HARMONY!!!"
*
* HOW: as in the plasma there is no bitmap, the copper list is the picture.  But the copper
* needs 8 pixels for each MOVE, so blocks of 4 pixels are impossible... unless:
*
*   - One line of graphics is repeated all the time.  It has stripes, 4 pixels wide, in
*     COLOR01, nothing, COLOR02, nothing, COLOR03...  Four bitplanes give 15 stripes and
*     six sprites (COLOR17-19, 21-23, 25-27) another 9.  These 24 colours are loaded
*     during the horizontal blank, in the first line of every 4.
*   - Between the stripes COLOR00 is visible, and there the copper changes it 24 times
*     per line, while the beam is running.
*
* That makes 48 columns with only 24 MOVEs in the visible part.  For the first kind only one
* word per block has to be written, and the CPU does it itself.  The second kind needs 4 of
* them (all the four lines): this is a job for the blitter, as in the plasma.
*
* The texture has 128 * 128 pixels, and each of its lines takes 256 bytes, so an address
* is built with two ANDs and a table.  It exists in 8 brightnesses for the fade: 256 KB
* of extra memory, prepared while the picture is shown.
*----------------------------------------------------------------------------
Zoom:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	d0,ExtMem			; where to find everything
	move.l	d1,FrameRoutine
	move.l	d2,FramePtr
	move.l	d3,UnpackPtr
	move.l	d4,DiskPtr
	move.l	#ZoomInt,VEC_LEVEL3.w		; our own interrupt routine
	bsr.w	PictureFalls			; the picture falls in
	bsr.w	PrepareZoom			; textures; the screen changes
	bsr.w	ShowSquare			; the square
	bsr.w	ShowZoom			; the rotozoomer
	bsr.w	LeaveZoom			; and away
	move.l	FrameRoutine(pc),VEC_LEVEL3.w	; the old interrupt routine
	movem.l	(sp)+,d0-d7/a0-a6
	rts
ExtMem:
	dc.l	0
FrameRoutine:
	dc.l	0
FramePtr:
	dc.l	0
UnpackPtr:
	dc.l	0
DiskPtr:
	dc.l	0
ScrollOn:
	dc.w	0

*----------------------------------------------------------------------------
* Every frame: move the text, and go on with the interrupt of the main program (behind its
* MOVEM and LEA).
*----------------------------------------------------------------------------
ZoomInt:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	CUSTOM,a6
	cmpi.w	#1,ScrollOn
	bne.s	.noscroll
	jsr	ScrollText			; next step of the text
.noscroll
	move.l	FrameRoutine(pc),a0
	lea	$a(a0),a0
	jmp	(a0)

ConvertScroller:
	lea	ScrollChars(pc),a0
	lea	ScrollerText,a1
	moveq	#50,d7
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
ScrollChars:
	dc.b	" ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,![]:;-+=/*",0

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
* The picture falls into the screen and swings up and down until it stands still.
*----------------------------------------------------------------------------
PictureFalls:
	bsr.s	WaitVBL
	move.l	#CL_Swing,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.l	FramePtr,a0
	clr.l	(a0)
.wait1
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait1
	move.l	#0,BLTAMOD(a6)
	move.l	#$ffffffff,BLTAFWM(a6)
	move.l	#$1000000,BLTCON0(a6)		; clear the high screen
	move.l	#SCREEN,BLTDPT(a6)
	move.w	#$d210,BLTSIZE(a6)		; 840 lines * 32 bytes
.wait2
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait2
	move.l	#SCREEN+$9900,BLTDPT(a6)
	move.w	#$d210,BLTSIZE(a6)		; 840 lines x 16 words
.wait3
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait3
	move.l	#$9f00000,BLTCON0(a6)		; and copy the picture to its middle
	move.l	#PictureGfx,BLTAPT(a6)
	move.l	#SCREEN+$6900,BLTDPT(a6)
	move.w	#$c008,BLTSIZE(a6)		; 6 planes * 128 lines
.wait4
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait4
	lea	CL_SwingColours(pc),a1
	lea	PictureColour1,a2
	moveq	#30,d7				; COLOR01-31
.colour
	move.w	(a2)+,(a1)
	addq.l	#4,a1
	dbf	d7,.colour
.wait
	cmpi.l	#3,(a0)
	blt.s	.wait
	bsr.w	WaitVBL
	move.b	#98,CL_SwingMode		; 6 planes, half brightness: on
.swing
	bsr.w	WaitVBL
	bsr.s	SwingPicture
	subq.w	#5,SwingSize			; smaller and smaller
	bpl.s	.swing
	rts

*----------------------------------------------------------------------------
* One frame of it: position = cosine * size.
*----------------------------------------------------------------------------
SwingPicture:
	movem.l	d0-d7/a0-a6,-(sp)
	move.w	SwingAngle(pc),d0
	addi.w	#64,d0
	andi.w	#$1ffe,d0
	move.w	d0,SwingAngle
	lea	BigCosine,a0
	move.w	0(a0,d0.w),d0
	muls.w	SwingSize(pc),d0
	swap	d0
	cmpi.w	#-204,d0			; never outside of the screen
	bge.s	.ok1
	move.w	#-204,d0
.ok1
	cmpi.w	#204,d0
	ble.s	.ok2
	move.w	#204,d0
.ok2
	muls.w	#96,d0				; 6 planes * 16 bytes
	addi.l	#SCREEN+$4c80,d0		; + middle
	moveq	#5,d1
	lea	CL_SwingPlanes(pc),a0
.plane
	move.w	d0,6(a0)
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	addi.l	#16,d0
	addq.l	#8,a0
	dbf	d1,.plane
	movem.l	(sp)+,d0-d7/a0-a6
	rts
SwingAngle:
	dc.w	0
SwingSize:
	dc.w	$01c0
CL_Swing:
	dc.w	DIWSTRT,$1c81
	dc.w	DIWSTOP,$34c1
	dc.w	DDFSTRT,$0068
	dc.w	DDFSTOP,$00a0
	dc.w	BPL1MOD,$0050
	dc.w	BPL2MOD,$0050
	dc.w	BPLCON0
CL_SwingMode:
	dc.w	$0200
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
	dc.w	COLOR01
CL_SwingColours:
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
	dc.w	$1b0f,$fffe			; wait line 27
CL_SwingPlanes:
	dc.w	BPL1PTH,SCREEN>>16,BPL1PTL,SCREEN&$ffff
	dc.w	BPL2PTH,$0005
	dc.w	BPL2PTL,$f222
	dc.w	BPL3PTH,$0005
	dc.w	BPL3PTL,$f232
	dc.w	BPL4PTH,$0005
	dc.w	BPL4PTL,$f242
	dc.w	BPL5PTH,$0005
	dc.w	BPL5PTL,$f252
	dc.w	BPL6PTH,$0005
	dc.w	BPL6PTL,$f262
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0254
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list

*----------------------------------------------------------------------------
* The picture is still there while the textures are calculated.  Then the background is
* replaced: purple from the top, blue from the bottom.
*----------------------------------------------------------------------------
PrepareZoom:
	bsr.w	WaitVBL
	move.l	FramePtr,a0
	clr.l	(a0)
	lea	PictureColour1,a0		; the same colours
	lea	CL_PictureColours,a1
	moveq	#30,d7
.colour
	move.w	(a0)+,(a1)
	addq.l	#4,a1
	dbf	d7,.colour
	bsr.w	WaitVBL
	move.l	#CL_Picture,COP1LC(a6)		; a list for the normal picture
	move.w	d0,COPJMP1(a6)
	jsr	ConvertScroller			; character codes
	jsr	MakeTextures			; 8 textures
	move.l	ExtMem,TexturePtr
	lea	CL_List1+4,a1			; the last line but one of the
	lea	CL_List2+4,a2			; upper half: sprites on again,
	move.w	#$8020,$4bb6(a1)		; the next line: other border
	move.w	#$8020,$4bb6(a2)
	move.w	#$180,$4c90(a1)
	move.w	#$180,$4c90(a2)
	move.l	FramePtr,a0
.wait35
	bsr.w	WaitVBL
	cmpi.l	#35,(a0)
	blt.s	.wait35
	beq.s	.intime				; exactly in time
.toolate
	clr.w	CUSTOM+COLOR00			; black flash: too slow
	btst.b	#6,CIAAPRA			; left mouse button pressed?
	bne.s	.toolate
.intime
	moveq	#26,d7
.down
	bsr.w	WaitVBL
	addq.b	#2,CL_UpperEdge			; purple gets higher
	subq.b	#2,CL_LowerEdge			; and blue as well
	dbf	d7,.down
	move.l	#$1fe0000,CL_Edge255		; line 255: that WAIT goes, and
	move.l	#$ffe1fffe,CL_EdgeLast		; the other one takes its place
	moveq	#10,d7
.up
	bsr.w	WaitVBL
	addq.b	#2,CL_UpperEdge
	subq.b	#2,CL_LowerEdge
	dbf	d7,.up
	moveq	#30,d7
.away
	bsr.w	WaitVBL
	addq.b	#2,CL_UpperEdge
	subq.b	#2,CL_LowerEdge
	bsr.w	EatPicture			; now they eat the picture
	dbf	d7,.away
	rts

*----------------------------------------------------------------------------
* The square, this time with a real 3D rotation.
*----------------------------------------------------------------------------
ShowSquare:
	bsr.w	WaitVBL
	move.l	#CL_Square,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	moveq	#31,d7
.wait
	bsr.w	WaitVBL
	dbf	d7,.wait
	moveq	#63,d7				; 64 frames
.frame
	bsr.w	WaitVBL
	bsr.w	FadeSquare			; brighter
	bsr.w	DrawSquare
	subq.w	#3,CentreX			; to the middle
	subq.w	#2,CentreY
	addq.w	#2,Distance			; and away
	dbf	d7,.frame
	rts

*----------------------------------------------------------------------------
* The rotozoomer itself: one picture every two frames.
*----------------------------------------------------------------------------
ShowZoom:
	bsr.w	WaitVBL
	move.l	#CL_Zoom,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.w	#1,ScrollOn			; start the text
	move.l	FramePtr,a0
	clr.l	(a0)
	move.l	#$700000,TextureU		; position in the texture, 16.16
	move.l	#$600000,TextureV
	move.l	#$10000,Unused1			; (these two are not used)
	move.l	#$18000,Unused2
	move.w	#4,WaveSpeed
	move.w	#64,ZoomMin			; zoom
	moveq	#6,d6				; 7 steps of brightness
.bright
	moveq	#2,d7
.fade
	bsr.w	WaitVBL
	move.l	FramePtr,a0
	cmpi.l	#2,(a0)				; two frames
	blt.s	.fade
	clr.l	(a0)
	bsr.w	DrawZoom
	dbf	d7,.fade
	addi.l	#$8000,TextureOffset		; next brighter texture
	dbf	d6,.bright
	move.w	#$3b7,d7			; 952 pictures
.run
	bsr.w	WaitVBL
	move.l	FramePtr,a0
	cmpi.l	#2,(a0)
	blt.s	.run
	clr.l	(a0)
	bsr.w	DrawZoom
	dbf	d7,.run
.closer
	bsr.w	WaitVBL
	bsr.w	DrawZoom
	subq.w	#4,ZoomMin			; zoom in: only a few pixels are left
	bne.s	.closer
	clr.w	ScrollOn			; stop the text
	rts
	dc.l	0

*----------------------------------------------------------------------------
* The square becomes a frame, the frame a line, and then the tiny LEMON. logo comes,
* gets its full stop, and falls down.
*----------------------------------------------------------------------------
LeaveZoom:
	bsr.w	WaitVBL
	move.l	#CL_Frame,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	moveq	#19,d7
.wait1
	bsr.w	WaitVBL
	dbf	d7,.wait1
	moveq	#47,d7
.smaller
	bsr.w	WaitVBL
	bsr.w	SmallerFrame
	dbf	d7,.smaller
	bsr.w	WaitVBL
	move.l	#CL_TinyLogo,COP1LC(a6)		; the tiny logo
	move.w	d0,COPJMP1(a6)
	moveq	#9,d7
.wait2
	bsr.w	WaitVBL
	dbf	d7,.wait2
	moveq	#32,d7
.logo
	bsr.w	WaitVBL
	addq.b	#3,SpriteLogo1+1		; from the left: HSTART
	addq.b	#3,SpriteLogo2+1
	dbf	d7,.logo
	moveq	#25,d7
.stop
	bsr.w	WaitVBL
	addi.b	#3,SpriteLogo1+1
	addi.b	#3,SpriteLogo2+1
	addi.b	#3,SpriteStop+1			; the full stop is faster
	dbf	d7,.stop
	move.l	#SpriteLogo2Stop,d0		; now it belongs to the logo
	move.w	d0,CL_Sprite5Lo
	swap	d0
	move.w	d0,CL_Sprite5Hi
	move.l	#NoSprite,d0			; and its own sprite is not needed
	move.w	d0,CL_Sprite2Lo
	swap	d0
	move.w	d0,CL_Sprite2Hi
	move.w	#120,d7				; 121 frames
.fall
	bsr.w	WaitVBL
	move.l	LogoControl(pc),d0
	move.l	d0,SpriteLogo1			; control words of both sprites
	addi.l	#$80000,d0
	move.l	d0,SpriteLogo2Stop
	addi.l	#$6789,LogoSpeed		; gravity
	move.w	LogoSpeed(pc),d0
	add.w	d0,LogoY
	cmpi.w	#$11d,LogoY			; at the floor?
	ble.s	.air
	move.l	LogoSpeed(pc),d0
	asr.l	#1,d0				; yes: bounce with half of the speed
	neg.l	d0
	addi.l	#$6789,d0
	tst.l	d0				; too slow for that?
	bmi.s	.bounce
	moveq	#0,d0
.bounce
	move.l	d0,LogoSpeed
	move.w	#$11d,LogoY
.air
	move.w	LogoY(pc),d0
	move.w	d0,d1
	addi.w	#9,d1				; 9 lines high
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
	ror.l	#8,d0
	lsl.w	#8,d1
	or.l	d0,d2
	or.l	d1,d2
	move.l	d2,LogoControl
	dbf	d7,.fall
	bsr.w	WaitVBL
	rts
LogoSpeed:					; 16.16
	dc.l	$fffb8000
LogoY:
	dc.w	$00a2
LogoControl:
	dc.l	$a2d0a900
LogoPos:					; HSTART, the rest is zero
	dc.l	$00d00000

*----------------------------------------------------------------------------
* One step of the frame: every side goes one or two pixels to the middle.
*----------------------------------------------------------------------------
SmallerFrame:
	addq.b	#1,SpriteLeft+1			; left side: a sprite
	subq.b	#1,SpriteRight+1		; right side
	addq.b	#2,CL_FrameTop			; top: two WAITs
	addq.b	#2,CL_FrameTop2
	subq.b	#2,CL_FrameBottom		; bottom
	subq.b	#2,CL_FrameBottom2
	cmpi.b	#$fe,CL_FrameBottom		; is it above line 256 now?
	bne.s	.above
	move.l	#$1fe0000,CL_FrameLine255	; then this WAIT must go to the end
	move.l	#$ffe1fffe,CL_FrameLast
.above
	subq.w	#1,FrameWait
	beq.s	.shorter
	rts
.shorter
	move.w	#4,FrameWait
	movem.l	FrameEnds(pc),a0-a1		; one byte less at both ends
	clr.b	(a0)+
	clr.b	-(a1)
	movem.l	a0-a1,FrameEnds
	rts
FrameWait:
	dc.w	$0004
FrameEnds:
	dc.l	FrameGfx
	dc.l	SpriteLeft
CL_Frame:
	dc.w	DIWSTRT,$4771
	dc.w	DIWSTOP,$09d1
	dc.w	DDFSTRT,$0058
	dc.w	DDFSTOP,$00b0
	dc.w	BPL1MOD,$ffe8
	dc.w	BPL2MOD,$ffe8
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0024
	dc.w	DMACON,$8020			; enable SPRITE
	dc.w	SPR0PTH,SpriteLeft>>16,SPR0PTL,SpriteLeft&$ffff
	dc.w	SPR1PTH,SpriteRight>>16,SPR1PTL,SpriteRight&$ffff
	dc.w	SPR2PTH,NoSprite>>16,SPR2PTL,NoSprite&$ffff
	dc.w	SPR3PTH,NoSprite>>16,SPR3PTL,NoSprite&$ffff
	dc.w	SPR4PTH,NoSprite>>16,SPR4PTL,NoSprite&$ffff
	dc.w	SPR5PTH,NoSprite>>16,SPR5PTL,NoSprite&$ffff
	dc.w	SPR6PTH,NoSprite>>16,SPR6PTL,NoSprite&$ffff
	dc.w	SPR7PTH,NoSprite>>16,SPR7PTL,NoSprite&$ffff
	dc.w	COLOR00,$0000
	dc.w	COLOR19,$0fff
	dc.w	COLOR17,$0524
	dc.w	COLOR18,$0524
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0524
	dc.w	BPL1PTH,FrameGfx>>16,BPL1PTL,FrameGfx&$ffff
	dc.w	$460f,$fffe			; wait line 70
	dc.w	COLOR01,$0524
CL_FrameTop:
	dc.w	$470f,$fffe			; wait line 71
	dc.w	COLOR01,$0fff
	dc.w	BPLCON0,$1200			; 1 bitplanes
CL_FrameTop2:
	dc.w	$480f,$fffe			; wait line 72
	dc.w	COLOR01,$0411
	dc.w	$a80f,$fffe			; wait line 168
	dc.w	COLOR00,$0245
	dc.w	COLOR17,$0245
	dc.w	COLOR18,$0245
CL_FrameLine255:
	dc.w	$ffe1,$fffe			; wait line 255
CL_FrameBottom:
	dc.w	$080f,$fffe			; wait line 8
	dc.w	COLOR01,$0fff
CL_FrameBottom2:
	dc.w	$090f,$fffe			; wait line 9
	dc.w	COLOR01,$0245
	dc.w	BPLCON0,$0200			; 0 bitplanes
CL_FrameLast:
	dc.w	$1fe,$0000
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list
FrameGfx:					; the horizontal lines
	dc.w	$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff
SpriteLeft:
	incbin	"data/zoom_sprite_left.bin"	; 784 bytes
SpriteRight:
	incbin	"data/zoom_sprite_right.bin"	; 784 bytes
CL_TinyLogo:
	dc.w	DIWSTRT,$2861
	dc.w	DIWSTOP,$28d1
	dc.w	DDFSTRT,$0028
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$ffd2
	dc.w	BPL2MOD,$ffd2
	dc.w	BPLCON0,$1200			; 1 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0024
	dc.w	COLOR00,$0000
	dc.w	COLOR17,$0fff
	dc.w	COLOR18,$0fff
	dc.w	COLOR19,$0fff
	dc.w	COLOR21,$0fff
	dc.w	COLOR22,$0000
	dc.w	COLOR23,$0c04
	dc.w	SPR0PTH
CL_Sprite2Hi:
	dc.w	$0003
	dc.w	SPR0PTL
CL_Sprite2Lo:
	dc.w	$cf06
	dc.w	SPR1PTH,NoSprite>>16,SPR1PTL,NoSprite&$ffff
	dc.w	SPR2PTH,SpriteLogo1>>16,SPR2PTL,SpriteLogo1&$ffff
	dc.w	SPR3PTH
CL_Sprite5Hi:
	dc.w	$0003
	dc.w	SPR3PTL
CL_Sprite5Lo:
	dc.w	$cf42
	dc.w	SPR4PTH,NoSprite>>16,SPR4PTL,NoSprite&$ffff
	dc.w	SPR5PTH,NoSprite>>16,SPR5PTL,NoSprite&$ffff
	dc.w	SPR6PTH,NoSprite>>16,SPR6PTL,NoSprite&$ffff
	dc.w	SPR7PTH,NoSprite>>16,SPR7PTL,NoSprite&$ffff
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0524
	dc.w	BPL1PTH,EmptyLine>>16,BPL1PTL,EmptyLine&$ffff
	dc.w	$a80f,$fffe			; wait line 168
	dc.w	COLOR00,$0245
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list
EmptyLine:
	ds.w	23

*----------------------------------------------------------------------------
* The tiny LEMON. logo: two sprites, the full stop, and the second sprite with it.
*----------------------------------------------------------------------------
SpriteStop:
	dc.w	$a78f,$a901
	dc.w	$c000,$0000
	dc.w	$c000,$0000
	dc.w	$0000,$0000
SpriteLogo1:
	dc.w	$a21e,$ab00
	dc.w	$0000,$00ff
	dc.w	$00fc,$39ff
	dc.w	$11fa,$2b8d
	dc.w	$13f5,$2f7a
	dc.w	$17e5,$2f1a
	dc.w	$1fc5,$2f7a
	dc.w	$1ff5,$318a
	dc.w	$3f00,$7fff
	dc.w	$0000,$ff00
	dc.w	$0000,$0000
SpriteLogo2:
	dc.w	$a226,$ab00
	dc.w	$0000,$0000
	dc.w	$0000,$def0
	dc.w	$8c60,$7398
	dc.w	$5290,$ad68
	dc.w	$5290,$ad6f
	dc.w	$5290,$ad69
	dc.w	$4c90,$b369
	dc.w	$0000,$ffff
	dc.w	$0000,$0000
	dc.w	$0000,$0000
SpriteLogo2Stop:
	dc.w	$a2d7,$ab00
	dc.w	$0000,$0000
	dc.w	$0000,$def0
	dc.w	$8c60,$7398
	dc.w	$5290,$ad68
	dc.w	$5290,$ad6f
	dc.w	$5296,$ad69
	dc.w	$4c96,$b369
	dc.w	$0000,$ffff
	dc.w	$0000,$0000
	dc.w	$0000,$0000

*----------------------------------------------------------------------------
* Colours of the square: next step every 6 frames.
*----------------------------------------------------------------------------
FadeSquare:
	tst.b	SquareReady
	beq.s	.notready
	rts
.notready
	subq.b	#1,SquareWait
	beq.s	.step
	rts
.step
	move.b	#6,SquareWait
	movem.l	SquareColours(pc),a0-a1
	move.w	(a0)+,CL_SquareUpper		; upper half
	move.w	(a1)+,CL_SquareLower		; lower half
	movem.l	a0-a1,SquareColours
	tst.w	(a0)
	smi	SquareReady
	rts
SquareWait:
	dc.b	$04
SquareReady:
	ds.b	1
SquareColours:
	dc.l	SquareUpper
	dc.l	SquareLower
SquareUpper:
	dc.w	$0524,$0625,$0736,$0857,$0968,$0b7a,$0c9b,$0dbc,$0edd,$0fff,$ffff
SquareLower:
	dc.w	$0245,$0256,$0367,$0578,$0689,$07ab,$09bc,$0bcd,$0dde,$0fff

*----------------------------------------------------------------------------
* Clear two lines of the picture at the top and two at the bottom.
*----------------------------------------------------------------------------
EatPicture:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	#0,BLTDMOD(a6)
	move.l	EatTop(pc),BLTDPT(a6)
	move.w	#$308,BLTSIZE(a6)		; 2 lines * 6 planes
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.l	EatBottom(pc),BLTDPT(a6)
	move.w	#$308,BLTSIZE(a6)		; 12 lines x 8 words
	addi.l	#192,EatTop			; further down
	subi.l	#192,EatBottom			; and further up
	movem.l	(sp)+,d0-d7/a0-a6
	rts
EatTop:
	dc.l	PictureGfx
EatBottom:
	dc.l	PictureGfx+12096
CL_Picture:
	dc.w	DIWSTRT,$6881
	dc.w	DIWSTOP,$e8c1
	dc.w	DDFSTRT,$0068
	dc.w	DDFSTOP,$00a0
	dc.w	BPL1MOD,$0050
	dc.w	BPL2MOD,$0050
	dc.w	BPLCON0,$6200			; 6 bitplanes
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
	dc.w	COLOR01
CL_PictureColours:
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
	dc.w	BPL1PTH,PictureGfx>>16,BPL1PTL,PictureGfx&$ffff
	dc.w	BPL2PTH,(PictureGfx+16)>>16,BPL2PTL,(PictureGfx+16)&$ffff
	dc.w	BPL3PTH,(PictureGfx+32)>>16,BPL3PTL,(PictureGfx+32)&$ffff
	dc.w	BPL4PTH,(PictureGfx+48)>>16,BPL4PTL,(PictureGfx+48)&$ffff
	dc.w	BPL5PTH,(PictureGfx+64)>>16,BPL5PTL,(PictureGfx+64)&$ffff
	dc.w	BPL6PTH,(PictureGfx+80)>>16,BPL6PTL,(PictureGfx+80)&$ffff
	dc.w	$1b0f,$fffe			; wait line 27
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0524
CL_UpperEdge:
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0254
CL_Edge255:
	dc.w	$ffe1,$fffe			; wait line 255
CL_LowerEdge:
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0245
CL_EdgeLast:
	dc.w	$1fe,$0000
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list

*----------------------------------------------------------------------------
* One frame of the square.
*----------------------------------------------------------------------------
DrawSquare:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	Screen2(pc),d0			; swap the two screens
	move.l	Screen1(pc),Screen2
	move.l	d0,Screen1
	move.w	d0,CL_SquareLo
	swap	d0
	move.w	d0,CL_SquareHi
	swap	d0
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	#0,BLTDMOD(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.l	Screen2,BLTDPT(a6)
	move.w	#$4516,BLTSIZE(a6)		; 276 lines x 22 words
	bsr.w	RotatePoints			; rotate the 4 points
	bsr.w	DrawPolygon			; outline
	bsr.w	FillScreen			; fill
	movem.l	(sp)+,d0-d7/a0-a6
	rts

*----------------------------------------------------------------------------
* Rotate the points around three axes and project them.  This is the complete version of
* the routine; the other parts have only the last rotation.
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
	movem.w	AngleX(pc),d0-d2		; sine and cosine of the angles
	move.w	0(a0,d0.w),CosX
	move.w	0(a1,d0.w),SinX
	move.w	0(a0,d1.w),CosY
	move.w	0(a1,d1.w),SinY
	move.w	0(a0,d2.w),CosZ
	move.w	0(a1,d2.w),SinZ
.point
	movem.w	(a2)+,d0-d2
	move.w	d2,d3
	move.w	d0,d4
	movem.w	CosY(pc),d5-d6			; around the Y axis
	muls.w	d5,d2
	muls.w	d6,d4
	muls.w	d5,d0
	muls.w	d6,d3
	sub.l	d4,d2
	add.l	d3,d0
	add.l	d2,d2				; 2.14 -> 1.15
	add.l	d0,d0
	swap	d2
	swap	d0
	move.w	d1,d3
	move.w	d2,d4
	movem.w	CosX(pc),d5-d6			; around the X axis
	muls.w	d5,d1
	muls.w	d6,d4
	muls.w	d5,d2
	muls.w	d6,d3
	sub.l	d4,d1
	add.l	d3,d2
	add.l	d1,d1
	add.l	d2,d2
	swap	d1
	swap	d2
	move.w	d0,d3
	move.w	d1,d4
	movem.w	CosZ(pc),d5-d6			; around the Z axis
	muls.w	d5,d0
	muls.w	d6,d4
	muls.w	d5,d1
	muls.w	d6,d3
	sub.l	d4,d0
	add.l	d3,d1
	add.l	d0,d0
	add.l	d1,d1
	swap	d0
	swap	d1
	ext.l	d0
	ext.l	d1
	move.w	#9,d3				; perspective: *512,
	asl.l	d3,d0
	asl.l	d3,d1
	add.w	Distance(pc),d2			; / (z + distance)
	tst.w	d2
	beq.s	.behind
	divs.w	d2,d0
	divs.w	d2,d1
.behind
	add.w	CentreX(pc),d0			; centre
	add.w	CentreY(pc),d1
	move.w	d0,(a3)+
	move.w	d1,(a3)+
	dbf	d7,.point
	rts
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
Sine:						; 90 degrees of sine, and then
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
Cosine:						; 512 steps of cosine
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
	move.w	#$114,d6			; and bottom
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
	cmp.w	d1,d3
	bgt.s	.down
	exg	d0,d2
	exg	d1,d3
	beq.s	.none				; horizontal: not needed
.down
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
	add.w	d2,d2
	move.w	d2,d1
	sub.w	d3,d2
	addx.b	d5,d5
	andi.w	#$f,d0
	add.b	d0,d0
	add.l	Screen2(pc),d4			; + screen
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	d2,BLTAPTL(a6)
	sub.w	d3,d2
	lsl.w	#6,d3
	ori.b	#2,d3
	move.w	LineShifts(pc,d0.w),BLTCON0(a6)
	move.b	LineOctants(pc,d5.w),BLTCON1+1(a6)
	move.l	d4,BLTCPT(a6)
	move.l	d4,BLTDPT(a6)
	movem.w	d1-d2,BLTBMOD(a6)
	move.w	d3,BLTSIZE(a6)			; go
.none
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
	addi.l	#$2f6e,d0			; last word of the screen
	move.l	d0,BLTDPT(a6)
	move.l	d0,BLTAPT(a6)
	move.w	#$4516,BLTSIZE(a6)		; 276 lines x 22 words
	rts
NumPoints:
	dc.w	$0004
AngleSteps:					; per frame
	dc.w	$0000,$0000,$0008
Distance:
	dc.w	$0180
CentreX:
	dc.w	$016c
CentreY:
	dc.w	$0108
Screen1:
	dc.l	SCREEN
Screen2:
	dc.l	SCREEN+$2f70
AngleX:
	dc.w	0
AngleY:
	dc.w	0
AngleZ:
	dc.w	$0000
Points2D:					; x,y of 100 points
	ds.w	200
Polygon:					; the same, closed
	ds.w	200
Points:						; x,y,z
	dc.w	$ff9e,$ff9e,$0000
	dc.w	$0062,$ff9e,$0000
	dc.w	$0062,$0062,$0000
	dc.w	$ff9e,$0062,$0000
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
	dc.w	$2ec0,$2eec,$2f18,$2f44
CL_Square:
	dc.w	DIWSTRT,$2071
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
	dc.w	COLOR00,$0524
	dc.w	BPL1PTH
CL_SquareHi:
	dc.w	$0005
	dc.w	BPL1PTL
CL_SquareLo:
	dc.w	$f212
	dc.w	COLOR01
CL_SquareUpper:
	dc.w	$0524
	dc.w	$a80f,$fffe			; wait line 168
	dc.w	COLOR00,$0245
	dc.w	COLOR01
CL_SquareLower:
	dc.w	$0245
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list

*----------------------------------------------------------------------------
* One picture of the rotozoomer.
*   d0/d1 = u and v, 16.16    d2/d3 = steps    d6 = $fe    a0 = texture
*   a1 = v -> line of the texture    a2 = list    a4 = BLTADAT    a5 = BLTSIZE
*----------------------------------------------------------------------------
DrawZoom:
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
	move.w	#$ca,BLTDMOD(a6)		; next line: 204 bytes further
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
	move.l	Lists2,a2
	add.l	#6,a2				; first MOVE to a stripe colour
	lea	$64(a2),a3			; 25 MOVEs further: COLOR00
	movem.l	TextureU,d0-d1			; centre
	move.w	#254,d6				; 128 texels * 2
	move.w	#$101,d7
	rept	24
	add.l	d3,d0				; go back 24 columns
	sub.l	d2,d1
	endr
	rept	24
	sub.l	d2,d0				; and 24 rows: the upper left corner
	sub.l	d3,d1
	endr
	moveq	#3,d7				; columns 0 to 7 of 48
.column1
	movem.l	d0-d1,-(sp)			; first a stripe, by the CPU
n	set	0
	rept	24
	move.l	d0,d4				; u
	swap	d4
	and.w	d6,d4
	move.l	d1,d5				; v
	swap	d5
	and.w	d6,d5
	add.w	0(a1,d5.w),d4			; address
	move.w	0(a0,d4.w),n*$330(a2)		; colour into the first line of 4
	add.l	d2,d0				; next row
	add.l	d3,d1
n	set	n+1
	endr
	lea	$4c80(a2),a2			; displacements end at 32767
n	set	0
	rept	24
	move.l	d0,d4
	swap	d4
	and.w	d6,d4
	move.l	d1,d5
	swap	d5
	and.w	d6,d5
	add.w	0(a1,d5.w),d4
	move.w	0(a0,d4.w),n*$330(a2)
	add.l	d2,d0
	add.l	d3,d1
n	set	n+1
	endr
	lea	-$4c80(a2),a2
	move.l	(sp)+,d0			; top of the next column
	move.l	(sp)+,d1
	sub.l	d3,d0
	add.l	d2,d1
	move.l	a3,(a6)				; now COLOR00: BLTDPT
	movem.l	d0-d1,-(sp)
	rept	48
	move.l	d0,d4
	swap	d4
	and.w	d6,d4
	move.l	d1,d5
	swap	d5
	and.w	d6,d5
	add.w	0(a1,d5.w),d4
	move.w	0(a0,d4.w),(a4)			; BLTADAT
	move.w	#$101,(a5)			; BLTSIZE: 1 word * 4 lines
	add.l	d2,d0
	add.l	d3,d1
	endr
	move.l	(sp)+,d0			; top of the next column
	move.l	(sp)+,d1
	sub.l	d3,d0
	add.l	d2,d1
	addq.l	#4,a2				; next MOVEs
	addq.l	#4,a3
	dbf	d7,.column1
	addq.l	#4,a2				; leave out the border colour
	moveq	#19,d7				; columns 8 to 47
.column2
	movem.l	d0-d1,-(sp)
n	set	0
	rept	24
	move.l	d0,d4
	swap	d4
	and.w	d6,d4
	move.l	d1,d5
	swap	d5
	and.w	d6,d5
	add.w	0(a1,d5.w),d4
	move.w	0(a0,d4.w),n*$330(a2)
	add.l	d2,d0
	add.l	d3,d1
n	set	n+1
	endr
	lea	$4c80(a2),a2
n	set	0
	rept	24
	move.l	d0,d4
	swap	d4
	and.w	d6,d4
	move.l	d1,d5
	swap	d5
	and.w	d6,d5
	add.w	0(a1,d5.w),d4
	move.w	0(a0,d4.w),n*$330(a2)
	add.l	d2,d0
	add.l	d3,d1
n	set	n+1
	endr
	lea	-$4c80(a2),a2
	move.l	(sp)+,d0
	move.l	(sp)+,d1
	sub.l	d3,d0
	add.l	d2,d1
	move.l	a3,(a6)
	movem.l	d0-d1,-(sp)
	rept	48
	move.l	d0,d4
	swap	d4
	and.w	d6,d4
	move.l	d1,d5
	swap	d5
	and.w	d6,d5
	add.w	0(a1,d5.w),d4
	move.w	0(a0,d4.w),(a4)
	move.w	#$101,(a5)
	add.l	d2,d0
	add.l	d3,d1
	endr
	move.l	(sp)+,d0
	move.l	(sp)+,d1
	sub.l	d3,d0
	add.l	d2,d1
	addq.l	#4,a2
	addq.l	#4,a3
	dbf	d7,.column2
	movem.l	(sp)+,d0-d7/a0-a6
	rts
WaveAngle:
	dc.w	$0080
WaveSpeed:
	dc.w	$0002
ZoomMin:
	dc.w	$00c0
TurnChange:
	dc.w	$fffe
TurnCount:
	dc.w	$0010
TurnWait:
	dc.w	$0001
TexturePtr:
	dc.l	0
TextureOffset:					; + $8000: next brightness
	dc.l	0
TurnSpeed:
	dc.w	$ffe0
ZoomNow:
	dc.w	0
Unused1:
	dc.l	0
Unused2:
	dc.l	0
TextureU:
	dc.l	$ff880000
TextureV:
	dc.l	$ffc20000
TurnAngle:
	dc.w	$1800
Lists1:						; copper lists: visible,
	dc.l	CL_List1
Lists2:						; hidden
	dc.l	CL_List2

*----------------------------------------------------------------------------
* v * 128: offset of the texture line.  Only the first 256 bytes are ever used.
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
	incbin	"data/zoom_sine.bin"		; 8192 bytes
ZoomWave:					; 512 steps
	dc.w	$0000,$0000,$0000,$0001,$0003,$0005,$0007,$000a
	dc.w	$000d,$0010,$0014,$0019,$001d,$0022,$0028,$002e
	dc.w	$0034,$003b,$0042,$004a,$0052,$005a,$0063,$006c
	dc.w	$0076,$0080,$008a,$0095,$00a0,$00ac,$00b8,$00c4
	dc.w	$00d1,$00de,$00eb,$00f9,$0108,$0116,$0125,$0134
	dc.w	$0144,$0154,$0165,$0176,$0187,$0198,$01aa,$01bc
	dc.w	$01cf,$01e2,$01f5,$0209,$021d,$0231,$0246,$025a
	dc.w	$0270,$0285,$029b,$02b1,$02c8,$02df,$02f6,$030d
	dc.w	$0325,$033d,$0355,$036e,$0387,$03a0,$03b9,$03d3
	dc.w	$03ed,$0407,$0422,$043c,$0457,$0473,$048e,$04aa
	dc.w	$04c6,$04e2,$04fe,$051b,$0538,$0555,$0572,$058f
	dc.w	$05ad,$05cb,$05e9,$0607,$0626,$0644,$0663,$0682
	dc.w	$06a1,$06c0,$06e0,$06ff,$071f,$073f,$075f,$077f
	dc.w	$079f,$07c0,$07e0,$0801,$0821,$0842,$0863,$0884
	dc.w	$08a5,$08c6,$08e7,$0909,$092a,$094b,$096d,$098e
	dc.w	$09b0,$09d2,$09f3,$0a15,$0a37,$0a58,$0a7a,$0a9c
	dc.w	$0abe,$0adf,$0b01,$0b23,$0b44,$0b66,$0b88,$0ba9
	dc.w	$0bcb,$0bed,$0c0e,$0c30,$0c51,$0c72,$0c94,$0cb5
	dc.w	$0cd6,$0cf7,$0d18,$0d39,$0d5a,$0d7a,$0d9b,$0dbb
	dc.w	$0ddc,$0dfc,$0e1c,$0e3c,$0e5c,$0e7c,$0e9b,$0ebb
	dc.w	$0eda,$0ef9,$0f18,$0f37,$0f55,$0f74,$0f92,$0fb0
	dc.w	$0fce,$0fec,$1009,$1026,$1043,$1060,$107d,$1099
	dc.w	$10b5,$10d1,$10ed,$1108,$1124,$113f,$1159,$1174
	dc.w	$118e,$11a8,$11c2,$11db,$11f4,$120d,$1226,$123e
	dc.w	$1256,$126e,$1285,$129c,$12b3,$12ca,$12e0,$12f6
	dc.w	$130b,$1321,$1335,$134a,$135e,$1372,$1386,$1399
	dc.w	$13ac,$13bf,$13d1,$13e3,$13f4,$1405,$1416,$1427
	dc.w	$1437,$1447,$1456,$1465,$1473,$1482,$1490,$149d
	dc.w	$14aa,$14b7,$14c3,$14cf,$14db,$14e6,$14f1,$14fb
	dc.w	$1505,$150f,$1518,$1521,$1529,$1531,$1539,$1540
	dc.w	$1547,$154d,$1553,$1559,$155e,$1562,$1567,$156b
	dc.w	$156e,$1571,$1574,$1576,$1578,$157a,$157b,$157b
	dc.w	$157b,$157b,$157b,$157a,$1578,$1576,$1574,$1571
	dc.w	$156e,$156b,$1567,$1562,$155e,$1559,$1553,$154d
	dc.w	$1547,$1540,$1539,$1531,$1529,$1521,$1518,$150f
	dc.w	$1505,$14fb,$14f1,$14e6,$14db,$14cf,$14c3,$14b7
	dc.w	$14aa,$149d,$1490,$1482,$1473,$1465,$1456,$1447
	dc.w	$1437,$1427,$1416,$1405,$13f4,$13e3,$13d1,$13bf
	dc.w	$13ac,$1399,$1386,$1372,$135e,$134a,$1335,$1321
	dc.w	$130b,$12f6,$12e0,$12ca,$12b3,$129c,$1285,$126e
	dc.w	$1256,$123e,$1226,$120d,$11f4,$11db,$11c2,$11a8
	dc.w	$118e,$1174,$1159,$113f,$1124,$1108,$10ed,$10d1
	dc.w	$10b5,$1099,$107d,$1060,$1043,$1026,$1009,$0fec
	dc.w	$0fce,$0fb0,$0f92,$0f74,$0f55,$0f37,$0f18,$0ef9
	dc.w	$0eda,$0ebb,$0e9b,$0e7c,$0e5c,$0e3c,$0e1c,$0dfc
	dc.w	$0ddc,$0dbb,$0d9b,$0d7a,$0d5a,$0d39,$0d18,$0cf7
	dc.w	$0cd6,$0cb5,$0c94,$0c72,$0c51,$0c30,$0c0e,$0bed
	dc.w	$0bcb,$0ba9,$0b88,$0b66,$0b44,$0b23,$0b01,$0adf
	dc.w	$0abe,$0a9c,$0a7a,$0a58,$0a37,$0a15,$09f3,$09d2
	dc.w	$09b0,$098e,$096d,$094b,$092a,$0909,$08e7,$08c6
	dc.w	$08a5,$0884,$0863,$0842,$0821,$0801,$07e0,$07c0
	dc.w	$079f,$077f,$075f,$073f,$071f,$06ff,$06e0,$06c0
	dc.w	$06a1,$0682,$0663,$0644,$0626,$0607,$05e9,$05cb
	dc.w	$05ad,$058f,$0572,$0555,$0538,$051b,$04fe,$04e2
	dc.w	$04c6,$04aa,$048e,$0473,$0457,$043c,$0422,$0407
	dc.w	$03ed,$03d3,$03b9,$03a0,$0387,$036e,$0355,$033d
	dc.w	$0325,$030d,$02f6,$02df,$02c8,$02b1,$029b,$0285
	dc.w	$0270,$025a,$0246,$0231,$021d,$0209,$01f5,$01e2
	dc.w	$01cf,$01bc,$01aa,$0198,$0187,$0176,$0165,$0154
	dc.w	$0144,$0134,$0125,$0116,$0108,$00f9,$00eb,$00de
	dc.w	$00d1,$00c4,$00b8,$00ac,$00a0,$0095,$008a,$0080
	dc.w	$0076,$006c,$0063,$005a,$0052,$004a,$0042,$003b
	dc.w	$0034,$002e,$0028,$0022,$001d,$0019,$0014,$0010
	dc.w	$000d,$000a,$0007,$0005,$0003,$0001,$0000,$0000

*----------------------------------------------------------------------------
* One step of the text at the bottom.  It moves two pixels per frame, and every 8th frame
* the hidden buffer, shifted by a word, is shown.  To have no slow frame at all, the
* copy is done in 8 slices of 2 lines.
*----------------------------------------------------------------------------
ScrollText:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	ShinePtr(pc),a0			; the colours of the letters move:
	move.w	(a0)+,d0			; other start in the second plane
	lea	ShineGfx,a1
	lea	0(a1,d0.w),a1
	move.l	a1,d0
	move.w	d0,CL_ShineLo
	swap	d0
	move.w	d0,CL_ShineHi
	tst.w	(a0)				; end of the table
	bpl.s	.colours
	lea	ShineTable(pc),a0
.colours
	move.l	a0,ShinePtr
	tst.b	ScrollSwap			; time to swap?
	bpl.s	.noswap
	clr.b	ScrollSwap
	move.l	Buffer2(pc),d0
	move.l	Buffer1(pc),Buffer2
	move.l	d0,Buffer1
	lea	CL_ScrollPlanes(pc),a0		; two planes with the text
	move.w	d0,4(a0)
	swap	d0
	move.w	d0,(a0)
	swap	d0
	addi.l	#26,d0
	addq.l	#8,a0
	move.w	d0,4(a0)
	swap	d0
	move.w	d0,(a0)
.noswap
	move.l	Buffer2(pc),a0
	move.l	Buffer1(pc),a1
	lea	2(a1),a1			; one word to the left
	moveq	#0,d0
	move.b	ScrollLine(pc),d0		; lines done so far
	muls.w	#26,d0
	add.l	d0,a0
	add.l	d0,a1
	move.l	(a1)+,(a0)+			; two lines of 26 bytes
	move.l	(a1)+,(a0)+
	move.l	(a1)+,(a0)+
	move.l	(a1)+,(a0)+
	move.l	(a1)+,(a0)+
	move.l	(a1),(a0)
	addq.l	#6,a0
	addq.l	#6,a1
	move.l	(a1)+,(a0)+
	move.l	(a1)+,(a0)+
	move.l	(a1)+,(a0)+
	move.l	(a1)+,(a0)+
	move.l	(a1)+,(a0)+
	move.l	(a1),(a0)
	move.b	ScrollFine(pc),CL_ScrollFine	; BPLCON1
	addq.b	#2,ScrollLine
	subq.w	#2,ScrollCount
	cmpi.w	#-2,ScrollCount
	bne.w	.done				; last slice?
	move.w	#14,ScrollCount
	move.b	#0,ScrollLine
	move.b	#$ff,ScrollSwap
	move.l	Buffer2(pc),a0			; two new letters at the right
	lea	$18(a0),a0
	move.l	ScrollPtr(pc),a3
	moveq	#0,d1
	move.b	(a3)+,d1
	bpl.s	.got1
	lea	ScrollerText(pc),a3		; end of the text: from the start
	move.b	(a3)+,d1
.got1
	moveq	#0,d2
	move.b	(a3)+,d2
	bpl.s	.got2
	lea	ScrollerText(pc),a3
	move.b	(a3)+,d2
.got2
	move.l	a3,ScrollPtr
	lea	ScrollFont,a1			; 16 lines of 50 characters
	lea	0(a1,d2.w),a2
	lea	0(a1,d1.w),a1
	rept	15
	move.b	(a1),(a0)
	move.b	(a2),1(a0)
	lea	$1a(a0),a0
	lea	$32(a1),a1
	lea	$32(a2),a2
	endr
	move.b	(a1),(a0)
	move.b	(a2),1(a0)
.done
	movem.l	(sp)+,d0-d7/a0-a6
	rts
ScrollCount:
	ds.b	1
ScrollFine:
	dc.b	$0e
ScrollLine:
	ds.b	1
ScrollSwap:
	ds.b	1
ScrollPtr:
	dc.l	ScrollerText
Buffer1:
	dc.l	TextBuffers
Buffer2:
	dc.l	TextBuffers+416
ShinePtr:
	dc.l	ShineTable
ShineTable:					; offsets, 104 bytes = 4 lines; -1 = end
	dc.w	$0000,$0548,$00d0,$0478,$01a0,$03a8,$0270,$02d8
	dc.w	$0340,$0208,$0410,$0138,$04e0,$0068,$05b0,$ffff
ScrollerText:
	dc.b	"        NOT ANOTHER ROTATION ROUTINE!!! WELL ITS NOT "
	dc.b	"THE BIGGEST BUT I THINK ITS ONE OF THE BEST... IT CAN "
	dc.b	"HANDLE UP TO 4096 COLOURS, RUNS AT 25 FRAMES PER "
	dc.b	"SECOND, SCREEN SIZE = [192 X 192] / MADE FROM [4 X 4] "
	dc.b	"PIXEL BLOCKS, YOU CAN ALSO ZOOM IN REAL CLOSE UNLIKE "
	dc.b	"MOST OTHER WOBBLY UN-COLOURFUL VERSIONS I HAVE SEEN, "
	dc.b	"AND THERE IS NO PRECALCULATION OR ANIMATION, UNLIKE 99 "
	dc.b	"PERCENT OF ALL OTHERS... THIS IS 68000 AND AMIGA "
	dc.b	"HARDWARE IN PERFECT "
	dc.b	"HARMONY!!!                                              "
	dc.b	"   "
	dc.b	$ff
CL_Zoom:
	dc.w	DIWSTRT,$4881
	dc.w	DIWSTOP,$1ac1
	dc.w	DDFSTRT,$0058
	dc.w	DDFSTOP,$0090
	dc.w	BPL1MOD,$fff0
	dc.w	BPL2MOD,$fff0
	dc.w	BPLCON0,$4200			; 4 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0024
	dc.w	SPR0PTH,StripeSprites>>16,SPR0PTL,StripeSprites&$ffff
	dc.w	SPR1PTH,StripeSprite2>>16,SPR1PTL,StripeSprite2&$ffff
	dc.w	SPR2PTH,StripeSprite3>>16,SPR2PTL,StripeSprite3&$ffff
	dc.w	SPR3PTH,StripeSprite4>>16,SPR3PTL,StripeSprite4&$ffff
	dc.w	SPR4PTH,StripeSprite5>>16,SPR4PTL,StripeSprite5&$ffff
	dc.w	SPR5PTH,StripeSprite6>>16,SPR5PTL,StripeSprite6&$ffff
	dc.w	SPR6PTH,FrameSprite1>>16,SPR6PTL,FrameSprite1&$ffff
	dc.w	SPR7PTH,FrameSprite2>>16,SPR7PTL,FrameSprite2&$ffff
	dc.w	COLOR00,$0000
	dc.w	COLOR29,$0fff
	dc.w	COLOR30,$0524
	dc.w	COLOR31,$0245
	dc.w	BPL1PTH,Stripes>>16,BPL1PTL,Stripes&$ffff
	dc.w	BPL2PTH,(Stripes+16)>>16,BPL2PTL,(Stripes+16)&$ffff
	dc.w	BPL3PTH,(Stripes+32)>>16,BPL3PTL,(Stripes+32)&$ffff
	dc.w	BPL4PTH,(Stripes+48)>>16,BPL4PTL,(Stripes+48)&$ffff
	dc.w	DMACON,$8020			; enable SPRITE
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0524
	dc.w	$475f,$fffe			; wait line 71
	dc.w	COLOR00,$0fff
	dc.w	$47bd,$fffe			; wait line 71
	dc.w	BPL1DAT,$0000
	dc.w	COLOR00,$0524
	dc.w	COP2LCH
CL_ZoomHi:
	dc.w	$0004
	dc.w	COP2LCL
CL_ZoomLo:
	dc.w	$3a70
	dc.w	COPJMP2,$0000
CL_ZoomEnd:
	dc.w	$080f,$fffe			; wait line 8
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	$085f,$fffe			; wait line 8
	dc.w	COLOR00,$0fff
	dc.w	$08bd,$fffe			; wait line 8
	dc.w	BPL1DAT,$0000
	dc.w	COLOR00,$0245
	dc.w	$090f,$fffe			; wait line 9
	dc.w	DIWSTRT,$12c1
	dc.w	DIWSTOP,$1a81
	dc.w	DDFSTRT,$0050
	dc.w	DDFSTOP,$00b0
	dc.w	BPL1MOD,$001a
	dc.w	BPL2MOD,$0000
	dc.w	COLOR00,$0245
	dc.w	COLOR01,$0fda
	dc.w	COLOR02,$0245
	dc.w	COLOR03,$0245
	dc.w	COLOR04,$0ca7
	dc.w	COLOR05,$0976
	dc.w	COLOR06,$0245
	dc.w	COLOR07,$0245
	dc.w	$100f,$fffe			; wait line 16
	dc.w	SPR0DATA,$0000
	dc.w	SPR0DATB,$0000
	dc.w	SPR1DATA,$0000
	dc.w	SPR1DATB,$0000
	dc.w	SPR2DATA,$0000
	dc.w	SPR2DATB,$0000
	dc.w	SPR3DATA,$0000
	dc.w	SPR3DATB,$0000
	dc.w	SPR4DATA,$0000
	dc.w	SPR4DATB,$0000
	dc.w	SPR5DATA,$0000
	dc.w	SPR5DATB,$0000
	dc.w	SPR6DATA,$0000
	dc.w	SPR6DATB,$0000
	dc.w	SPR7DATA,$0000
	dc.w	SPR7DATB,$0000
	dc.w	BPLCON1
	dc.b	$00
CL_ScrollFine:
	dc.b	$00
	dc.w	$00e0
CL_ScrollPlanes:
	dc.w	$0005,$00e2
	dc.w	$6c88,$00e8
	dc.w	$0005,$00ea
	dc.w	$6ca2,$00e4
CL_ShineHi:
	dc.w	$0005,$00e6
CL_ShineLo:
	dc.w	$72e8,$120f
	dc.w	$fffe,$0100
	dc.w	$3200,$1a0f
	dc.w	$fffe,$0100
	dc.w	$200,$0110
	dc.w	BLTDDAT,$0112
	dc.w	BLTDDAT,$0114
	dc.w	BLTDDAT,$0116
	dc.w	BLTDDAT,$2e0f
	dc.w	$fffe,$009c
	dc.w	$8010,$340f
	dc.w	$fffe,$0180
	dc.w	BLTDDAT,$ffff
	dc.w	$fffe

*----------------------------------------------------------------------------
* The two lists for the picture: 48 * 4 lines with 51 instructions each.
*----------------------------------------------------------------------------
CL_List1:
line	set	$47
	rept	48
border	set	$524
	ifgt	line-$a6
border	set	$245
	endc
	dc.w	(line&$ff)<<8|$df,$fffe	; first line of 4: 24 stripes
	dc.w	COLOR01,$fff,COLOR02,$fff,COLOR03,$fff,COLOR04,$fff
	dc.w	$1fe,border			; COLOR00 in the middle line
	dc.w	COLOR05,$fff,COLOR06,$fff,COLOR07,$fff,COLOR08,$fff
	dc.w	COLOR09,$fff,COLOR10,$fff,COLOR11,$fff,COLOR12,$fff
	dc.w	COLOR13,$fff,COLOR14,$fff,COLOR15,$fff
	dc.w	COLOR17,$fff,COLOR18,$fff,COLOR19,$fff
	dc.w	COLOR21,$fff,COLOR22,$fff,COLOR23,$fff
	dc.w	COLOR25,$fff,COLOR26,$fff,COLOR27,$fff
	dcb.l	24,COLOR00<<16|$fff	; and 24 times COLOR00
	dc.w	COLOR00,border
line	set	line+1
	rept	3
	dc.w	(line&$ff)<<8|$df,$fffe	; the other three
	dc.w	DMACON,$0020		; no sprite DMA: they stay as they are
	dcb.l	24,$1fe<<16		; only to keep the time
	dcb.l	24,COLOR00<<16|$fff
	dc.w	COLOR00,border
line	set	line+1
	endr
	endr
	dc.w	COP2LC,CL_ZoomEnd>>16,COP2LC+2,CL_ZoomEnd&$ffff
	dc.w	COPJMP2,$0000
CL_List2:
line	set	$47
	rept	48
border	set	$524
	ifgt	line-$a6
border	set	$245
	endc
	dc.w	(line&$ff)<<8|$df,$fffe	; first line of 4: 24 stripes
	dc.w	COLOR01,$fff,COLOR02,$fff,COLOR03,$fff,COLOR04,$fff
	dc.w	$1fe,border			; COLOR00 in the middle line
	dc.w	COLOR05,$fff,COLOR06,$fff,COLOR07,$fff,COLOR08,$fff
	dc.w	COLOR09,$fff,COLOR10,$fff,COLOR11,$fff,COLOR12,$fff
	dc.w	COLOR13,$fff,COLOR14,$fff,COLOR15,$fff
	dc.w	COLOR17,$fff,COLOR18,$fff,COLOR19,$fff
	dc.w	COLOR21,$fff,COLOR22,$fff,COLOR23,$fff
	dc.w	COLOR25,$fff,COLOR26,$fff,COLOR27,$fff
	dcb.l	24,COLOR00<<16|$fff	; and 24 times COLOR00
	dc.w	COLOR00,border
line	set	line+1
	rept	3
	dc.w	(line&$ff)<<8|$df,$fffe	; the other three
	dc.w	DMACON,$0020		; no sprite DMA: they stay as they are
	dcb.l	24,$1fe<<16		; only to keep the time
	dcb.l	24,COLOR00<<16|$fff
	dc.w	COLOR00,border
line	set	line+1
	endr
	endr
	dc.w	COP2LC,CL_ZoomEnd>>16,COP2LC+2,CL_ZoomEnd&$ffff
	dc.w	COPJMP2,$0000
TextBuffers:					; two buffers, 26 bytes per line, 2 planes
	ds.w	416
ScrollFont:					; 50 characters, 8 * 16 pixels
	incbin	"data/zoom_font.bin"		; 800 bytes
ShineGfx:					; colours of the letters
	incbin	"data/zoom_shine.bin"		; 1664 bytes
NoSprite:
	dc.l	0

*----------------------------------------------------------------------------
* One line with the stripes, see above: 4 pixels of COLOR01, 4 of COLOR00, COLOR02...
*----------------------------------------------------------------------------
Stripes:
	dc.w	$f000,$f000,$f000,$f000,$f000,$f000,$f000,$f000
	dc.w	$00f0,$f000,$00f0,$f000,$00f0,$f000,$00f0,$f000
	dc.w	$0000,$00f0,$f0f0,$f000,$0000,$00f0,$f0f0,$f000
	dc.w	$0000,$0000,$0000,$00f0,$f0f0,$f0f0,$f0f0,$f000

*----------------------------------------------------------------------------
* The sprites with the last 9 stripes.
*----------------------------------------------------------------------------
StripeSprites:
	dc.w	$489c,$0802,$f000,$00f0,$f000,$00f0
	dc.w	$f000,$00f0,$f000,$00f0,$0000,$0000
StripeSprite2:
	dc.w	$48a4,$0802,$f000,$f000,$f000,$f000
	dc.w	$f000,$f000,$f000,$f000,$0000,$0000
StripeSprite3:
	dc.w	$48a8,$0802,$f000,$00f0,$f000,$00f0
	dc.w	$f000,$00f0,$f000,$00f0,$0000,$0000
StripeSprite4:
	dc.w	$48b0,$0802,$f000,$f000,$f000,$f000
	dc.w	$f000,$f000,$f000,$f000,$0000,$0000
StripeSprite5:
	dc.w	$48b4,$0802,$f000,$00f0,$f000,$00f0
	dc.w	$f000,$00f0,$f000,$00f0,$0000,$0000
StripeSprite6:
	dc.w	$48bc,$0802,$f000,$f000,$f000,$f000
	dc.w	$f000,$f000,$f000,$f000,$0000,$0000
FrameSprite1:					; the right side of the frame
	dc.w	$47c0,$0902
	dc.w	$8000,$7800
	dc.w	$8000,$7800
	dc.w	$8000,$7800
	dc.w	$f800,$7800
	dc.w	$f800,$7800
	dc.w	$0000,$0000
FrameSprite2:
	dc.w	$485f,$0803
	dc.w	$8000,$0000
	dc.w	$8000,$0000
	dc.w	$8000,$0000
	dc.w	$8000,$0000
	dc.w	$0000,$0000

*----------------------------------------------------------------------------
* Make the textures in 8 brightnesses, 256 KB, in the extra memory.
*----------------------------------------------------------------------------
MakeTextures:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	PictureColours,a0
	lea	Palette64,a1
	lea	PaletteHalf,a2
	move.w	#31,d7
.halfbright
	move.w	(a0)+,d0
	move.w	d0,(a1)+			; COLOR00-31, and the
	andi.w	#$eee,d0			; half brightness colours 32-63
	lsr.w	#1,d0
	move.w	d0,(a2)+
	dbf	d7,.halfbright
	lea	Palette64,a0
	lea	PaletteFade,a1
	jsr	MakePaletteFade			; 8 palettes of 64 colours
	move.l	ExtMem,a0
	lea	$100(a0),a0			; (the texture is stored backwards)
	lea	PaletteFade,a1
	moveq	#7,d7
.texture
	lea	PictureChunky,a2
	bsr.s	MakeTexture
	lea	$80(a1),a1			; next palette
	dbf	d7,.texture
	movem.l	(sp)+,d0-d7/a0-a6
	rts

*----------------------------------------------------------------------------
* One of them: colour number * 2 -> colour.
*----------------------------------------------------------------------------
MakeTexture:
	move.w	d7,-(sp)
	moveq	#0,d0
	move.w	#127,d7
.line
	moveq	#15,d6
.pixel
	rept	8
	move.b	(a2)+,d0
	move.w	0(a1,d0.w),d1
	move.w	d1,-(a0)
	endr
	dbf	d6,.pixel
	lea	$200(a0),a0			; next line: + 256
	dbf	d7,.line
	move.w	(sp)+,d7
	rts
Palette64:					; 64 colours of the picture
	ds.w	32
PaletteHalf:
	ds.w	32
PaletteFade:					; 8 times 64 colours
	ds.w	512
PictureColours:
	dc.w	$0254
PictureColour1:
	dc.w	$0fff,$0ffe,$0fed,$0fec,$0feb,$0fda,$0fd9,$0fc8
	dc.w	$0ea7,$0e96,$0e85,$0d74,$0d63,$0c52,$0b32,$0a32
	dc.w	$0922,$0721,$0158,$0047,$0036,$0025,$0100,$0394
	dc.w	$0374,$0254,$0041,$0133,$0132,$0012,$0002
PictureGfx:					; 128 * 128 pixels, 6 planes
	incbin	"data/zoom_picture.bin"		; 12288 bytes
PictureChunky:					; the same: one byte per pixel, colour * 2
	incbin	"data/zoom_chunky.bin"		; 16384 bytes

*----------------------------------------------------------------------------
* Fade 64 colours from black, 8 steps.   a0 = colours, a1 = destination
*----------------------------------------------------------------------------
MakePaletteFade:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	FadeTable(pc),a2
	moveq	#63,d7
.colour
	move.w	(a0),d0				; red
	andi.w	#$f00,d0
	lsr.w	#8,d0
	muls.w	#16,d0
	lea	0(a2,d0.w),a3
	move.l	a1,a4
	rept	7
	move.w	(a3)+,d0
	lsl.w	#8,d0
	or.w	d0,(a4)
	lea	$80(a4),a4
	endr
	move.w	(a3)+,d0
	lsl.w	#8,d0
	or.w	d0,(a4)
	move.w	(a0),d0				; green
	andi.w	#$f0,d0
	lsr.w	#4,d0
	muls.w	#16,d0
	lea	0(a2,d0.w),a3
	move.l	a1,a4
	rept	7
	move.w	(a3)+,d0
	lsl.w	#4,d0
	or.w	d0,(a4)
	lea	$80(a4),a4
	endr
	move.w	(a3)+,d0
	lsl.w	#4,d0
	or.w	d0,(a4)
	move.w	(a0),d0				; blue
	andi.w	#$f,d0
	muls.w	#16,d0
	lea	0(a2,d0.w),a3
	move.l	a1,a4
	rept	8
	move.w	(a3)+,d0
	or.w	d0,(a4)
	lea	$80(a4),a4
	endr
	addq.l	#2,a0
	addq.l	#2,a1
	dbf	d7,.colour
	movem.l	(sp)+,d0-d7/a0-a6
	rts
FadeTable:					; 16 brightnesses, 8 steps
	dc.w	$000d,$000b,$0009,$0007,$0006,$0004,$0002,$0000
	dc.w	$000d,$000b,$000a,$0008,$0006,$0005,$0003,$0001
	dc.w	$000d,$000c,$000a,$0008,$0007,$0005,$0004,$0002
	dc.w	$000d,$000c,$000a,$0009,$0008,$0006,$0005,$0003
	dc.w	$000e,$000c,$000b,$0009,$0008,$0007,$0005,$0004
	dc.w	$000e,$000c,$000b,$000a,$0009,$0008,$0006,$0005
	dc.w	$000e,$000d,$000c,$000a,$0009,$0008,$0007,$0006
	dc.w	$000e,$000d,$000c,$000b,$000a,$0009,$0008,$0007
	dc.w	$000e,$000d,$000c,$000b,$000b,$000a,$0009,$0008
	dc.w	$000e,$000d,$000d,$000c,$000b,$000a,$000a,$0009
	dc.w	$000e,$000e,$000d,$000c,$000c,$000b,$000b,$000a
	dc.w	$000e,$000e,$000d,$000d,$000c,$000c,$000b,$000b
	dc.w	$000f,$000e,$000e,$000d,$000d,$000d,$000c,$000c
	dc.w	$000f,$000e,$000e,$000e,$000e,$000d,$000d,$000d
	dc.w	$000f,$000f,$000f,$000e,$000e,$000e,$000e,$000e
	dc.w	$000f,$000f,$000f,$000f,$000f,$000f,$000f,$000f
