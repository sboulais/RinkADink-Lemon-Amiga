*----------------------------------------------------------------------------
* text.s - The small text, while the rotozoomer is unpacked
*----------------------------------------------------------------------------

	include	"hardware.i"

EXTMEM_ZOOM	equ	$30000		; packed rotozoomer

	org	$70000


*----------------------------------------------------------------------------
* Eleven lines of text fade in, and a green curtain with a wavy edge is drawn over the
* screen.  Meanwhile the next part is unpacked to $3c000: that is what this small part is for,
* and why it lives at $70000.
*
* HOW: the curtain is one plane, but there is no drawing.  The picture is a big triangle, 352
* lines with an edge that goes one pixel further to the left from line to line.  The
* copper sets BPL2PTL anew in every display line, and the line of the triangle that it
* selects is the horizontal position of the edge.  So a curtain with a wave of three sines
* costs 279 additions per frame, and it runs in the vertical blank interrupt, behind the
* depacker.
*----------------------------------------------------------------------------
TextPart:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	d0,ExtMem			; where to find everything
	move.l	d1,FrameRoutine
	move.l	d2,FramePtr
	move.l	d3,UnpackPtr
	move.l	d4,DiskPtr
	bsr.w	ShowText			; text
	bsr.w	WaitVBL
	move.l	#CL_Curtain,COP1LC(a6)		; list with the curtain
	move.w	d0,COPJMP1(a6)
	move.l	#TextInt,VEC_LEVEL3.w		; our own interrupt routine
	bsr.w	ShowCurtain			; curtain, unpack the next part
	bsr.w	WaitVBL
	move.l	FrameRoutine(pc),VEC_LEVEL3.w	; the old one again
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

*----------------------------------------------------------------------------
* Every frame: first the curtain, then the normal interrupt of the main program (music and
* frame counter).  It is entered behind its MOVEM, as the registers are saved already.
*----------------------------------------------------------------------------
TextInt:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	CUSTOM,a6
	jsr	MoveCurtain			; move the curtain
	move.l	FrameRoutine(pc),a6		; + 4: skip the MOVEM
	addq.l	#4,a6
	jmp	(a6)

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
* Print the text, and let it fade in.
*----------------------------------------------------------------------------
ShowText:
	bsr.s	WaitVBL
	move.l	#CL_Text,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.l	FramePtr(pc),a0
	clr.l	(a0)
	jsr	PrintText			; all the lines at once
.wait
	cmpi.l	#3,(a0)
	blt.s	.wait
.fade
	bsr.s	WaitVBL
	bsr.w	FadeText
	tst.w	TextReady			; all the lines ready?
	bpl.s	.fade
	rts

*----------------------------------------------------------------------------
* The curtain comes, and stays at the left while the next part is unpacked.
*----------------------------------------------------------------------------
ShowCurtain:
	moveq	#50,d7
.wait
	bsr.w	WaitVBL
	dbf	d7,.wait
	bsr.s	WaitVBL
	move.b	#1,CurtainState			; come in
.comes
	cmpi.b	#1,CurtainFlag
	bne.s	.comes
	bsr.w	WaitVBL
	move.l	FramePtr,a2
	clr.l	(a2)
	moveq	#0,d0
	move.l	#EXTMEM_ZOOM,a0			; rotozoomer: from the extra memory
	add.l	ExtMem,a0
	lea	$3c000,a1			; to its place
	move.l	UnpackPtr,a2
	jsr	(a2)
	move.l	FramePtr,a2
.unpacked
	cmpi.l	#175,(a2)
	blt.s	.unpacked
	beq.s	.intime				; in time
.toolate
	clr.w	CUSTOM+COLOR00			; black flash: too slow
	btst.b	#6,CIAAPRA			; left mouse button pressed?
	bne.s	.toolate
.intime
	bsr.w	WaitVBL
	move.w	#$254,CL_Behind1		; the text gets the colour of
	move.w	#$254,CL_Behind2		; the curtain
	move.w	#$254,CL_Behind3
	move.b	#3,CurtainState			; and close it
.goes
	cmpi.b	#$ff,CurtainFlag
	bne.s	.goes
	rts

*----------------------------------------------------------------------------
* One frame of the curtain.
*----------------------------------------------------------------------------
MoveCurtain:
	movem.l	d0-d7/a0-a6,-(sp)
	cmpi.b	#0,CurtainState			; nothing to do yet
	beq.w	.done
	cmpi.b	#$ff,CurtainFlag		; or not any more
	beq.w	.done
	cmpi.b	#1,CurtainState
	bne.s	.notin
	addi.w	#44,CurtainPos			; one pixel per frame
	cmpi.w	#$6e0,CurtainPos		; until 40 pixels are covered
	blt.s	.move
	move.b	#2,CurtainState
	move.b	#1,CurtainFlag
	bra.s	.move
.notin
	cmpi.b	#2,CurtainState
	beq.s	.move
	cmpi.b	#3,CurtainState
	bne.s	.notin
	addi.w	#88,CurtainPos			; closing: two pixels per frame
	cmpi.w	#$3c80,CurtainPos
	ble.s	.move
	move.w	#$3c80,CurtainPos		; closed
	move.b	#$ff,CurtainFlag
.move
	movem.w	CurtainPhases(pc),d1-d3
	addi.w	#16,d1				; phases of the three waves
	addi.w	#-12,d2
	addi.w	#4,d3
	movem.w	d1-d3,CurtainPhases
	move.w	CurtainPos(pc),d0		; + position
	move.w	#$3fe,d4
	move.w	#$3c80,d6			; last line of the triangle
	lea	CurtainWave(pc),a0
	lea	CL_Lines1(pc),a1
	move.w	#227,d7				; lines 28 to 255
	bsr.s	CurtainLines
	lea	CL_Lines2(pc),a1		; lines 256 to 301, behind the WAIT
	move.w	#45,d7
	bsr.s	CurtainLines
	lea	CL_Lines3(pc),a1		; and the last ones
	move.w	#4,d7
	bsr.s	CurtainLines
.done
	movem.l	(sp)+,d0-d7/a0-a6
	rts

*----------------------------------------------------------------------------
* The low words of the pointer for d7+1 lines, 8 bytes apart.
*----------------------------------------------------------------------------
CurtainLines:
	and.w	d4,d1
	and.w	d4,d2
	and.w	d4,d3
	move.w	0(a0,d1.w),d5			; three sines
	add.w	0(a0,d2.w),d5
	add.w	0(a0,d3.w),d5
	add.w	d0,d5
	bpl.s	.notleft			; not beyond the left
	moveq	#0,d5
.notleft
	cmp.w	d6,d5
	ble.s	.notright			; or the right side
	move.w	d6,d5
.notright
	addi.w	#$134e,d5			; address of that line
	move.w	d5,(a1)
	addq.l	#8,a1
	addq.w	#2,d1				; next line, next phases
	addq.w	#4,d2
	addq.w	#6,d3
	dbf	d7,CurtainLines
	rts
CurtainPos:					; line of the triangle * 44
	dc.w	$ea00
CurtainPhases:
	ds.w	3
CurtainState:					; 0 none, 1 comes, 2 stays, 3 closes
	ds.b	1
CurtainFlag:					; 1 it is there, -1 closed
	ds.b	1
CurtainWave:					; 512 steps, multiples of 44
	dc.w	$039c,$039c,$03c8,$03c8,$03c8,$03c8,$03f4,$03f4
	dc.w	$03f4,$03f4,$0420,$0420,$0420,$0420,$044c,$044c
	dc.w	$044c,$044c,$0478,$0478,$0478,$0478,$04a4,$04a4
	dc.w	$04a4,$04a4,$04d0,$04d0,$04d0,$04d0,$04fc,$04fc
	dc.w	$04fc,$04fc,$0528,$0528,$0528,$0528,$0554,$0554
	dc.w	$0554,$0554,$0580,$0580,$0580,$0580,$05ac,$05ac
	dc.w	$05ac,$05ac,$05ac,$05d8,$05d8,$05d8,$05d8,$05d8
	dc.w	$0604,$0604,$0604,$0604,$0604,$0630,$0630,$0630
	dc.w	$0630,$0630,$065c,$065c,$065c,$065c,$065c,$065c
	dc.w	$0688,$0688,$0688,$0688,$0688,$0688,$06b4,$06b4
	dc.w	$06b4,$06b4,$06b4,$06b4,$06b4,$06e0,$06e0,$06e0
	dc.w	$06e0,$06e0,$06e0,$06e0,$06e0,$070c,$070c,$070c
	dc.w	$070c,$070c,$070c,$070c,$070c,$070c,$070c,$070c
	dc.w	$0738,$0738,$0738,$0738,$0738,$0738,$0738,$0738
	dc.w	$0738,$0738,$0738,$0738,$0738,$0738,$0738,$0738
	dc.w	$0738,$0738,$0738,$0738,$0738,$0738,$0738,$0738
	dc.w	$0738,$0738,$0738,$0738,$0738,$0738,$0738,$0738
	dc.w	$0738,$0738,$0738,$0738,$0738,$0738,$0738,$0738
	dc.w	$0738,$0738,$0738,$0738,$0738,$0738,$0738,$0738
	dc.w	$0738,$070c,$070c,$070c,$070c,$070c,$070c,$070c
	dc.w	$070c,$070c,$070c,$070c,$06e0,$06e0,$06e0,$06e0
	dc.w	$06e0,$06e0,$06e0,$06e0,$06b4,$06b4,$06b4,$06b4
	dc.w	$06b4,$06b4,$06b4,$0688,$0688,$0688,$0688,$0688
	dc.w	$0688,$065c,$065c,$065c,$065c,$065c,$065c,$0630
	dc.w	$0630,$0630,$0630,$0630,$0604,$0604,$0604,$0604
	dc.w	$0604,$05d8,$05d8,$05d8,$05d8,$05d8,$05ac,$05ac
	dc.w	$05ac,$05ac,$05ac,$0580,$0580,$0580,$0580,$0554
	dc.w	$0554,$0554,$0554,$0528,$0528,$0528,$0528,$04fc
	dc.w	$04fc,$04fc,$04fc,$04d0,$04d0,$04d0,$04d0,$04a4
	dc.w	$04a4,$04a4,$04a4,$0478,$0478,$0478,$0478,$044c
	dc.w	$044c,$044c,$044c,$0420,$0420,$0420,$0420,$03f4
	dc.w	$03f4,$03f4,$03f4,$03c8,$03c8,$03c8,$03c8,$039c
	dc.w	$039c,$039c,$0370,$0370,$0370,$0370,$0344,$0344
	dc.w	$0344,$0344,$0318,$0318,$0318,$0318,$02ec,$02ec
	dc.w	$02ec,$02ec,$02c0,$02c0,$02c0,$02c0,$0294,$0294
	dc.w	$0294,$0294,$0268,$0268,$0268,$0268,$023c,$023c
	dc.w	$023c,$023c,$0210,$0210,$0210,$0210,$01e4,$01e4
	dc.w	$01e4,$01e4,$01b8,$01b8,$01b8,$01b8,$018c,$018c
	dc.w	$018c,$018c,$018c,$0160,$0160,$0160,$0160,$0160
	dc.w	$0134,$0134,$0134,$0134,$0134,$0108,$0108,$0108
	dc.w	$0108,$0108,$00dc,$00dc,$00dc,$00dc,$00dc,$00dc
	dc.w	$00b0,$00b0,$00b0,$00b0,$00b0,$00b0,$0084,$0084
	dc.w	$0084,$0084,$0084,$0084,$0084,$0058,$0058,$0058
	dc.w	$0058,$0058,$0058,$0058,$0058,$002c,$002c,$002c
	dc.w	$002c,$002c,$002c,$002c,$002c,$002c,$002c,$002c
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	dc.w	$0000,$002c,$002c,$002c,$002c,$002c,$002c,$002c
	dc.w	$002c,$002c,$002c,$002c,$0058,$0058,$0058,$0058
	dc.w	$0058,$0058,$0058,$0058,$0084,$0084,$0084,$0084
	dc.w	$0084,$0084,$0084,$00b0,$00b0,$00b0,$00b0,$00b0
	dc.w	$00b0,$00dc,$00dc,$00dc,$00dc,$00dc,$00dc,$0108
	dc.w	$0108,$0108,$0108,$0108,$0134,$0134,$0134,$0134
	dc.w	$0134,$0160,$0160,$0160,$0160,$0160,$018c,$018c
	dc.w	$018c,$018c,$018c,$01b8,$01b8,$01b8,$01b8,$01e4
	dc.w	$01e4,$01e4,$01e4,$0210,$0210,$0210,$0210,$023c
	dc.w	$023c,$023c,$023c,$0268,$0268,$0268,$0268,$0294
	dc.w	$0294,$0294,$0294,$02c0,$02c0,$02c0,$02c0,$02ec
	dc.w	$02ec,$02ec,$02ec,$0318,$0318,$0318,$0318,$0344
	dc.w	$0344,$0344,$0344,$0370,$0370,$0370,$0370,$039c

*----------------------------------------------------------------------------
* Print all the lines.  The first byte of a line is its x position, $fe ends a line and $ff
* the text.  The characters are ORed onto the screen, both planes in one go.
*----------------------------------------------------------------------------
PrintText:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	Screen+2816(pc),a0		; screen
	lea	CharGfx(pc),a1			; characters
	lea	TheText(pc),a2
	move.w	#0,BLTCON1(a6)
	move.w	#$28,BLTBMOD(a6)
	move.l	#$ffff0000,BLTAFWM(a6)		; mask the second word
	move.l	#$580028,BLTAMOD(a6)		; 92 bytes per line of characters
.line
	cmpi.b	#$ff,(a2)
	beq.s	.done
	moveq	#0,d0
	move.b	(a2)+,d0			; x position
.char
	lea	CharSet(pc),a5
	moveq	#0,d1
	move.b	(a2)+,d2			; look for the character
.search
	cmp.b	(a5)+,d2
	beq.s	.found
	addq.w	#2,d1
	bra.s	.search
.found
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.found
	lea	0(a1,d1.w),a3			; its picture
	move.l	a3,BLTAPT(a6)
	move.l	d0,d3
	moveq	#15,d4
	and.w	d3,d4
	add.w	d4,d4				; shift: x & 15
	move.w	PrintShifts(pc,d4.w),BLTCON0(a6)
	lsr.w	#4,d3
	add.w	d3,d3
	lea	0(a0,d3.w),a3
	move.l	a3,BLTBPT(a6)
	move.l	a3,BLTDPT(a6)
	move.w	#$802,BLTSIZE(a6)		; 16 lines, 2 planes, 2 words
	add.w	CharWidths(pc,d1.w),d0		; proportional
	cmpi.b	#$fe,(a2)			; end of the line?
	bne.s	.char
	addq.l	#1,a2
	lea	$6e0(a0),a0			; 20 lines further down
	bra.s	.line
.done
	movem.l	(sp)+,d0-d7/a0-a6
	rts
PrintShifts:					; BLTCON0: D = A or B
	dc.w	$0dfc,$1dfc,$2dfc,$3dfc,$4dfc,$5dfc,$6dfc,$7dfc
	dc.w	$8dfc,$9dfc,$adfc,$bdfc,$cdfc,$ddfc,$edfc,$fdfc
CharWidths:
	dc.w	$0008,$000a,$000b,$0009,$000a,$000a,$000a,$000a
	dc.w	$000a,$0004,$0008,$000a,$000a,$000a,$000a,$000a
	dc.w	$000a,$000a,$000a,$000a,$000a,$000a,$000a,$000a
	dc.w	$000a,$000a,$000a,$000a,$000a,$000a,$000a,$000a
	dc.w	$000a,$000a,$000a,$000a,$000a,$0006,$0009,$000a
	dc.w	$0006,$0006,$0003,$0006,$000a,$0006,$0000,$0000
	dc.w	$0000,$0000
CharSet:
	dc.b	" ABCDEFGHIJKLMNOPQRSTUVWXYZ1234567890.!?[]:,*'",$ff,0

*----------------------------------------------------------------------------
* Fade in all the lines, one after the other.  Every two frames each of them is one
* step further; it begins at 16.
*----------------------------------------------------------------------------
FadeText:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	LineSteps(pc),a0		; steps of the lines
	lea	CL_LineColours(pc),a1		; colours in the copper list
	lea	TextFade(pc),a2
	moveq	#10,d7
.line
	move.w	(a0)+,d0
	subi.w	#16,d0
	bmi.s	.next				; not started yet
	cmpi.w	#14,d0
	ble.s	.set
	moveq	#14,d0				; all of it done
.set
	muls.w	#6,d0				; 3 colours
	move.w	0(a2,d0.w),(a1)
	move.w	2(a2,d0.w),4(a1)
	move.w	4(a2,d0.w),8(a1)
.next
	lea	$10(a1),a1
	dbf	d7,.line
	subq.w	#1,StepDelay
	bne.s	.done				; next step?
	move.w	#2,StepDelay
	lea	LineSteps(pc),a0
	move.l	a0,a1
	moveq	#10,d7
.step
	addq.w	#1,(a0)+
	dbf	d7,.step
	cmpi.w	#48,(a1)			; the first line was the last one
	bne.s	.done
	move.w	#-1,TextReady
.done
	movem.l	(sp)+,d0-d7/a0-a6
	rts
LineSteps:
	dc.w	$000b,$000a,$0009,$0008,$0007,$0006,$0005,$0004,$0003,$0002,$0001
StepDelay:
	dc.w	$0001
TextReady:
	dc.w	0
TextFade:					; 15 steps from the background to white
	dc.w	$0432,$0432,$0432
	dc.w	$0543,$0432,$0432
	dc.w	$0654,$0543,$0432
	dc.w	$0765,$0654,$0543
	dc.w	$0876,$0654,$0543
	dc.w	$0987,$0765,$0654
	dc.w	$0a98,$0876,$0654
	dc.w	$0ba9,$0987,$0765
	dc.w	$0cba,$0987,$0765
	dc.w	$0dcb,$0a98,$0876
	dc.w	$0edc,$0ba9,$0876
	dc.w	$0fed,$0cba,$0987
	dc.w	$0edc,$0ba9,$0876
	dc.w	$0dcb,$0a98,$0765
	dc.w	$0cba,$0987,$0654

*----------------------------------------------------------------------------
* The list with the curtain, three planes.
*----------------------------------------------------------------------------
CL_Curtain:
	dc.w	DIWSTRT,$1c61
	dc.w	DIWSTOP,$34d1
	dc.w	DDFSTRT,$0030
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$002c
	dc.w	BPL2MOD,$ffd4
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
	dc.w	COLOR01,$0cba
	dc.w	COLOR04,$0987
	dc.w	COLOR05,$0654
	dc.w	COLOR02,$0254
	dc.w	BPL1PTH,Screen>>16,BPL1PTL,Screen&$ffff
	dc.w	BPL3PTH,(Screen+44)>>16,BPL3PTL,(Screen+44)&$ffff
	dc.w	BPL2PTH,$0007
	dc.w	$1b0f,$fffe			; wait line 27
	dc.w	COLOR03
CL_Behind1:
	dc.w	$0cba
	dc.w	COLOR06
CL_Behind2:
	dc.w	$0887
	dc.w	COLOR07
CL_Behind3:
	dc.w	$0554
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00,$0432
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	BPL2PTL

*----------------------------------------------------------------------------
* One line of the triangle for each display line.
*----------------------------------------------------------------------------
CL_Lines1:
	dc.w	$134e
line	set	$1d
	rept	227
	dc.w	line<<8|$0f,$fffe,BPL2PTL,$134e
line	set	line+1
	endr
	dc.w	$ffe1,$fffe			; line 256
	dc.w	$000f,$fffe,BPL2PTL
CL_Lines2:
	dc.w	$134e
line	set	1
	rept	45
	dc.w	line<<8|$0f,$fffe,BPL2PTL,$134e
line	set	line+1
	endr
	dc.w	INTREQ,$8010			; frame interrupt
	dc.w	$2f0f,$fffe,BPL2PTL
CL_Lines3:
	dc.w	$134e
line	set	$30
	rept	4
	dc.w	line<<8|$0f,$fffe,BPL2PTL,$134e
line	set	line+1
	endr
	dc.w	$340f,$fffe,COLOR00,$0000
	dc.w	$ffff,$fffe

*----------------------------------------------------------------------------
* Text only, two planes and three colours for each line.
*----------------------------------------------------------------------------
CL_Text:
	dc.w	$008e
	dc.w	$1c61,$0090
	dc.w	$34d1,$0092
	dc.w	$030,$0094
	dc.w	AUD3VOL,$0108
	dc.w	VHPOSW,$010a
	dc.w	VHPOSW,$0100
	dc.w	$2200,$0102
	dc.w	BLTDDAT,$0104
	dc.w	DSKLEN,$0180
	dc.w	BLTDDAT,$0120
	dc.w	$0007,$0122
	dc.w	$134a,$0124
	dc.w	$0007,$0126
	dc.w	$134a,$0128
	dc.w	$0007,$012a
	dc.w	$134a,$012c
	dc.w	$0007,$012e
	dc.w	$134a,$0130
	dc.w	$0007,$0132
	dc.w	$134a,$0134
	dc.w	$0007,$0136
	dc.w	$134a,$0138
	dc.w	$0007,$013a
	dc.w	$134a,$013c
	dc.w	$0007,$013e
	dc.w	$134a,$0182
	dc.w	$cba,$0184
	dc.w	$0987,$0186
	dc.w	$654,$00e0
	dc.w	$0007,$00e2
	dc.w	$5c52,$00e4
	dc.w	$0007,$00e6
	dc.w	$5c7e,$1c0f
	dc.w	$fffe,$0180
	dc.w	$432,$37e1
	dc.w	$fffe,$0182
CL_LineColours:
	dc.w	$432,$0184
	dc.w	$432,$0186
	dc.w	$432,$4be1
	dc.w	$fffe,$0182
	dc.w	$432,$0184
	dc.w	$432,$0186
	dc.w	$432,$5fe1
	dc.w	$fffe,$0182
	dc.w	$432,$0184
	dc.w	$432,$0186
	dc.w	$432,$73e1
	dc.w	$fffe,$0182
	dc.w	$432,$0184
	dc.w	$432,$0186
	dc.w	$432,$87e1
	dc.w	$fffe,$0182
	dc.w	$432,$0184
	dc.w	$432,$0186
	dc.w	$432,$9be1
	dc.w	$fffe,$0182
	dc.w	$432,$0184
	dc.w	$432,$0186
	dc.w	$432,$afe1
	dc.w	$fffe,$0182
	dc.w	$432,$0184
	dc.w	$432,$0186
	dc.w	$432,$c3e1
	dc.w	$fffe,$0182
	dc.w	$432,$0184
	dc.w	$432,$0186
	dc.w	$432,$d7e1
	dc.w	$fffe,$0182
	dc.w	$432,$0184
	dc.w	$432,$0186
	dc.w	$432,$ebe1
	dc.w	$fffe,$0182
	dc.w	$432,$0184
	dc.w	$432,$0186
	dc.w	$432,$ffe1
	dc.w	$fffe,$0182
	dc.w	$432,$0184
	dc.w	$432,$0186
	dc.w	$432,$2e0f
	dc.w	$fffe,$009c
	dc.w	$8010,$340f
	dc.w	$fffe,$0180
	dc.w	BLTDDAT,$ffff
	dc.w	$fffe
NoSprite:
	dc.l	0

*----------------------------------------------------------------------------
* 352 lines of 44 bytes: line n has n pixels set at the right.
*----------------------------------------------------------------------------
Triangle:
	incbin	"data/text_triangle.bin"	; 15488 bytes
	dc.w	$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff
	dc.w	$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff,$ffff
	dc.w	$ffff,$ffff,$ffff,$ffff,$ffff,$ffff
CharGfx:					; 46 characters, 16 lines, 2 planes
	incbin	"data/text_chars.bin"		; 2944 bytes
TheText:
	dc.b	$28,"THATS RIGHT, THE",$fe
	dc.b	$24,"JUICY [LEMON.] ARE",$fe
	dc.b	$14,"BACK AGAIN WITH A NEW",$fe
	dc.b	$15,"LITTLE DEMO FOR YOUR",$fe
	dc.b	$1c,"GROWING COLLECTION?",$fe
	dc.b	$19,"THIS SMALL BABY WAS",$fe
	dc.b	$29,"DELIVERED AT THE",$fe
	dc.b	$68,"***",$fe
	dc.b	$21,"[DESTINY COMMUNION] ",$fe
	dc.b	$10,"28TH.29TH AUGUST 1993",$fe
	dc.b	$14,"THE WORST PARTY EVER",$fe
	dc.b	$ff
Screen:
	ds.w	12320
