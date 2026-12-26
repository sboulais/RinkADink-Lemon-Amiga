*----------------------------------------------------------------------------
* hardware.i - custom chip registers, CIA registers and exception vectors
*
* All the parts keep $dff000 in a6, so the registers are plain offsets.
*----------------------------------------------------------------------------

CUSTOM		equ	$dff000		; custom chip base

BLTDDAT		equ	$000		; blitter result, early read
DMACONR		equ	$002		; DMA control, read (bit 14: blitter busy)
VPOSR		equ	$004		; beam position: bit 8 of the line, chip ID
VHPOSR		equ	$006		; beam position: line, column
DSKDATR		equ	$008
JOY0DAT		equ	$00a		; mouse counters
JOY1DAT		equ	$00c
CLXDAT		equ	$00e		; collision data
ADKCONR		equ	$010		; audio and disk control, read
POT0DAT		equ	$012
POT1DAT		equ	$014
POTGOR		equ	$016		; bit 10: right mouse button
SERDATR		equ	$018		; serial port, read
DSKBYTR		equ	$01a		; disk byte and status
INTENAR		equ	$01c		; interrupt enable, read
INTREQR		equ	$01e		; interrupt requests, read
DSKPTH		equ	$020		; disk DMA pointer
DSKPT		equ	$020		; both halves, for move.l
DSKPTL		equ	$022
DSKLEN		equ	$024		; disk DMA length and direction, write twice to start
VPOSW		equ	$02a
VHPOSW		equ	$02c
COPCON		equ	$02e		; copper danger bit
POTGO		equ	$034		; pot port control
BLTCON0		equ	$040		; A shift, channels, minterm
BLTCON1		equ	$042		; B shift, fill, line and direction flags
BLTAFWM		equ	$044		; mask of the first word of A
BLTALWM		equ	$046		; mask of the last word of A
BLTCPTH		equ	$048
BLTCPT		equ	$048		; both halves, for move.l
BLTCPTL		equ	$04a
BLTBPTH		equ	$04c
BLTBPT		equ	$04c		; both halves, for move.l
BLTBPTL		equ	$04e
BLTAPTH		equ	$050
BLTAPT		equ	$050		; both halves, for move.l
BLTAPTL		equ	$052
BLTDPTH		equ	$054
BLTDPT		equ	$054		; both halves, for move.l
BLTDPTL		equ	$056
BLTSIZE		equ	$058		; height<<6+width in words, starts the blitter
BLTCMOD		equ	$060
BLTBMOD		equ	$062
BLTAMOD		equ	$064
BLTDMOD		equ	$066
BLTCDAT		equ	$070		; channel C data
BLTBDAT		equ	$072		; channel B data
BLTADAT		equ	$074		; channel A data
DENISEID	equ	$07c		; Denise/Lisa identification
DSKSYNC		equ	$07e		; disk sync word
COP1LCH		equ	$080		; copper list 1
COP1LC		equ	$080		; both halves, for move.l
COP1LCL		equ	$082
COP2LCH		equ	$084		; copper list 2
COP2LC		equ	$084		; both halves, for move.l
COP2LCL		equ	$086
COPJMP1		equ	$088		; restart the copper at list 1
COPJMP2		equ	$08a		; restart the copper at list 2
DIWSTRT		equ	$08e		; display window start
DIWSTOP		equ	$090		; display window stop
DDFSTRT		equ	$092		; bitplane fetch start
DDFSTOP		equ	$094		; bitplane fetch stop
DMACON		equ	$096		; DMA control, write
CLXCON		equ	$098		; collision control
INTENA		equ	$09a		; interrupt enable, write
INTREQ		equ	$09c		; interrupt requests, write
ADKCON		equ	$09e		; audio and disk control, write
AUD0LCH		equ	$0a0
AUD0LC		equ	$0a0		; both halves, for move.l
AUD0LCL		equ	$0a2
AUD0LEN		equ	$0a4
AUD0PER		equ	$0a6
AUD0VOL		equ	$0a8
AUD0DAT		equ	$0aa
AUD1LCH		equ	$0b0
AUD1LC		equ	$0b0		; both halves, for move.l
AUD1LCL		equ	$0b2
AUD1LEN		equ	$0b4
AUD1PER		equ	$0b6
AUD1VOL		equ	$0b8
AUD1DAT		equ	$0ba
AUD2LCH		equ	$0c0
AUD2LC		equ	$0c0		; both halves, for move.l
AUD2LCL		equ	$0c2
AUD2LEN		equ	$0c4
AUD2PER		equ	$0c6
AUD2VOL		equ	$0c8
AUD2DAT		equ	$0ca
AUD3LCH		equ	$0d0
AUD3LC		equ	$0d0		; both halves, for move.l
AUD3LCL		equ	$0d2
AUD3LEN		equ	$0d4
AUD3PER		equ	$0d6
AUD3VOL		equ	$0d8
AUD3DAT		equ	$0da
BPL1PTH		equ	$0e0
BPL1PT		equ	$0e0		; both halves, for move.l
BPL1PTL		equ	$0e2
BPL2PTH		equ	$0e4
BPL2PT		equ	$0e4		; both halves, for move.l
BPL2PTL		equ	$0e6
BPL3PTH		equ	$0e8
BPL3PT		equ	$0e8		; both halves, for move.l
BPL3PTL		equ	$0ea
BPL4PTH		equ	$0ec
BPL4PT		equ	$0ec		; both halves, for move.l
BPL4PTL		equ	$0ee
BPL5PTH		equ	$0f0
BPL5PT		equ	$0f0		; both halves, for move.l
BPL5PTL		equ	$0f2
BPL6PTH		equ	$0f4
BPL6PT		equ	$0f4		; both halves, for move.l
BPL6PTL		equ	$0f6
BPLCON0		equ	$100		; number of bitplanes, modes
BPLCON1		equ	$102		; horizontal scroll
BPLCON2		equ	$104		; priorities
BPLCON3		equ	$106		; AGA only
BPL1MOD		equ	$108		; modulo of the odd planes
BPL2MOD		equ	$10a		; modulo of the even planes
BPLCON4		equ	$10c		; AGA only
BPL1DAT		equ	$110
BPL2DAT		equ	$112
BPL3DAT		equ	$114
BPL4DAT		equ	$116
BPL5DAT		equ	$118
BPL6DAT		equ	$11a
SPR0PTH		equ	$120
SPR0PT		equ	$120		; both halves, for move.l
SPR0PTL		equ	$122
SPR1PTH		equ	$124
SPR1PT		equ	$124		; both halves, for move.l
SPR1PTL		equ	$126
SPR2PTH		equ	$128
SPR2PT		equ	$128		; both halves, for move.l
SPR2PTL		equ	$12a
SPR3PTH		equ	$12c
SPR3PT		equ	$12c		; both halves, for move.l
SPR3PTL		equ	$12e
SPR4PTH		equ	$130
SPR4PT		equ	$130		; both halves, for move.l
SPR4PTL		equ	$132
SPR5PTH		equ	$134
SPR5PT		equ	$134		; both halves, for move.l
SPR5PTL		equ	$136
SPR6PTH		equ	$138
SPR6PT		equ	$138		; both halves, for move.l
SPR6PTL		equ	$13a
SPR7PTH		equ	$13c
SPR7PT		equ	$13c		; both halves, for move.l
SPR7PTL		equ	$13e
SPR0POS		equ	$140
SPR0CTL		equ	$142
SPR0DATA	equ	$144
SPR0DATB	equ	$146
SPR1POS		equ	$148
SPR1CTL		equ	$14a
SPR1DATA	equ	$14c
SPR1DATB	equ	$14e
SPR2POS		equ	$150
SPR2CTL		equ	$152
SPR2DATA	equ	$154
SPR2DATB	equ	$156
SPR3POS		equ	$158
SPR3CTL		equ	$15a
SPR3DATA	equ	$15c
SPR3DATB	equ	$15e
SPR4POS		equ	$160
SPR4CTL		equ	$162
SPR4DATA	equ	$164
SPR4DATB	equ	$166
SPR5POS		equ	$168
SPR5CTL		equ	$16a
SPR5DATA	equ	$16c
SPR5DATB	equ	$16e
SPR6POS		equ	$170
SPR6CTL		equ	$172
SPR6DATA	equ	$174
SPR6DATB	equ	$176
SPR7POS		equ	$178
SPR7CTL		equ	$17a
SPR7DATA	equ	$17c
SPR7DATB	equ	$17e
COLOR00		equ	$180
COLOR01		equ	$182
COLOR02		equ	$184
COLOR03		equ	$186
COLOR04		equ	$188
COLOR05		equ	$18a
COLOR06		equ	$18c
COLOR07		equ	$18e
COLOR08		equ	$190
COLOR09		equ	$192
COLOR10		equ	$194
COLOR11		equ	$196
COLOR12		equ	$198
COLOR13		equ	$19a
COLOR14		equ	$19c
COLOR15		equ	$19e
COLOR16		equ	$1a0
COLOR17		equ	$1a2
COLOR18		equ	$1a4
COLOR19		equ	$1a6
COLOR20		equ	$1a8
COLOR21		equ	$1aa
COLOR22		equ	$1ac
COLOR23		equ	$1ae
COLOR24		equ	$1b0
COLOR25		equ	$1b2
COLOR26		equ	$1b4
COLOR27		equ	$1b6
COLOR28		equ	$1b8
COLOR29		equ	$1ba
COLOR30		equ	$1bc
COLOR31		equ	$1be
FMODE		equ	$1fc		; AGA only: fetch mode

; CIA A has the odd addresses, CIA B the even ones

CIABPRA		equ	$bfd000		; serial and parallel control lines
CIABPRB		equ	$bfd100		; drive motor, select, side, direction, step
CIABTALO	equ	$bfd400		; timer A, low byte
CIABTAHI	equ	$bfd500		; timer A, high byte
CIABTBLO	equ	$bfd600		; timer B, low byte
CIABTBHI	equ	$bfd700		; timer B, high byte
CIABICR		equ	$bfdd00		; interrupt control
CIABCRA		equ	$bfde00		; timer A control
CIABCRB		equ	$bfdf00		; timer B control
CIAAPRA		equ	$bfe001		; 6: left button, 5: drive ready, 4: track 0, 3: protected, 2: disk changed
CIAATALO	equ	$bfe401		; timer A, low byte
CIAATAHI	equ	$bfe501		; timer A, high byte
CIAATBLO	equ	$bfe601		; timer B, low byte
CIAATBHI	equ	$bfe701		; timer B, high byte
CIAASDR		equ	$bfec01		; keyboard
CIAAICR		equ	$bfed01		; interrupt control
CIAACRA		equ	$bfee01		; timer A control
CIAACRB		equ	$bfef01		; timer B control

; 68000 exception vectors

VEC_BUSERR	equ	$08
VEC_ADDRERR	equ	$0c
VEC_ILLEGAL	equ	$10
VEC_LEVEL1	equ	$64
VEC_LEVEL2	equ	$68
VEC_LEVEL3	equ	$6c
VEC_LEVEL4	equ	$70
VEC_LEVEL5	equ	$74
VEC_LEVEL6	equ	$78
VEC_LEVEL7	equ	$7c
VEC_TRAP0	equ	$80
