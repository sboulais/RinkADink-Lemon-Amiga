*----------------------------------------------------------------------------
* boot.s - Boot block
* AmigaDOS expects the checksum in the long word behind "DOS",0.  Here that long
* word reads "*LEM", the beginning of the "*LEMON.*" signature: the sum is made
* right by the last long word of the block instead.
*
* The block copies itself to $67800, fades the screen from white to black, reads
* the loader with the trackdisk.device that Kickstart has just opened, looks for
* extra memory and jumps to $68000.  From there on the OS is never used again.
*----------------------------------------------------------------------------

	include	"hardware.i"

BOOTBLOCK	equ	$67800
LOADER		equ	$68000		; where the loader runs
LOADSIZE	equ	$6400		; its length: sectors 2 to 51
_LVODoIO	equ	-$1c8		; exec.library
_LVOTypeOfMem	equ	-$216
IO_COMMAND	equ	$1c		; struct IOStdReq
IO_LENGTH	equ	$24
IO_DATA		equ	$28
IO_OFFSET	equ	$2c
CMD_READ	equ	2

	org	$67800

BootBlock:
	dc.b	"DOS",$00
BootSum:					; the signature sits on the checksum
	dc.b	"*LEMON.*"

*----------------------------------------------------------------------------
* Get into supervisor mode: point the TRAP 0 vector here and call it.
*----------------------------------------------------------------------------
Boot:
	lea	Supervisor(pc),a6
	move.l	a6,VEC_TRAP0.w
	trap	#0

*----------------------------------------------------------------------------
* 192 bytes, every one EORed with $e9.  Decrypted (which the code below really
* does, in memory, for the sake of those who look there with a monitor) it reads:
*
*   ***   HELLO!!! This Message Was Hidden And Now It Is Not... WhatA Total
*   HERO You Are For FindingIt, Ten Golden Lemon's Would Be Your Prize But I
*   Don't Have Any!!! SIGNED:PARADROID/LEMON.   ***
*----------------------------------------------------------------------------
HiddenText:
	dc.b	$c3,$c3,$c3,$c9,$c9,$c9,$a1,$ac,$a5,$a5,$a6,$c8
	dc.b	$c8,$c8,$c9,$bd,$81,$80,$9a,$c9,$a4,$8c,$9a,$9a
	dc.b	$88,$8e,$8c,$c9,$be,$88,$9a,$c9,$a1,$80,$8d,$8d
	dc.b	$8c,$87,$c9,$a8,$87,$8d,$c9,$a7,$86,$9e,$c9,$a0
	dc.b	$9d,$c9,$a0,$9a,$c9,$a7,$86,$9d,$c7,$c7,$c7,$c9
	dc.b	$be,$81,$88,$9d,$a8,$c9,$bd,$86,$9d,$88,$85,$c9
	dc.b	$a1,$ac,$bb,$a6,$c9,$b0,$86,$9c,$c9,$a8,$9b,$8c
	dc.b	$c9,$af,$86,$9b,$c9,$af,$80,$87,$8d,$80,$87,$8e
	dc.b	$a0,$9d,$c5,$c9,$bd,$8c,$87,$c9,$ae,$86,$85,$8d
	dc.b	$8c,$87,$c9,$a5,$8c,$84,$86,$87,$ce,$9a,$c9,$be
	dc.b	$86,$9c,$85,$8d,$c9,$ab,$8c,$c9,$b0,$86,$9c,$9b
	dc.b	$c9,$b9,$9b,$80,$93,$8c,$c9,$ab,$9c,$9d,$c9,$a0
	dc.b	$c9,$ad,$86,$87,$ce,$9d,$c9,$a1,$88,$9f,$8c,$c9
	dc.b	$a8,$87,$90,$c8,$c8,$c8,$c9,$ba,$a0,$ae,$a7,$ac
	dc.b	$ad,$d3,$b9,$a8,$bb,$a8,$ad,$bb,$a6,$a0,$ad,$c6
	dc.b	$a5,$ac,$a4,$a6,$a7,$c7,$c9,$c9,$c9,$c3,$c3,$c3

*----------------------------------------------------------------------------
* The RTE never comes: from now on the machine is ours.
*----------------------------------------------------------------------------
Supervisor:
	lea	CUSTOM,a6
	move.w	#$7fff,d0
	move.w	d0,DMACON(a6)
	move.w	d0,INTENA(a6)
	move.w	d0,INTREQ(a6)
	move.w	#$8280,DMACON(a6)		; enable COPPER+MASTER
	move.w	#$20,INTREQ(a6)			; clear requests VERTB
.loop
	btst.b	#5,INTREQR+1(a6)		; wait for the vertical blank
	beq.s	.loop
	lea	CL_Boot(pc),a0			; DMA list: white screen
	move.l	a0,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	lea	CL_Boot(pc),a0
	moveq	#0,d0
	moveq	#24,d1
.fade
	move.w	#$20,INTREQ(a6)			; one colour per frame,
.loop2
	btst.b	#5,INTREQR+1(a6)		; wait for the vertical blank
	beq.s	.loop2
	move.w	$24(a0,d0.w),$a(a0)		; from white through blue to black
	addq.w	#2,d0
	dbf	d1,.fade			; 25 steps
; copy the boot block to a fixed place, the buffer belongs to Kickstart
	lea	BootBlock(pc),a0
	lea	BootBlock,a6
	move.w	#$3ff,d7
.copy
	move.b	(a0)+,(a6)+
	dbf	d7,.copy
; and decrypt the message
	lea	HiddenText,a0
	move.b	#$e9,d6
	move.w	#191,d7
.decrypt
	eor.b	d6,(a0)+
	dbf	d7,.decrypt
	jmp	LoadLoader			; go on in the copy
BootWarning:
	dc.b	"          *** WARNING! : Do Not Destroy "
	dc.b	"This BootBlock, It Is Not A VIRUS!!! To "
	dc.b	"Do So Would Destroy All Hope Of Experien"
	dc.b	"cing This Lemonstration!!! ***          "

*----------------------------------------------------------------------------
* Second half, in the copy at $67800.
*----------------------------------------------------------------------------
LoadLoader:
	lea	CUSTOM,a6
	lea	CL_Boot(pc),a0
	move.l	a0,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
; the trackdisk.device needs its interrupts and DMA back
	move.w	#$c008,INTENA(a6)		; enable PORTS+INTEN
	move.w	#$8050,DMACON(a6)		; enable DISK+BLITTER
	move.l	$4.w,a6				; ExecBase
	move.w	#CMD_READ,IO_COMMAND(a1)	; a1 is still the boot IORequest
	move.l	#LOADER,IO_DATA(a1)
	move.l	#2*512,IO_OFFSET(a1)
	move.l	#LOADSIZE,IO_LENGTH(a1)
	jsr	_LVODoIO(a6)
; find extra memory and start the loader
	bsr.w	FindMemory
	move.l	ExtraMem(pc),d0
	jmp	LOADER				; the demo takes over here
CL_Boot:
	dc.w	$140f,$fffe			; wait line 20
	dc.w	FMODE,$0000
	dc.w	COLOR00,$0fff
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0000
	dc.w	BPLCON3,$0c00
	dc.w	BPLCON4,$0011
	dc.w	$ffff,$fffe			; end of list
BootColours:
	dc.w	$0fff,$0eff,$0dff,$0cff,$0bff,$0aef,$09df,$08cf,$07bf
	dc.w	$06af,$059e,$048d,$037c,$026b,$015a,$0049,$0038,$0027
	dc.w	$0016,$0005,$0004,$0003,$0002,$0001,$0000

*----------------------------------------------------------------------------
* Ask exec what kind of memory there is behind the first 512 KB: 1 MB of chip
* memory, 512 KB in the trapdoor, or real fast memory.  Result: ExtraMem.
*----------------------------------------------------------------------------
FindMemory:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	$4.w,a6
	lea	ExtraMem(pc),a5
	move.l	#$c0000,a1			; 1 MB of chip memory?
	jsr	_LVOTypeOfMem(a6)		; ($80000-$fffff)
	tst.l	d0
	beq.s	.notchip
	move.l	#$80000,(a5)
	bra.s	.done
.notchip
	move.l	#$c40000,a1			; memory in the trapdoor?
	jsr	_LVOTypeOfMem(a6)
	tst.l	d0
	beq.s	.notslow
	move.l	#$c00000,(a5)
	bra.s	.done
.notslow
	move.l	#$240000,a1			; fast memory of a sidecar?
	jsr	_LVOTypeOfMem(a6)
	tst.l	d0
	beq.s	.done
	move.l	#$200000,(a5)
.done
	movem.l	(sp)+,d0-d7/a0-a6
	rts
ExtraMem:
	dc.l	0
	ds.w	129
BootFix:					; makes the checksum of the block right
	dc.l	$9907c0c7
