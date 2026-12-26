*****************************************************************************
*
*   RINK A DINK  -  LEMON. 1993
*
*   Tables and LEMON. logo of the logo part, loaded to $5d000.
*
*****************************************************************************

	include	"hardware.i"

	org	$5d000

*----------------------------------------------------------------------------
* The logo turns away: one copper subroutine for every width.  The main copper list
* "calls" one of these lists in each scanline (see TurnLogo in logos.s): COPJMP2
* is the call and COPJMP1 the return.  Each list has 40 MOVEs into BPLCON1, so that
* the line is shifted by another number of pixels every 8 pixels, and that makes
* it narrower without touching a single bit of the picture.
*
*   64 widths: 8 lists for each of the 8 sizes in which the logo was drawn
*----------------------------------------------------------------------------
SCALE	macro					; number of blocks, pixels to the right
	dcb.l	\1,BPLCON1<<16|\2<<4|\2
	endm

ScaleLists:
; list 0
	SCALE	40,8
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 1
	SCALE	13,9
	SCALE	14,8
	SCALE	13,7
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 2
	SCALE	8,10
	SCALE	8,9
	SCALE	8,8
	SCALE	8,7
	SCALE	8,6
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 3
	SCALE	6,11
	SCALE	5,10
	SCALE	6,9
	SCALE	6,8
	SCALE	6,7
	SCALE	5,6
	SCALE	6,5
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 4
	SCALE	5,12
	SCALE	5,11
	SCALE	4,10
	SCALE	4,9
	SCALE	4,8
	SCALE	4,7
	SCALE	4,6
	SCALE	5,5
	SCALE	5,4
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 5
	SCALE	4,13
	SCALE	4,12
	SCALE	4,11
	SCALE	3,10
	SCALE	3,9
	SCALE	4,8
	SCALE	3,7
	SCALE	3,6
	SCALE	4,5
	SCALE	4,4
	SCALE	4,3
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 6
	SCALE	3,14
	SCALE	3,13
	SCALE	3,12
	SCALE	3,11
	SCALE	3,10
	SCALE	3,9
	SCALE	4,8
	SCALE	3,7
	SCALE	3,6
	SCALE	3,5
	SCALE	3,4
	SCALE	2,3
	SCALE	4,2
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 7
	SCALE	4,15
	SCALE	3,14
	SCALE	2,13
	SCALE	2,12
	SCALE	2,11
	SCALE	3,10
	SCALE	2,9
	SCALE	4,8
	SCALE	2,7
	SCALE	2,6
	SCALE	3,5
	SCALE	2,4
	SCALE	2,3
	SCALE	3,2
	SCALE	4,1
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 8
	SCALE	40,8
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 9
	SCALE	13,9
	SCALE	14,8
	SCALE	13,7
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 10
	SCALE	8,10
	SCALE	8,9
	SCALE	8,8
	SCALE	8,7
	SCALE	8,6
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 11
	SCALE	6,11
	SCALE	5,10
	SCALE	6,9
	SCALE	6,8
	SCALE	6,7
	SCALE	5,6
	SCALE	6,5
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 12
	SCALE	5,12
	SCALE	5,11
	SCALE	4,10
	SCALE	4,9
	SCALE	4,8
	SCALE	4,7
	SCALE	4,6
	SCALE	5,5
	SCALE	5,4
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 13
	SCALE	4,13
	SCALE	4,12
	SCALE	4,11
	SCALE	3,10
	SCALE	3,9
	SCALE	4,8
	SCALE	3,7
	SCALE	3,6
	SCALE	4,5
	SCALE	4,4
	SCALE	4,3
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 14
	SCALE	3,14
	SCALE	3,13
	SCALE	3,12
	SCALE	3,11
	SCALE	3,10
	SCALE	3,9
	SCALE	4,8
	SCALE	3,7
	SCALE	3,6
	SCALE	3,5
	SCALE	3,4
	SCALE	2,3
	SCALE	4,2
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 15
	SCALE	4,15
	SCALE	3,14
	SCALE	2,13
	SCALE	2,12
	SCALE	2,11
	SCALE	3,10
	SCALE	2,9
	SCALE	4,8
	SCALE	2,7
	SCALE	2,6
	SCALE	3,5
	SCALE	2,4
	SCALE	2,3
	SCALE	3,2
	SCALE	4,1
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 16
	SCALE	40,8
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 17
	SCALE	13,9
	SCALE	14,8
	SCALE	13,7
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 18
	SCALE	8,10
	SCALE	8,9
	SCALE	8,8
	SCALE	8,7
	SCALE	8,6
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 19
	SCALE	6,11
	SCALE	5,10
	SCALE	6,9
	SCALE	6,8
	SCALE	6,7
	SCALE	5,6
	SCALE	6,5
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 20
	SCALE	5,12
	SCALE	5,11
	SCALE	4,10
	SCALE	4,9
	SCALE	4,8
	SCALE	4,7
	SCALE	4,6
	SCALE	5,5
	SCALE	5,4
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 21
	SCALE	5,13
	SCALE	3,12
	SCALE	4,11
	SCALE	3,10
	SCALE	3,9
	SCALE	4,8
	SCALE	3,7
	SCALE	3,6
	SCALE	4,5
	SCALE	4,4
	SCALE	4,3
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 22
	SCALE	4,15
	SCALE	1,14
	SCALE	1,13
	SCALE	3,12
	SCALE	3,11
	SCALE	3,10
	SCALE	3,9
	SCALE	4,8
	SCALE	3,7
	SCALE	3,6
	SCALE	3,5
	SCALE	3,4
	SCALE	2,3
	SCALE	4,2
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 23
	SCALE	5,15
	SCALE	2,14
	SCALE	2,13
	SCALE	2,12
	SCALE	2,11
	SCALE	3,10
	SCALE	2,9
	SCALE	4,8
	SCALE	2,7
	SCALE	2,6
	SCALE	3,5
	SCALE	2,4
	SCALE	2,3
	SCALE	3,2
	SCALE	4,1
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 24
	SCALE	40,8
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 25
	SCALE	13,9
	SCALE	14,8
	SCALE	13,7
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 26
	SCALE	8,10
	SCALE	8,9
	SCALE	8,8
	SCALE	8,7
	SCALE	8,6
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 27
	SCALE	6,11
	SCALE	5,10
	SCALE	6,9
	SCALE	6,8
	SCALE	6,7
	SCALE	5,6
	SCALE	6,5
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 28
	SCALE	5,12
	SCALE	5,11
	SCALE	4,10
	SCALE	4,9
	SCALE	4,8
	SCALE	4,7
	SCALE	4,6
	SCALE	3,5
	SCALE	3,4
	SCALE	4,0
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 29
	SCALE	5,13
	SCALE	3,12
	SCALE	4,11
	SCALE	3,10
	SCALE	3,9
	SCALE	4,8
	SCALE	3,7
	SCALE	3,6
	SCALE	4,5
	SCALE	2,4
	SCALE	6,3
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 30
	SCALE	4,15
	SCALE	1,14
	SCALE	1,13
	SCALE	3,12
	SCALE	3,11
	SCALE	3,10
	SCALE	3,9
	SCALE	4,8
	SCALE	3,7
	SCALE	3,6
	SCALE	3,5
	SCALE	2,4
	SCALE	1,3
	SCALE	2,2
	SCALE	4,1
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 31
	SCALE	5,15
	SCALE	2,14
	SCALE	2,13
	SCALE	2,12
	SCALE	2,11
	SCALE	3,10
	SCALE	2,9
	SCALE	4,8
	SCALE	2,7
	SCALE	2,6
	SCALE	2,5
	SCALE	3,4
	SCALE	3,3
	SCALE	6,1
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 32
	SCALE	40,8
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 33
	SCALE	13,9
	SCALE	14,8
	SCALE	13,7
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 34
	SCALE	8,10
	SCALE	8,9
	SCALE	8,8
	SCALE	8,7
	SCALE	8,6
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 35
	SCALE	6,11
	SCALE	5,10
	SCALE	6,9
	SCALE	6,8
	SCALE	6,7
	SCALE	5,6
	SCALE	6,5
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 36
	SCALE	6,12
	SCALE	4,11
	SCALE	4,10
	SCALE	4,9
	SCALE	4,8
	SCALE	4,7
	SCALE	4,6
	SCALE	3,5
	SCALE	3,4
	SCALE	4,0
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 37
	SCALE	6,13
	SCALE	2,12
	SCALE	4,11
	SCALE	3,10
	SCALE	3,9
	SCALE	4,8
	SCALE	3,7
	SCALE	3,6
	SCALE	4,5
	SCALE	2,4
	SCALE	6,3
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 38
	SCALE	4,0
	SCALE	1,11
	SCALE	2,14
	SCALE	2,12
	SCALE	3,11
	SCALE	3,10
	SCALE	3,9
	SCALE	4,8
	SCALE	3,7
	SCALE	3,6
	SCALE	3,5
	SCALE	2,4
	SCALE	1,3
	SCALE	2,2
	SCALE	4,1
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 39
	SCALE	7,15
	SCALE	2,13
	SCALE	2,12
	SCALE	2,11
	SCALE	3,10
	SCALE	2,9
	SCALE	4,8
	SCALE	2,7
	SCALE	2,6
	SCALE	2,5
	SCALE	3,4
	SCALE	3,3
	SCALE	6,1
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 40
	SCALE	40,8
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 41
	SCALE	13,9
	SCALE	14,8
	SCALE	13,7
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 42
	SCALE	8,10
	SCALE	8,9
	SCALE	8,8
	SCALE	8,7
	SCALE	8,6
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 43
	SCALE	6,11
	SCALE	5,10
	SCALE	6,9
	SCALE	6,8
	SCALE	6,7
	SCALE	3,6
	SCALE	8,5
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 44
	SCALE	6,12
	SCALE	4,11
	SCALE	4,10
	SCALE	4,9
	SCALE	4,8
	SCALE	4,7
	SCALE	4,6
	SCALE	1,5
	SCALE	5,4
	SCALE	4,0
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 45
	SCALE	6,13
	SCALE	2,12
	SCALE	4,11
	SCALE	3,10
	SCALE	3,9
	SCALE	4,8
	SCALE	3,7
	SCALE	3,6
	SCALE	3,5
	SCALE	1,4
	SCALE	8,3
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 46
	SCALE	4,0
	SCALE	1,11
	SCALE	2,14
	SCALE	2,12
	SCALE	3,11
	SCALE	3,10
	SCALE	3,9
	SCALE	4,8
	SCALE	3,7
	SCALE	3,6
	SCALE	2,5
	SCALE	2,4
	SCALE	2,2
	SCALE	6,1
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 47
	SCALE	7,15
	SCALE	2,13
	SCALE	2,12
	SCALE	2,11
	SCALE	3,10
	SCALE	2,9
	SCALE	4,8
	SCALE	2,7
	SCALE	2,6
	SCALE	2,5
	SCALE	2,4
	SCALE	2,3
	SCALE	8,1
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 48
	SCALE	40,8
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 49
	SCALE	13,9
	SCALE	14,8
	SCALE	13,7
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 50
	SCALE	8,10
	SCALE	8,9
	SCALE	8,8
	SCALE	8,7
	SCALE	8,6
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 51
	SCALE	6,0
	SCALE	1,12
	SCALE	1,11
	SCALE	3,10
	SCALE	6,9
	SCALE	6,8
	SCALE	6,7
	SCALE	3,6
	SCALE	8,5
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 52
	SCALE	6,0
	SCALE	2,12
	SCALE	2,11
	SCALE	4,10
	SCALE	4,9
	SCALE	4,8
	SCALE	4,7
	SCALE	4,6
	SCALE	1,5
	SCALE	5,4
	SCALE	4,0
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 53
	SCALE	6,0
	SCALE	2,13
	SCALE	4,11
	SCALE	3,10
	SCALE	3,9
	SCALE	4,8
	SCALE	3,7
	SCALE	3,6
	SCALE	3,5
	SCALE	1,4
	SCALE	8,3
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 54
	SCALE	6,0
	SCALE	1,8
	SCALE	2,14
	SCALE	3,11
	SCALE	3,10
	SCALE	3,9
	SCALE	4,8
	SCALE	3,7
	SCALE	3,6
	SCALE	2,5
	SCALE	2,4
	SCALE	2,2
	SCALE	6,1
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 55
	SCALE	6,0
	SCALE	1,8
	SCALE	2,15
	SCALE	2,12
	SCALE	2,11
	SCALE	3,10
	SCALE	2,9
	SCALE	4,8
	SCALE	2,7
	SCALE	2,6
	SCALE	2,5
	SCALE	2,4
	SCALE	2,3
	SCALE	8,1
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 56
	SCALE	40,8
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 57
	SCALE	13,9
	SCALE	14,8
	SCALE	13,7
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 58
	SCALE	8,10
	SCALE	8,9
	SCALE	8,8
	SCALE	6,7
	SCALE	2,6
	SCALE	3,5
	SCALE	5,0
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 59
	SCALE	6,0
	SCALE	1,12
	SCALE	1,11
	SCALE	3,10
	SCALE	6,9
	SCALE	6,8
	SCALE	6,7
	SCALE	1,6
	SCALE	2,5
	SCALE	3,4
	SCALE	5,0
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 60
	SCALE	6,0
	SCALE	2,12
	SCALE	2,11
	SCALE	4,10
	SCALE	4,9
	SCALE	4,8
	SCALE	4,7
	SCALE	4,6
	SCALE	1,4
	SCALE	5,3
	SCALE	4,0
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 61
	SCALE	6,0
	SCALE	2,13
	SCALE	4,11
	SCALE	3,10
	SCALE	3,9
	SCALE	4,8
	SCALE	3,7
	SCALE	3,6
	SCALE	1,4
	SCALE	2,3
	SCALE	9,0
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 62
	SCALE	6,0
	SCALE	1,8
	SCALE	2,14
	SCALE	3,11
	SCALE	3,10
	SCALE	3,9
	SCALE	4,8
	SCALE	3,7
	SCALE	3,6
	SCALE	2,4
	SCALE	2,2
	SCALE	2,1
	SCALE	6,0
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return
; list 63
	SCALE	6,0
	SCALE	1,8
	SCALE	2,15
	SCALE	2,12
	SCALE	2,11
	SCALE	3,10
	SCALE	2,9
	SCALE	4,8
	SCALE	2,7
	SCALE	2,6
	SCALE	2,5
	SCALE	2,3
	SCALE	2,1
	SCALE	8,0
	dc.w	BPLCON1,$0000
	dc.w	COPJMP1,$0000			; return

	ds.b	$60000-*

*----------------------------------------------------------------------------
* The logo: four planes in blocks of 32 KB, each one with
* 8 sizes of 320 * 100 pixels.
*----------------------------------------------------------------------------
LogoGfx:
	incbin	"data/logodata_logo.bin"	; 130304 bytes

	end
