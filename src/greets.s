*----------------------------------------------------------------------------
* greets.s - The addresses, while the vectors are unpacked
*----------------------------------------------------------------------------

	include	"hardware.i"

EXTMEM_VECTORS	equ	$42000		; packed credits and vectors

	org	$60000


*----------------------------------------------------------------------------
* The addresses of the LEMON. members move in, and a hill of dots rises over the lower half
* of the screen.  Behind it the next part is unpacked, and then the drive reads the
* texture for the last part.
*
* HOW: the hill is one dot per column, set by the CPU, and the rest is done by the blitter:
* each line = line EOR line above, down the whole screen, so that everything below
* the dots is filled.  Three buffers: one is shown, one is drawn, one is cleared.
*----------------------------------------------------------------------------
Greets:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	d0,ExtMem			; where to find everything
	move.l	d1,FrameRoutine
	move.l	d2,FramePtr
	move.l	d3,UnpackPtr
	move.l	d4,DiskPtr
	bsr.w	WaitVBL
	move.l	FramePtr(pc),a5
	clr.l	(a5)
	bsr.w	PrintText			; addresses
	bsr.w	DrawHill			; fill two of the buffers
	bsr.w	DrawHill
	lea	GreetsFade(pc),a0		; flash: white -> all the colours
	lea	Colours1(pc),a1
	lea	Colours2(pc),a2
	moveq	#14,d0
	moveq	#11,d1
	bsr.w	MakeFade
.wait4
	cmpi.l	#4,(a5)
	blt.s	.wait4
	beq.s	.intime
.toolate
	clr.w	CUSTOM+COLOR00			; black flash: too slow
	btst.b	#6,CIAAPRA			; left mouse button pressed?
	bne.s	.toolate
.intime
	bsr.w	WaitVBL
	move.l	#CL_Greets,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.l	#GreetsInt,VEC_LEVEL3.w		; our own interrupt routine
	bsr.w	ShowGreets			; move in, load, unpack
	bsr.w	LeaveGreets			; white-out
	bsr.w	WaitVBL
	move.l	FrameRoutine(pc),VEC_LEVEL3.w	; the old interrupt again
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
HillOn:						; the interrupt has to draw the hill
	dc.w	0

*----------------------------------------------------------------------------
* While the depacker and the disk loader are working the hill is drawn in the interrupt.
*----------------------------------------------------------------------------
GreetsInt:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	CUSTOM,a6
	tst.w	HillOn				; or does the main program do it?
	beq.s	.nohill
	jsr	DrawHill
.nohill
	move.l	FrameRoutine(pc),a6		; music and frame counter; + 4: skip
	addq.l	#4,a6				; the MOVEM there
	jmp	(a6)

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

ShowGreets:
	moveq	#29,d7
.rise
	bsr.w	WaitVBL
	bsr.w	DrawHill
	addq.w	#2,HillHeight			; the hill gets higher
	dbf	d7,.rise
	move.l	#TextPage,d0			; start: 46 bytes to the right
.slide
	bsr.s	WaitVBL
	move.l	d0,d1
	move.w	d1,CL_Text1Lo			; plane 1
	swap	d1
	move.w	d1,CL_Text1Hi
	swap	d1
	addi.l	#88,d1				; plane 3
	move.w	d1,CL_Text2Lo
	swap	d1
	move.w	d1,CL_Text2Hi
	bsr.w	DrawHill
	addq.w	#2,HillHeight
	subi.l	#2,d0				; 16 pixels per frame
	cmpi.l	#TextPage-46,d0
	bne.s	.slide
.rise2
	bsr.w	WaitVBL
	bsr.w	DrawHill
	addq.w	#2,HillHeight
	cmpi.w	#128,HillHeight			; as high as it shall be
	bne.s	.rise2
	bsr.w	WaitVBL
	bsr.w	DrawHill
	move.w	#-1,HillOn			; from now on in the interrupt
	move.l	FramePtr,a5
	clr.l	(a5)
	moveq	#0,d0				; vectors: from the extra memory
	move.l	#EXTMEM_VECTORS,a0
	add.l	ExtMem,a0
	lea	$3c000,a1			; to their place
	move.l	UnpackPtr,a2
	jsr	(a2)
	moveq	#0,d0
	move.w	#$8000,d3			; the texture for the last part:
	move.w	#$2b6,d1			; sector 694,
	move.w	#64,d2				; 64 sectors
	move.l	#0,a0				; to the start of the extra memory
	add.l	ExtMem,a0
	move.l	DiskPtr,a1
	jsr	(a1)
	tst.l	d0
	beq.s	.loaded
	illegal					; disk error: into the exception
.loaded
	move.l	FramePtr,a5
.wait
	cmpi.l	#700,(a5)
	blt.s	.wait
	beq.s	.intime				; 700 frames since then
.toolate
	clr.w	CUSTOM+COLOR00			; black flash: too slow
	btst.b	#6,CIAAPRA			; left mouse button pressed?
	bne.s	.toolate
.intime
	clr.w	HillOn
	rts

*----------------------------------------------------------------------------
* Everything becomes white, and finally the background of the next part.
*----------------------------------------------------------------------------
LeaveGreets:
	lea	GreetsFade(pc),a0
	moveq	#13,d7
.step
	bsr.w	WaitVBL
	lea	CL_GreetsColours,a1
	moveq	#9,d0
.colour
	move.w	(a0)+,(a1)
	addq.l	#4,a1
	dbf	d0,.colour
	move.w	(a0)+,CL_GreetsBack		; the background is on its own
	addq.b	#1,CL_TextScroll+1		; BPLCON1: the text moves on slowly
	bsr.w	DrawHill
	dbf	d7,.step
	rts
Colours1:
	dc.w	$0fff,$0000,$0c04,$0245,$0cbb,$0978,$0645,$0bbc,$0789,$0456,$0524
Colours2:
	dc.w	$0fff,$0fff,$0fff,$0fff,$0fff,$0fff,$0fff,$0fff,$0fff,$0fff,$0fff
GreetsFade:					; 14 steps of 11 colours
	ds.w	154

*----------------------------------------------------------------------------
* One frame of the hill.
*----------------------------------------------------------------------------
DrawHill:
	movem.l	d0-d7/a0-a6,-(sp)
	movem.l	Hill2(pc),d0-d1			; rotate the three buffers
	move.l	Hill1(pc),Hill3
	movem.l	d0-d1,Hill1
	subi.l	#44,d0
	move.w	d0,CL_HillLo			; show the one that is ready
	swap	d0
	move.w	d0,CL_HillHi
	move.l	#$1000000,BLTCON0(a6)		; clear the oldest one
	move.w	#0,BLTDMOD(a6)
	move.l	Hill3(pc),BLTDPT(a6)
	move.w	#$2016,BLTSIZE(a6)		; 128 lines * 22 words
	move.l	Hill2(pc),a0			; meanwhile draw into the other one
	lea	$b00(a0),a0			; centre: line 64
	lea	HillSine(pc),a1
	lea	HillSine2(pc),a2
	lea	$400(a1),a3			; three waves of 512 steps
	movem.w	HillPhases(pc),d1-d3
	addi.w	#8,d1				; each with a speed of its own
	addi.w	#-4,d2
	addi.w	#10,d3
	andi.w	#$3fe,d1
	andi.w	#$3fe,d2
	andi.w	#$3fe,d3
	movem.w	d1-d3,HillPhases
	lea	0(a1,d1.w),a1
	lea	0(a2,d1.w),a2
	lea	0(a3,d1.w),a3
	move.w	HillHeight(pc),d1		; height
	moveq	#43,d7
.byte
	moveq	#7,d6
.dot
	move.w	(a1)+,d0
	add.w	(a2)+,d0
	add.w	-(a3),d0			; the third one runs backwards
	muls.w	d1,d0				; * height
	swap	d0
	muls.w	#44,d0				; * 44 bytes
	bset.b	d6,0(a0,d0.w)			; one dot
	dbf	d6,.dot
	addq.l	#1,a0
	dbf	d7,.byte
.wait
	btst.b	#6,DMACONR(a6)			; wait for the blitter
	bne.s	.wait
	move.w	#0,BLTADAT(a6)
	move.w	#0,BLTBDAT(a6)
	move.w	#0,BLTCDAT(a6)
	move.w	#0,BLTDDAT(a6)			; (this address does nothing at all)
	move.w	#0,BLTBMOD(a6)
	move.l	#0,BLTAMOD(a6)
	move.l	#$d140000,BLTCON0(a6)		; D = A eor B
	move.l	#$ffffffff,BLTAFWM(a6)
	move.l	Hill2(pc),d0
	move.l	d0,BLTBPT(a6)			; B = D = buffer
	move.l	d0,BLTDPT(a6)
	subi.l	#44,d0				; A = one line above
	move.l	d0,BLTAPT(a6)
	move.w	#$2016,BLTSIZE(a6)		; from the top to the bottom
	movem.l	(sp)+,d0-d7/a0-a6
	rts
Hill1:
	dc.l	HillScreenA+44
Hill2:
	dc.l	HillScreenB+44
Hill3:
	dc.l	HillScreenC+44
HillHeight:
	dc.w	0
HillPhases:
	dc.w	$0000,$0200,$0100
HillSine:
	dc.w	$0000,$007d,$00fb,$0178,$01f6,$0273,$02f1,$036e
	dc.w	$03eb,$0468,$04e5,$0562,$05de,$065a,$06d6,$0752
	dc.w	$07cd,$0848,$08c3,$093e,$09b8,$0a31,$0aab,$0b24
	dc.w	$0b9c,$0c14,$0c8c,$0d03,$0d79,$0def,$0e65,$0eda
	dc.w	$0f4e,$0fc2,$1035,$10a8,$111a,$118b,$11fc,$126b
	dc.w	$12db,$1349,$13b7,$1424,$1490,$14fb,$1566,$15d0
	dc.w	$1639,$16a1,$1708,$176e,$17d3,$1838,$189b,$18fe
	dc.w	$1960,$19c0,$1a20,$1a7f,$1adc,$1b39,$1b94,$1bef
	dc.w	$1c48,$1ca1,$1cf8,$1d4e,$1da3,$1df7,$1e49,$1e9b
	dc.w	$1eeb,$1f3a,$1f88,$1fd5,$2020,$206b,$20b4,$20fb
	dc.w	$2142,$2187,$21cb,$220d,$224f,$228f,$22cd,$230a
	dc.w	$2346,$2381,$23ba,$23f2,$2428,$245d,$2491,$24c3
	dc.w	$24f4,$2523,$2551,$257e,$25a9,$25d3,$25fb,$2621
	dc.w	$2647,$266a,$268d,$26ad,$26cd,$26ea,$2707,$2721
	dc.w	$273b,$2753,$2769,$277d,$2791,$27a2,$27b2,$27c1
	dc.w	$27ce,$27da,$27e4,$27ec,$27f3,$27f9,$27fc,$27ff
	dc.w	$2800,$27ff,$27fc,$27f9,$27f3,$27ec,$27e4,$27da
	dc.w	$27ce,$27c1,$27b2,$27a2,$2791,$277d,$2769,$2753
	dc.w	$273b,$2721,$2707,$26ea,$26cd,$26ad,$268d,$266a
	dc.w	$2647,$2621,$25fb,$25d3,$25a9,$257e,$2551,$2523
	dc.w	$24f4,$24c3,$2491,$245d,$2428,$23f2,$23ba,$2381
	dc.w	$2346,$230a,$22cd,$228f,$224f,$220d,$21cb,$2187
	dc.w	$2142,$20fb,$20b4,$206b,$2020,$1fd5,$1f88,$1f3a
	dc.w	$1eeb,$1e9b,$1e49,$1df7,$1da3,$1d4e,$1cf8,$1ca1
	dc.w	$1c48,$1bef,$1b94,$1b39,$1adc,$1a7f,$1a20,$19c0
	dc.w	$1960,$18fe,$189b,$1838,$17d3,$176e,$1708,$16a1
	dc.w	$1639,$15d0,$1566,$14fb,$1490,$1424,$13b7,$1349
	dc.w	$12db,$126b,$11fc,$118b,$111a,$10a8,$1035,$0fc2
	dc.w	$0f4e,$0eda,$0e65,$0def,$0d79,$0d03,$0c8c,$0c14
	dc.w	$0b9c,$0b24,$0aab,$0a31,$09b8,$093e,$08c3,$0848
	dc.w	$07cd,$0752,$06d6,$065a,$05de,$0562,$04e5,$0468
	dc.w	$03eb,$036e,$02f1,$0273,$01f6,$0178,$00fb,$007d
	dc.w	$0000,$ff82,$ff04,$fe87,$fe09,$fd8c,$fd0e,$fc91
	dc.w	$fc14,$fb97,$fb1a,$fa9d,$fa21,$f9a5,$f929,$f8ad
	dc.w	$f832,$f7b7,$f73c,$f6c1,$f647,$f5ce,$f554,$f4db
	dc.w	$f463,$f3eb,$f373,$f2fc,$f286,$f210,$f19a,$f125
	dc.w	$f0b1,$f03d,$efca,$ef57,$eee5,$ee74,$ee03,$ed94
	dc.w	$ed24,$ecb6,$ec48,$ebdb,$eb6f,$eb04,$ea99,$ea2f
	dc.w	$e9c6,$e95e,$e8f7,$e891,$e82c,$e7c7,$e764,$e701
	dc.w	$e69f,$e63f,$e5df,$e580,$e523,$e4c6,$e46b,$e410
	dc.w	$e3b7,$e35e,$e307,$e2b1,$e25c,$e208,$e1b6,$e164
	dc.w	$e114,$e0c5,$e077,$e02a,$dfdf,$df94,$df4b,$df04
	dc.w	$debd,$de78,$de34,$ddf2,$ddb0,$dd70,$dd32,$dcf5
	dc.w	$dcb9,$dc7e,$dc45,$dc0d,$dbd7,$dba2,$db6e,$db3c
	dc.w	$db0b,$dadc,$daae,$da81,$da56,$da2c,$da04,$d9de
	dc.w	$d9b8,$d995,$d972,$d952,$d932,$d915,$d8f8,$d8de
	dc.w	$d8c4,$d8ac,$d896,$d882,$d86e,$d85d,$d84d,$d83e
	dc.w	$d831,$d825,$d81b,$d813,$d80c,$d806,$d803,$d800
	dc.w	$d800,$d800,$d803,$d806,$d80c,$d813,$d81b,$d825
	dc.w	$d831,$d83e,$d84d,$d85d,$d86e,$d882,$d896,$d8ac
	dc.w	$d8c4,$d8de,$d8f8,$d915,$d932,$d952,$d972,$d995
	dc.w	$d9b8,$d9de,$da04,$da2c,$da56,$da81,$daae,$dadc
	dc.w	$db0b,$db3c,$db6e,$dba2,$dbd7,$dc0d,$dc45,$dc7e
	dc.w	$dcb9,$dcf5,$dd32,$dd70,$ddb0,$ddf2,$de34,$de78
	dc.w	$debd,$df04,$df4b,$df94,$dfdf,$e02a,$e077,$e0c5
	dc.w	$e114,$e164,$e1b6,$e208,$e25c,$e2b1,$e307,$e35e
	dc.w	$e3b7,$e410,$e46b,$e4c6,$e523,$e580,$e5df,$e63f
	dc.w	$e69f,$e701,$e764,$e7c7,$e82c,$e891,$e8f7,$e95e
	dc.w	$e9c6,$ea2f,$ea99,$eb04,$eb6f,$ebdb,$ec48,$ecb6
	dc.w	$ed24,$ed94,$ee03,$ee74,$eee5,$ef57,$efca,$f03d
	dc.w	$f0b1,$f125,$f19a,$f210,$f286,$f2fc,$f373,$f3eb
	dc.w	$f463,$f4db,$f554,$f5ce,$f647,$f6c1,$f73c,$f7b7
	dc.w	$f832,$f8ad,$f929,$f9a5,$fa21,$fa9d,$fb1a,$fb97
	dc.w	$fc14,$fc91,$fd0e,$fd8c,$fe09,$fe87,$ff04,$ff82
	dc.w	$0000,$007d,$00fb,$0178,$01f6,$0273,$02f1,$036e
	dc.w	$03eb,$0468,$04e5,$0562,$05de,$065a,$06d6,$0752
	dc.w	$07cd,$0848,$08c3,$093e,$09b8,$0a31,$0aab,$0b24
	dc.w	$0b9c,$0c14,$0c8c,$0d03,$0d79,$0def,$0e65,$0eda
	dc.w	$0f4e,$0fc2,$1035,$10a8,$111a,$118b,$11fc,$126b
	dc.w	$12db,$1349,$13b7,$1424,$1490,$14fb,$1566,$15d0
	dc.w	$1639,$16a1,$1708,$176e,$17d3,$1838,$189b,$18fe
	dc.w	$1960,$19c0,$1a20,$1a7f,$1adc,$1b39,$1b94,$1bef
	dc.w	$1c48,$1ca1,$1cf8,$1d4e,$1da3,$1df7,$1e49,$1e9b
	dc.w	$1eeb,$1f3a,$1f88,$1fd5,$2020,$206b,$20b4,$20fb
	dc.w	$2142,$2187,$21cb,$220d,$224f,$228f,$22cd,$230a
	dc.w	$2346,$2381,$23ba,$23f2,$2428,$245d,$2491,$24c3
	dc.w	$24f4,$2523,$2551,$257e,$25a9,$25d3,$25fb,$2621
	dc.w	$2647,$266a,$268d,$26ad,$26cd,$26ea,$2707,$2721
	dc.w	$273b,$2753,$2769,$277d,$2791,$27a2,$27b2,$27c1
	dc.w	$27ce,$27da,$27e4,$27ec,$27f3,$27f9,$27fc,$27ff
	dc.w	$2800,$27ff,$27fc,$27f9,$27f3,$27ec,$27e4,$27da
	dc.w	$27ce,$27c1,$27b2,$27a2,$2791,$277d,$2769,$2753
	dc.w	$273b,$2721,$2707,$26ea,$26cd,$26ad,$268d,$266a
	dc.w	$2647,$2621,$25fb,$25d3,$25a9,$257e,$2551,$2523
	dc.w	$24f4,$24c3,$2491,$245d,$2428,$23f2,$23ba,$2381
	dc.w	$2346,$230a,$22cd,$228f,$224f,$220d,$21cb,$2187
	dc.w	$2142,$20fb,$20b4,$206b,$2020,$1fd5,$1f88,$1f3a
	dc.w	$1eeb,$1e9b,$1e49,$1df7,$1da3,$1d4e,$1cf8,$1ca1
	dc.w	$1c48,$1bef,$1b94,$1b39,$1adc,$1a7f,$1a20,$19c0
	dc.w	$1960,$18fe,$189b,$1838,$17d3,$176e,$1708,$16a1
	dc.w	$1639,$15d0,$1566,$14fb,$1490,$1424,$13b7,$1349
	dc.w	$12db,$126b,$11fc,$118b,$111a,$10a8,$1035,$0fc2
	dc.w	$0f4e,$0eda,$0e65,$0def,$0d79,$0d03,$0c8c,$0c14
	dc.w	$0b9c,$0b24,$0aab,$0a31,$09b8,$093e,$08c3,$0848
	dc.w	$07cd,$0752,$06d6,$065a,$05de,$0562,$04e5,$0468
	dc.w	$03eb,$036e,$02f1,$0273,$01f6,$0178,$00fb,$007d
	dc.w	$0000,$ff82,$ff04,$fe87,$fe09,$fd8c,$fd0e,$fc91
	dc.w	$fc14,$fb97,$fb1a,$fa9d,$fa21,$f9a5,$f929,$f8ad
	dc.w	$f832,$f7b7,$f73c,$f6c1,$f647,$f5ce,$f554,$f4db
	dc.w	$f463,$f3eb,$f373,$f2fc,$f286,$f210,$f19a,$f125
	dc.w	$f0b1,$f03d,$efca,$ef57,$eee5,$ee74,$ee03,$ed94
	dc.w	$ed24,$ecb6,$ec48,$ebdb,$eb6f,$eb04,$ea99,$ea2f
	dc.w	$e9c6,$e95e,$e8f7,$e891,$e82c,$e7c7,$e764,$e701
	dc.w	$e69f,$e63f,$e5df,$e580,$e523,$e4c6,$e46b,$e410
	dc.w	$e3b7,$e35e,$e307,$e2b1,$e25c,$e208,$e1b6,$e164
	dc.w	$e114,$e0c5,$e077,$e02a,$dfdf,$df94,$df4b,$df04
	dc.w	$debd,$de78,$de34,$ddf2,$ddb0,$dd70,$dd32,$dcf5
	dc.w	$dcb9,$dc7e,$dc45,$dc0d,$dbd7,$dba2,$db6e,$db3c
	dc.w	$db0b,$dadc,$daae,$da81,$da56,$da2c,$da04,$d9de
	dc.w	$d9b8,$d995,$d972,$d952,$d932,$d915,$d8f8,$d8de
	dc.w	$d8c4,$d8ac,$d896,$d882,$d86e,$d85d,$d84d,$d83e
	dc.w	$d831,$d825,$d81b,$d813,$d80c,$d806,$d803,$d800
	dc.w	$d800,$d800,$d803,$d806,$d80c,$d813,$d81b,$d825
	dc.w	$d831,$d83e,$d84d,$d85d,$d86e,$d882,$d896,$d8ac
	dc.w	$d8c4,$d8de,$d8f8,$d915,$d932,$d952,$d972,$d995
	dc.w	$d9b8,$d9de,$da04,$da2c,$da56,$da81,$daae,$dadc
	dc.w	$db0b,$db3c,$db6e,$dba2,$dbd7,$dc0d,$dc45,$dc7e
	dc.w	$dcb9,$dcf5,$dd32,$dd70,$ddb0,$ddf2,$de34,$de78
	dc.w	$debd,$df04,$df4b,$df94,$dfdf,$e02a,$e077,$e0c5
	dc.w	$e114,$e164,$e1b6,$e208,$e25c,$e2b1,$e307,$e35e
	dc.w	$e3b7,$e410,$e46b,$e4c6,$e523,$e580,$e5df,$e63f
	dc.w	$e69f,$e701,$e764,$e7c7,$e82c,$e891,$e8f7,$e95e
	dc.w	$e9c6,$ea2f,$ea99,$eb04,$eb6f,$ebdb,$ec48,$ecb6
	dc.w	$ed24,$ed94,$ee03,$ee74,$eee5,$ef57,$efca,$f03d
	dc.w	$f0b1,$f125,$f19a,$f210,$f286,$f2fc,$f373,$f3eb
	dc.w	$f463,$f4db,$f554,$f5ce,$f647,$f6c1,$f73c,$f7b7
	dc.w	$f832,$f8ad,$f929,$f9a5,$fa21,$fa9d,$fb1a,$fb97
	dc.w	$fc14,$fc91,$fd0e,$fd8c,$fe09,$fe87,$ff04,$ff82
HillSine2:					; twice the frequency
	dc.w	$0000,$00fb,$01f6,$02f1,$03eb,$04e5,$05de,$06d6
	dc.w	$07cd,$08c3,$09b8,$0aab,$0b9c,$0c8c,$0d79,$0e65
	dc.w	$0f4e,$1035,$111a,$11fc,$12db,$13b7,$1490,$1566
	dc.w	$1639,$1708,$17d3,$189b,$1960,$1a20,$1adc,$1b94
	dc.w	$1c48,$1cf8,$1da3,$1e49,$1eeb,$1f88,$2020,$20b4
	dc.w	$2142,$21cb,$224f,$22cd,$2346,$23ba,$2428,$2491
	dc.w	$24f4,$2551,$25a9,$25fb,$2647,$268d,$26cd,$2707
	dc.w	$273b,$2769,$2791,$27b2,$27ce,$27e4,$27f3,$27fc
	dc.w	$2800,$27fc,$27f3,$27e4,$27ce,$27b2,$2791,$2769
	dc.w	$273b,$2707,$26cd,$268d,$2647,$25fb,$25a9,$2551
	dc.w	$24f4,$2491,$2428,$23ba,$2346,$22cd,$224f,$21cb
	dc.w	$2142,$20b4,$2020,$1f88,$1eeb,$1e49,$1da3,$1cf8
	dc.w	$1c48,$1b94,$1adc,$1a20,$1960,$189b,$17d3,$1708
	dc.w	$1639,$1566,$1490,$13b7,$12db,$11fc,$111a,$1035
	dc.w	$0f4e,$0e65,$0d79,$0c8c,$0b9c,$0aab,$09b8,$08c3
	dc.w	$07cd,$06d6,$05de,$04e5,$03eb,$02f1,$01f6,$00fb
	dc.w	$0000,$ff04,$fe09,$fd0e,$fc14,$fb1a,$fa21,$f929
	dc.w	$f832,$f73c,$f647,$f554,$f463,$f373,$f286,$f19a
	dc.w	$f0b1,$efca,$eee5,$ee03,$ed24,$ec48,$eb6f,$ea99
	dc.w	$e9c6,$e8f7,$e82c,$e764,$e69f,$e5df,$e523,$e46b
	dc.w	$e3b7,$e307,$e25c,$e1b6,$e114,$e077,$dfdf,$df4b
	dc.w	$debd,$de34,$ddb0,$dd32,$dcb9,$dc45,$dbd7,$db6e
	dc.w	$db0b,$daae,$da56,$da04,$d9b8,$d972,$d932,$d8f8
	dc.w	$d8c4,$d896,$d86e,$d84d,$d831,$d81b,$d80c,$d803
	dc.w	$d800,$d803,$d80c,$d81b,$d831,$d84d,$d86e,$d896
	dc.w	$d8c4,$d8f8,$d932,$d972,$d9b8,$da04,$da56,$daae
	dc.w	$db0b,$db6e,$dbd7,$dc45,$dcb9,$dd32,$ddb0,$de34
	dc.w	$debd,$df4b,$dfdf,$e077,$e114,$e1b6,$e25c,$e307
	dc.w	$e3b7,$e46b,$e523,$e5df,$e69f,$e764,$e82c,$e8f7
	dc.w	$e9c6,$ea99,$eb6f,$ec48,$ed24,$ee03,$eee5,$efca
	dc.w	$f0b1,$f19a,$f286,$f373,$f463,$f554,$f647,$f73c
	dc.w	$f832,$f929,$fa21,$fb1a,$fc14,$fd0e,$fe09,$ff04
	dc.w	$0000,$00fb,$01f6,$02f1,$03eb,$04e5,$05de,$06d6
	dc.w	$07cd,$08c3,$09b8,$0aab,$0b9c,$0c8c,$0d79,$0e65
	dc.w	$0f4e,$1035,$111a,$11fc,$12db,$13b7,$1490,$1566
	dc.w	$1639,$1708,$17d3,$189b,$1960,$1a20,$1adc,$1b94
	dc.w	$1c48,$1cf8,$1da3,$1e49,$1eeb,$1f88,$2020,$20b4
	dc.w	$2142,$21cb,$224f,$22cd,$2346,$23ba,$2428,$2491
	dc.w	$24f4,$2551,$25a9,$25fb,$2647,$268d,$26cd,$2707
	dc.w	$273b,$2769,$2791,$27b2,$27ce,$27e4,$27f3,$27fc
	dc.w	$2800,$27fc,$27f3,$27e4,$27ce,$27b2,$2791,$2769
	dc.w	$273b,$2707,$26cd,$268d,$2647,$25fb,$25a9,$2551
	dc.w	$24f4,$2491,$2428,$23ba,$2346,$22cd,$224f,$21cb
	dc.w	$2142,$20b4,$2020,$1f88,$1eeb,$1e49,$1da3,$1cf8
	dc.w	$1c48,$1b94,$1adc,$1a20,$1960,$189b,$17d3,$1708
	dc.w	$1639,$1566,$1490,$13b7,$12db,$11fc,$111a,$1035
	dc.w	$0f4e,$0e65,$0d79,$0c8c,$0b9c,$0aab,$09b8,$08c3
	dc.w	$07cd,$06d6,$05de,$04e5,$03eb,$02f1,$01f6,$00fb
	dc.w	$0000,$ff04,$fe09,$fd0e,$fc14,$fb1a,$fa21,$f929
	dc.w	$f832,$f73c,$f647,$f554,$f463,$f373,$f286,$f19a
	dc.w	$f0b1,$efca,$eee5,$ee03,$ed24,$ec48,$eb6f,$ea99
	dc.w	$e9c6,$e8f7,$e82c,$e764,$e69f,$e5df,$e523,$e46b
	dc.w	$e3b7,$e307,$e25c,$e1b6,$e114,$e077,$dfdf,$df4b
	dc.w	$debd,$de34,$ddb0,$dd32,$dcb9,$dc45,$dbd7,$db6e
	dc.w	$db0b,$daae,$da56,$da04,$d9b8,$d972,$d932,$d8f8
	dc.w	$d8c4,$d896,$d86e,$d84d,$d831,$d81b,$d80c,$d803
	dc.w	$d800,$d803,$d80c,$d81b,$d831,$d84d,$d86e,$d896
	dc.w	$d8c4,$d8f8,$d932,$d972,$d9b8,$da04,$da56,$daae
	dc.w	$db0b,$db6e,$dbd7,$dc45,$dcb9,$dd32,$ddb0,$de34
	dc.w	$debd,$df4b,$dfdf,$e077,$e114,$e1b6,$e25c,$e307
	dc.w	$e3b7,$e46b,$e523,$e5df,$e69f,$e764,$e82c,$e8f7
	dc.w	$e9c6,$ea99,$eb6f,$ec48,$ed24,$ee03,$eee5,$efca
	dc.w	$f0b1,$f19a,$f286,$f373,$f463,$f554,$f647,$f73c
	dc.w	$f832,$f929,$fa21,$fb1a,$fc14,$fd0e,$fe09,$ff04
	dc.w	$0000,$00fb,$01f6,$02f1,$03eb,$04e5,$05de,$06d6
	dc.w	$07cd,$08c3,$09b8,$0aab,$0b9c,$0c8c,$0d79,$0e65
	dc.w	$0f4e,$1035,$111a,$11fc,$12db,$13b7,$1490,$1566
	dc.w	$1639,$1708,$17d3,$189b,$1960,$1a20,$1adc,$1b94
	dc.w	$1c48,$1cf8,$1da3,$1e49,$1eeb,$1f88,$2020,$20b4
	dc.w	$2142,$21cb,$224f,$22cd,$2346,$23ba,$2428,$2491
	dc.w	$24f4,$2551,$25a9,$25fb,$2647,$268d,$26cd,$2707
	dc.w	$273b,$2769,$2791,$27b2,$27ce,$27e4,$27f3,$27fc
	dc.w	$2800,$27fc,$27f3,$27e4,$27ce,$27b2,$2791,$2769
	dc.w	$273b,$2707,$26cd,$268d,$2647,$25fb,$25a9,$2551
	dc.w	$24f4,$2491,$2428,$23ba,$2346,$22cd,$224f,$21cb
	dc.w	$2142,$20b4,$2020,$1f88,$1eeb,$1e49,$1da3,$1cf8
	dc.w	$1c48,$1b94,$1adc,$1a20,$1960,$189b,$17d3,$1708
	dc.w	$1639,$1566,$1490,$13b7,$12db,$11fc,$111a,$1035
	dc.w	$0f4e,$0e65,$0d79,$0c8c,$0b9c,$0aab,$09b8,$08c3
	dc.w	$07cd,$06d6,$05de,$04e5,$03eb,$02f1,$01f6,$00fb
	dc.w	$0000,$ff04,$fe09,$fd0e,$fc14,$fb1a,$fa21,$f929
	dc.w	$f832,$f73c,$f647,$f554,$f463,$f373,$f286,$f19a
	dc.w	$f0b1,$efca,$eee5,$ee03,$ed24,$ec48,$eb6f,$ea99
	dc.w	$e9c6,$e8f7,$e82c,$e764,$e69f,$e5df,$e523,$e46b
	dc.w	$e3b7,$e307,$e25c,$e1b6,$e114,$e077,$dfdf,$df4b
	dc.w	$debd,$de34,$ddb0,$dd32,$dcb9,$dc45,$dbd7,$db6e
	dc.w	$db0b,$daae,$da56,$da04,$d9b8,$d972,$d932,$d8f8
	dc.w	$d8c4,$d896,$d86e,$d84d,$d831,$d81b,$d80c,$d803
	dc.w	$d800,$d803,$d80c,$d81b,$d831,$d84d,$d86e,$d896
	dc.w	$d8c4,$d8f8,$d932,$d972,$d9b8,$da04,$da56,$daae
	dc.w	$db0b,$db6e,$dbd7,$dc45,$dcb9,$dd32,$ddb0,$de34
	dc.w	$debd,$df4b,$dfdf,$e077,$e114,$e1b6,$e25c,$e307
	dc.w	$e3b7,$e46b,$e523,$e5df,$e69f,$e764,$e82c,$e8f7
	dc.w	$e9c6,$ea99,$eb6f,$ec48,$ed24,$ee03,$eee5,$efca
	dc.w	$f0b1,$f19a,$f286,$f373,$f463,$f554,$f647,$f73c
	dc.w	$f832,$f929,$fa21,$fb1a,$fc14,$fd0e,$fe09,$ff04
	dc.w	$0000,$00fb,$01f6,$02f1,$03eb,$04e5,$05de,$06d6
	dc.w	$07cd,$08c3,$09b8,$0aab,$0b9c,$0c8c,$0d79,$0e65
	dc.w	$0f4e,$1035,$111a,$11fc,$12db,$13b7,$1490,$1566
	dc.w	$1639,$1708,$17d3,$189b,$1960,$1a20,$1adc,$1b94
	dc.w	$1c48,$1cf8,$1da3,$1e49,$1eeb,$1f88,$2020,$20b4
	dc.w	$2142,$21cb,$224f,$22cd,$2346,$23ba,$2428,$2491
	dc.w	$24f4,$2551,$25a9,$25fb,$2647,$268d,$26cd,$2707
	dc.w	$273b,$2769,$2791,$27b2,$27ce,$27e4,$27f3,$27fc
	dc.w	$2800,$27fc,$27f3,$27e4,$27ce,$27b2,$2791,$2769
	dc.w	$273b,$2707,$26cd,$268d,$2647,$25fb,$25a9,$2551
	dc.w	$24f4,$2491,$2428,$23ba,$2346,$22cd,$224f,$21cb
	dc.w	$2142,$20b4,$2020,$1f88,$1eeb,$1e49,$1da3,$1cf8
	dc.w	$1c48,$1b94,$1adc,$1a20,$1960,$189b,$17d3,$1708
	dc.w	$1639,$1566,$1490,$13b7,$12db,$11fc,$111a,$1035
	dc.w	$0f4e,$0e65,$0d79,$0c8c,$0b9c,$0aab,$09b8,$08c3
	dc.w	$07cd,$06d6,$05de,$04e5,$03eb,$02f1,$01f6,$00fb
	dc.w	$0000,$ff04,$fe09,$fd0e,$fc14,$fb1a,$fa21,$f929
	dc.w	$f832,$f73c,$f647,$f554,$f463,$f373,$f286,$f19a
	dc.w	$f0b1,$efca,$eee5,$ee03,$ed24,$ec48,$eb6f,$ea99
	dc.w	$e9c6,$e8f7,$e82c,$e764,$e69f,$e5df,$e523,$e46b
	dc.w	$e3b7,$e307,$e25c,$e1b6,$e114,$e077,$dfdf,$df4b
	dc.w	$debd,$de34,$ddb0,$dd32,$dcb9,$dc45,$dbd7,$db6e
	dc.w	$db0b,$daae,$da56,$da04,$d9b8,$d972,$d932,$d8f8
	dc.w	$d8c4,$d896,$d86e,$d84d,$d831,$d81b,$d80c,$d803
	dc.w	$d800,$d803,$d80c,$d81b,$d831,$d84d,$d86e,$d896
	dc.w	$d8c4,$d8f8,$d932,$d972,$d9b8,$da04,$da56,$daae
	dc.w	$db0b,$db6e,$dbd7,$dc45,$dcb9,$dd32,$ddb0,$de34
	dc.w	$debd,$df4b,$dfdf,$e077,$e114,$e1b6,$e25c,$e307
	dc.w	$e3b7,$e46b,$e523,$e5df,$e69f,$e764,$e82c,$e8f7
	dc.w	$e9c6,$ea99,$eb6f,$ec48,$ed24,$ee03,$eee5,$efca
	dc.w	$f0b1,$f19a,$f286,$f373,$f463,$f554,$f647,$f73c
	dc.w	$f832,$f929,$fa21,$fb1a,$fc14,$fd0e,$fe09,$ff04

*----------------------------------------------------------------------------
* Print all the lines.  The first byte of a line is its x position, $fe ends a line and $ff
* the text.  The characters are ORed onto the screen, both planes in one go.
*----------------------------------------------------------------------------
PrintText:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	TextStart(pc),a0		; screen
	lea	CharGfx(pc),a1			; characters
	lea	TheText(pc),a2
	move.w	#0,BLTCON1(a6)
	move.w	#$54,BLTBMOD(a6)
	move.l	#$ffff0000,BLTAFWM(a6)		; mask the second word
	move.l	#$580054,BLTAMOD(a6)		; 92 bytes per line of characters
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
	lea	$dc0(a0),a0			; 20 lines further down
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
CL_Greets:
	dc.w	DIWSTRT,$1c71
	dc.w	DIWSTOP,$34d1
	dc.w	DDFSTRT,$0030
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$ffd4
	dc.w	BPLCON0,$3200			; 3 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0024
	dc.w	SPR0PTH,SpriteLogo1>>16,SPR0PTL,SpriteLogo1&$ffff
	dc.w	SPR1PTH,SpriteLogo2>>16,SPR1PTL,SpriteLogo2&$ffff
	dc.w	SPR2PTH,NoSprite>>16,SPR2PTL,NoSprite&$ffff
	dc.w	SPR3PTH,NoSprite>>16,SPR3PTL,NoSprite&$ffff
	dc.w	SPR4PTH,NoSprite>>16,SPR4PTL,NoSprite&$ffff
	dc.w	SPR5PTH,NoSprite>>16,SPR5PTL,NoSprite&$ffff
	dc.w	SPR6PTH,NoSprite>>16,SPR6PTL,NoSprite&$ffff
	dc.w	SPR7PTH,NoSprite>>16,SPR7PTL,NoSprite&$ffff
	dc.w	$1b0f,$fffe			; wait line 27
	dc.w	COLOR17
CL_GreetsColours:
	dc.w	$0fff
	dc.w	COLOR18,$0000
	dc.w	COLOR19,$0c04
	dc.w	COLOR02,$0245
	dc.w	COLOR01,$0cbb
	dc.w	COLOR04,$0978
	dc.w	COLOR05,$0645
	dc.w	COLOR03,$0bbc
	dc.w	COLOR06,$0789
	dc.w	COLOR07,$0456
	dc.w	BPL1PTH
CL_Text1Hi:
	dc.w	$0006
	dc.w	BPL1PTL
CL_Text1Lo:
	dc.w	$2502
	dc.w	BPL3PTH
CL_Text2Hi:
	dc.w	$0006
	dc.w	BPL3PTL
CL_Text2Lo:
	dc.w	$255a
	dc.w	BPLCON1
CL_TextScroll:
	dc.w	$0000
	dc.w	$1c0f,$fffe			; wait line 28
	dc.w	COLOR00
CL_GreetsBack:
	dc.w	$0524
	dc.w	BPL2PTH
CL_HillHi:
	dc.w	$0006
	dc.w	BPL2PTL
CL_HillLo:
	dc.w	$e556
	dc.w	$670f,$fffe			; wait line 103
	dc.w	BPL2MOD,$0000
	dc.w	$e70f,$fffe			; wait line 231
	dc.w	BPL2MOD,$ffd4
	dc.w	$ffe1,$fffe			; wait line 255
	dc.w	$2e0f,$fffe			; wait line 46
	dc.w	INTREQ,$8010			; request COPER
	dc.w	$340f,$fffe			; wait line 52
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list
NoSprite:
	dc.l	0

*----------------------------------------------------------------------------
* The tiny LEMON. logo of the zoom part is still there: two sprites.
*----------------------------------------------------------------------------
SpriteLogo1:
	dc.w	$1dd0,$2606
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
	dc.w	$1dd8,$2606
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
CharGfx:					; 46 characters, 16 lines, 2 planes
	incbin	"data/greets_chars.bin"		; 2944 bytes
TheText:
	dc.b	$1a,"TO CONTACT [LEMON.] WRITE TO...",$fe
	dc.b	$14," ",$fe
	dc.b	$1b,"MAJIC MUSHROOM           PRIDE",$fe
	dc.b	$14,"21 STANLEY ROAD       P.O.BOX 77",$fe
	dc.b	$30,"MORECAMBE          5800 NYBORG",$fe
	dc.b	$2e,"LANCASHIRE             DENMARK",$fe
	dc.b	$37,"LA3 1UP                     ",$fe
	dc.b	$36,"ENGLAND          KR'33",$fe
	dc.b	$14,"                 VOORSTE GEWIND 20",$fe
	dc.b	$14,"       MOXY       4161 AC HEUKELUM",$fe
	dc.b	$14,"    PO BOX 31                HOLLAND",$fe
	dc.b	$14,"5022 BERGEN HAUKELAND S.",$fe
	dc.b	$14,"      NORWAY",$fe
	dc.b	$ff,0
PageStart:					; the page is entered from here,
	ds.w	22
TextPage:					; 704 pixels wide, 2 planes
	ds.w	1034
TextStart:
	ds.w	23584

*----------------------------------------------------------------------------
* Three buffers for the hill, 128 lines, each with an empty line in front.
*----------------------------------------------------------------------------
HillScreenA:
	ds.w	2838
HillScreenB:
	ds.w	2838
HillScreenC:
	ds.w	2838
