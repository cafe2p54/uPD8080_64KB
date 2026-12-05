; MON8080.ASM -- Intel 8080 / 8251 ROM monitor for X8085
;
; Assemble (the /H switch selects Intel-HEX object output):
;     MON8080.ASM
;
; 8251 ports: 00H=data, 01H=status/command
; RxC and TxC: 153.6 kHz, asynchronous x16, 8N1 = 9600 baud
;
; ROM: 0000H-7FFFH (32KB).  RAM available to loaded/listed programs: 8000H-FFFFH.
; 87E0H-F7EFH is monitor workspace; the stack starts at 8800H and
; grows downward through the top of RAM (87FFH and below).
; This deliberately uses only ordinary X8085/8080 syntax: ORG, EQU, DB,
; labels, hexadecimal constants ending in H, and semicolon comments.

UARTDAT EQU	00H
UARTCTL EQU	01H
;ROMLOW  EQU	0000H	;
;ROMHIGH EQU	7FFFH	;
;RAMLOW  EQU	8000H	;
;RAMHIGH EQU	FFFFH	;
STACK   EQU	0FFFFH
CURADR  EQU	0FFE0H
CURHI   EQU	0FFE1H
ENDADR  EQU	0FFE2H
ENDHI   EQU	0FFE3H
RECCNT  EQU	0FFE4H
;RECSUM  EQU	0FFE5H
RECTYP  EQU	0FFE6H
LOADERR EQU	0FFE7H

;RST0	EQU	8000H
;RST1	EQU	8008H
;RST2	EQU	8010H
;RST3	EQU	8018H
;RST4	EQU	8020H
;RST5	EQU	8028H
;RST6	EQU	8030H
;RST7	EQU	8048H
;
;       ORG	0000H
;	JMP	RST0
;       ORG	0008H
;	JMP	RST1
;       ORG	0010H
;	JMP	RST2
;       ORG	0018H
;	JMP	RST3
;       ORG	0020H
;	JMP	RST4
;       ORG	0028H
;	JMP	RST5
;       ORG	0030H
;	JMP	RST6
;       ORG	0038H
;	JMP	RST7
;

 	ORG	0000H
START:  LXI	SP,STACK
        CALL	UINIT
        LXI	H,BANNER
        CALL	PUTS

MAIN:   LXI	H,COMMANDS
        CALL	PUTS
        LXI	H,PROMPT
        CALL	PUTS
        CALL	GETC
        MOV	B,A
        CALL	CRLF
        MOV	A,B
        CPI	6CH		;l:program load
        JZ	LOAD
        CPI	64H		;d:dump list
        JZ	LIST
        CPI	72H		;r:adress->run
        JZ	RUN
        LXI	H,BADCMD
        CALL	PUTS
        JMP	MAIN

;
;	SUBROUTINE 
;
; 8251 reset, then asynchronous x16 / 8 data bits / no parity / 1 stop,
; then enable transmitter, receiver, RTS and DTR.
UINIT:  MVI	A,000H	;dummy(state syncrnus) 
        OUT	UARTCTL
        OUT	UARTCTL
        OUT	UARTCTL
        MVI	A,040H	;internal reset
        OUT	UARTCTL
        MVI	A,04EH	;mode instruction
        OUT	UARTCTL
        MVI	A,027H	;command instruction
        OUT	UARTCTL
        RET

GETC:   CALL	GETNE
        PUSH	PSW
        CALL	PUTC
        POP	PSW
        RET

GETNE:  IN	UARTCTL	;status registor read
        ANI	02H
        JZ	GETNE	;wait
        IN	UARTDAT
        RET

PUTC:   PUSH	PSW
PUTCW:  IN	UARTCTL
        ANI	01H
        JZ	PUTCW
        POP	PSW
        OUT	UARTDAT
        RET

PUTS:   MOV	A,M
        ORA	A
        RZ
        CALL	PUTC
        INX	H
        JMP	PUTS

CRLF:   MVI	A,0DH
        CALL	PUTC
        MVI	A,0AH
        CALL	PUTC
        RET

; Read one hexadecimal digit, echoing it.  Return its value in A.
GETN:   CALL	GETC
        CPI	30H	;0-9
        JC	GETN
        CPI	3AH	;:-@
        JC	GNUM
        CPI	41H	;A-F
        JC	GETN
        CPI	47H	;G-`
        JC	GUP
        CPI	61H	;a-f
        JC	GETN
        CPI	67H	;g-
        JNC	GETN
        SUI	57H	;W
        RET
GUP:    SUI	37H	;
        RET
GNUM:   SUI	30H
        RET

; Read two / four(Adres) II hexadecimal digits.  GETW returns DE = word.
GETB:   CALL	GETN
        RLC
        RLC
        RLC
        RLC
        MOV	E,A
        CALL	GETN
        ORA	E
        RET

GETW:   CALL	GETB
        MOV	D,A
        CALL	GETB
        MOV	E,A
        RET

; Consume the rest of a command line.  This makes R wait for Enter after
; its four hexadecimal address digits (and accepts an optional trailing H).
GETEOL: CALL	GETC
        CPI	0DH
        RZ
        CPI	0AH
        RZ
        JMP	GETEOL

; Receive one transfer character without echoing it (9600 baud, 8N1).
;PGETC:  CALL	GETNE
;        PUSH	PSW
;        LHLD	DOTCNT
;        DCX	H
;        SHLD	DOTCNT
;        MOV	A,H
;        ORA	L
;        JNZ	PGETCR
;        LXI	H,DOTTIME
;        SHLD	DOTCNT
;        MVI	A,2EH
;        CALL	PUTC
;PGETCR: POP	PSW
;        RET

PGETN:  CALL	GETNE
        CPI	30H
        JC	PGETN
        CPI	3AH
        JC	PGNUM
        CPI	41H
        JC	PGETN
        CPI	47H
        JC	PGUP
        CPI	61H
        JC	PGETN
        CPI	67H
        JNC	PGETN
        SUI	57H
        RET
PGUP:   SUI	37H
        RET
PGNUM:  SUI	30H
        RET

PGETB:  CALL	PGETN
        RLC
        RLC
        RLC
        RLC
        MOV	E,A
        CALL	PGETN
        ORA	E
        RET

; Consume the CR/LF that terminates an Intel-HEX text line.
PGETEOL:CALL	GETNE
        CPI	0DH
        JZ	PGECR
        CPI	0AH
        JZ	PGEDONE
        JMP	PGETEOL
PGECR:  CALL	GETNE
PGEDONE:RET

; Output A as two upper-case hexadecimal characters.
PUTB:   PUSH	PSW
        RRC
        RRC
        RRC
        RRC
        CALL	PUTN
        POP	PSW
        CALL	PUTN
        RET
PUTN:   ANI	0FH
        CPI	0AH
        JC	PUTD
        ADI	37H
        JMP	PUTC
PUTD:   ADI	30H
        JMP	PUTC

; l -- receive an Intel-HEX transfer.  Errors are remembered, but no
; prompt or error is sent until the terminating type-01 record arrives.
; At 9600 baud / 8N1, 4800 received characters take about five seconds.
LOAD:   LXI	H,LOADMSG
        CALL	PUTS
        XRA	A
        STA	LOADERR
;        LXI	H,DOTTIME
;        SHLD	DOTCNT
LWAIT:  CALL	GETNE
        CPI	3AH
        JNZ	LWAIT
        CALL	PGETB
        STA	RECCNT
        MOV	C,A
        CALL	PGETB
        MOV	D,A
        MOV	A,C
        ADD	D
        MOV	C,A
        CALL	PGETB
        MOV	E,A
        MOV	A,C
        ADD	E
        MOV	C,A
        XCHG
        SHLD	CURADR
        XCHG
        CALL	PGETB
        STA	RECTYP
        MOV	D,A
        MOV	A,C
        ADD	D
        MOV	C,A
        LDA	RECTYP
        ORA	A
        JZ	LDATA
        CPI	01H
        JZ	LEOF
        MVI	A,01H
        STA	LOADERR
        JMP	LDISCARD
LDATA:  LDA	RECCNT
        MOV	B,A
LDLOOP: MOV	A,B
        ORA	A
        JZ	LCKSUM
        CALL	PGETB
        MOV	D,A
        MOV	A,C
        ADD	D
        MOV	C,A
        LHLD	CURADR
        MOV	A,H
        CPI	80H
        JC	LNOADDR
        CPI	88H
        JNC	LNOADDR
        CPI	87H
        JNZ	LSTORE
        MOV	A,L
        CPI	0E0H
        JNC	LNOADDR
LSTORE: MOV	A,D
        MOV	M,A
        JMP	LNEXTBYTE
LNOADDR:MVI	A,01H
        STA	LOADERR
LNEXTBYTE:
        INX	H
        SHLD	CURADR
        DCR	B
        JMP	LDLOOP

LCKSUM: CALL	PGETB
        MOV	D,A
        MOV	A,C
        ADD	D
        JZ	LNEXTREC
        MVI	A,01H
        STA	LOADERR
LNEXTREC:
        JMP	LWAIT

LDISCARD:
        LDA	RECCNT
        MOV	B,A
LDSLOOP:MOV	A,B
        ORA	A
        JZ	LDSUM
        CALL	PGETB
        MOV	D,A
        MOV	A,C
        ADD	D
        MOV	C,A
        DCR	B
        JMP	LDSLOOP
LDSUM:  CALL	PGETB
        MOV	D,A
        MOV	A,C
        ADD	D
        JZ	LNEXTREC
        MVI	A,01H
        STA	LOADERR
        JMP	LNEXTREC
LEOF:   LDA	RECCNT
        ORA	A
        JZ	LEOFC
        MVI	A,01H
        STA	LOADERR
        LDA	RECCNT
        MOV	B,A
LEOFSKIP:
        MOV	A,B
        ORA	A
        JZ	LEOFC
        CALL	PGETB
        MOV	D,A
        MOV	A,C
        ADD	D
        MOV	C,A
        DCR	B
        JMP	LEOFSKIP
LEOFC:  CALL	PGETB
        MOV	D,A
        MOV	A,C
        ADD	D
        JZ	LEFIN
        MVI	A,01H
        STA	LOADERR
LEFIN:  CALL	PGETEOL
        CALL	CRLF
        LDA	LOADERR
        ORA	A
        JZ	LEOK
        LXI	H,LOADFAIL
        CALL	PUTS
        JMP	MAIN
LEOK:   LXI	H,LOADOK
        CALL	PUTS
        JMP	MAIN

; L -- dump any inclusive 16-bit address range as "8000H: 00 11 ...".
; The input reader ignores spaces, '-' and trailing H, so both of these work:
; L 8000 87DF      L 8000H-87DFH
LIST:   LXI	H,LISTMSG
        CALL	PUTS
        CALL	GETRANGE
        JC	ARANGE
        CALL	GETEOL
        CALL	CRLF
;        LXI	H,LISTING
;        CALL	PUTS
;        CALL	CRLF
DNEXT:  CALL	ATEND
        JC	DEND
        LHLD	CURADR
        MOV	A,H
        CALL	PUTB
        MOV	A,L
        CALL	PUTB
        MVI	A,48H
        CALL	PUTC
        MVI	A,3AH
        CALL	PUTC
        MVI	A,20H
        CALL	PUTC
        MVI	B,10H
DOUT:   CALL	ATEND
        JC	DLINE
        LHLD	CURADR
        MOV	A,M
        CALL	PUTB
        MVI	A,20H
        CALL	PUTC
        INX	H
        SHLD	CURADR
        CALL	WRAPEND
        JC	DWRAP
        DCR	B
        JNZ	DOUT
DLINE:  CALL	CRLF
        JMP	DNEXT
DWRAP:  CALL	CRLF
;        JMP	MAIN
DEND:   JMP	MAIN


; Read start and end address.  GETW intentionally accepts the Tera Term
; forms "0000 FFFF" and "0000H-FFFFH".
GETRANGE:
        CALL	GETW
        XCHG
        SHLD	CURADR
        CALL	GETW
        XCHG
        SHLD	ENDADR
        CALL	RANGEOK
        RET

; Carry is set if CURADR is past ENDADR.
ATEND:  LHLD	CURADR
        XCHG
        LHLD	ENDADR
        MOV	A,D
        CMP	H
        JC	ANO
        JNZ	AYES
        MOV	A,E
        CMP	L
        JC	ANO
        JZ	ANO
AYES:   STC
        RET
ANO:    ORA A
        RET

; Return A = min(16, ENDADR-CURADR+1).  Call only when range is nonempty.
RECLEN: LHLD	ENDADR
        XCHG
        LHLD	CURADR
        MOV	A,E
        SUB	L
        MOV	E,A
        MOV	A,D
        SBB	H
        MOV	D,A
        CPI	0FFH
        JNZ	RLINX
        MOV	A,E
        CPI	0FFH
        JZ	RL16
RLINX:
        INX	D
        MOV	A,D
        ORA	A
        JNZ	RL16
        MOV	A,E
        CPI	10H
        JNC	RL16
        RET
RL16:   MVI	A,10H
        RET

; Verify CURADR <= ENDADR for an inclusive 16-bit range.
RANGEOK:LHLD	CURADR
        XCHG
        LHLD	ENDADR
        MOV	A,D
        CMP	H
        JC	RKC
        JNZ	RKO
        MOV	A,E
        CMP	L
        JC	RKC
        JZ	RKC
RKO:    STC
        RET
RKC:    ORA	A
        RET

; Carry is set only after processing address FFFFH as the end address.
; It prevents FFFFH + 1 from wrapping to 0000H and restarting a full dump.
WRAPEND:
        MOV	A,H
        ORA	L
        JNZ	WENO
        LDA	ENDHI
        CPI	0FFH
        JNZ	WENO
        LDA	ENDADR
        CPI	0FFH
        JNZ	WENO
        STC
        RET
WENO:   ORA	A
        RET

; R -- directly transfer control; the user program cannot RET to this monitor.
RUN:    LXI	H,RUNMSG
        CALL	PUTS
        CALL	GETW
        CALL	GETEOL
        XCHG
        SHLD	CURADR
        LHLD	CURADR
        MOV	A,H
        CPI	80H
        JC	ARANGE
        CPI	88H
        JNC	ARANGE
        CPI	87H
        JNZ	RGO
        MOV	A,L
        CPI	0E0H
        JNC	ARANGE
RGO:    CALL	CRLF
        LXI	H,RUNNING
        CALL	PUTS
        CALL	CRLF
        LHLD	CURADR
        PCHL

;LRANGE: LXI	H,RANGEMSG
ARANGE: LXI	H,LOADFAIL
        CALL	PUTS
        JMP	MAIN
;RRANGE: LXI	H,RANGEMSG
;RRANGE: LXI	H,LOADFAIL
;        CALL	PUTS
;        JMP	MAIN

;COMMANDS:	DB	'L=HEX LOAD D=DUMP R=RUN',0DH,0AH,00H
;LOADMSG:	DB	'SEND INTEL HEX FILE:',0DH,0AH,00H
;LOADOK:		DB	'LOAD OK',0DH,0AH,00H
;LOADFAIL:	DB	'LOAD ERROR',0DH,0AH,00H
;RANGEMSG:	DB	'ADDRESS RANGE ERROR',0DH,0AH,00H

BANNER: 	DB	0DH,0AH,'8080 MONITOR',0DH,0AH,00H
COMMANDS:	DB	'L=LOAD D=DUMP R=RUN',0DH,0AH,00H
PROMPT: 	DB	'>',00H
LOADMSG:	DB	'SEND HEX FILE',0DH,0AH,00H
LOADOK:		DB	'OK',0DH,0AH,00H
LOADFAIL:	DB	'ERROR',0DH,0AH,00H
LISTMSG:	DB	'START END:',00H
LISTING:	DB	'LIST',00H
RUNMSG: 	DB	'ADDRESS:',00H
RUNNING:	DB	'RUN',00H
BADCMD: 	DB	'INVALID COMMAND',0DH,0AH,00H
EOFLINE:	DB	':00000001FF',0DH,0AH,00H

        END
