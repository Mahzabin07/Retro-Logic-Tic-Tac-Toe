;=========================================
; TIC TAC TOE — COMPLETELY CORRECTED for LM041L
;=========================================
; HARDWARE CONNECTIONS:
; LCD RS       : P0.0
; LCD RW       : P0.1  
; LCD EN       : P0.2
; LCD Data     : P1.0-P1.7
; Keypad Rows  : P3.0-P3.3 (outputs)
; Keypad Cols  : P2.0-P2.3 (inputs with 10k pull-ups to VCC)
;=========================================

; LCD Control Pins
RS      EQU P0.0
RW      EQU P0.1
EN      EQU P0.2

; Game Variables
BOARD    EQU 50H        ; 9 bytes: 50H-58H
MOVES    EQU 61H
STATE    EQU 62H
TEMP     EQU 63H
INDEX    EQU 64H
KEY_CODE EQU 67H
KEY_TEMP EQU 68H

; Game Constants
EMPTY   EQU 20H         ; ' '
XMARK   EQU 58H         ; 'X'
OMARK   EQU 4FH         ; 'O'

; LM041L 4-line DDRAM addresses
LINE1   EQU 80H         ; Row 1
LINE2   EQU 0A0H        ; Row 2
LINE3   EQU 0C0H        ; Row 3
LINE4   EQU 0E0H        ; Row 4

        ORG 0000H
        LJMP START

;=========================================
START:
        MOV  SP, #70H
        
        ; Initialize ports
        MOV  P0, #00H      ; LCD control as outputs
        MOV  P1, #00H      ; LCD data as outputs
        MOV  P2, #0FFH     ; Keypad columns as inputs with pull-ups
        MOV  P3, #0FFH     ; All rows high initially
        
        ; Longer power-on wait for LCD
        MOV  R0, #200
PWAIT:  LCALL DELAY_MS
        DJNZ R0, PWAIT

        LCALL LCD_INIT
        LCALL SHOW_TITLE
        LCALL INIT_GAME

MAIN_LOOP:
        LCALL DISPLAY_BOARD
        LCALL PLAYER_INPUT
        LCALL CHECK_GAME
        MOV   A, STATE
        JZ    ML1
        LJMP  GAME_OVER
ML1:
        LCALL AI_MOVE
        LCALL CHECK_GAME
        MOV   A, STATE
        JZ    ML2
        LJMP  GAME_OVER
ML2:
        LJMP  MAIN_LOOP

;=========================================
INIT_GAME:
        MOV  R0, #BOARD
        MOV  R7, #9
CLR_B:  MOV  @R0, #EMPTY
        INC  R0
        DJNZ R7, CLR_B
        MOV  MOVES, #0
        MOV  STATE, #0
        RET

;=========================================
SHOW_TITLE:
        MOV  A, #LINE1
        LCALL LCD_CMD
        MOV  DPTR, #MSG_TITLE
        LCALL LCD_STRING
        RET

;=========================================
DISPLAY_BOARD:
        ; Line 2: cells 0,1,2
        MOV  A, #LINE2
        LCALL LCD_CMD
        MOV  R0, #BOARD
        MOV  A, @R0
        LCALL LCD_DATA
        MOV  A, #'|'
        LCALL LCD_DATA
        INC  R0
        MOV  A, @R0
        LCALL LCD_DATA
        MOV  A, #'|'
        LCALL LCD_DATA
        INC  R0
        MOV  A, @R0
        LCALL LCD_DATA

        ; Line 3: cells 3,4,5
        MOV  A, #LINE3
        LCALL LCD_CMD
        INC  R0
        MOV  A, @R0
        LCALL LCD_DATA
        MOV  A, #'|'
        LCALL LCD_DATA
        INC  R0
        MOV  A, @R0
        LCALL LCD_DATA
        MOV  A, #'|'
        LCALL LCD_DATA
        INC  R0
        MOV  A, @R0
        LCALL LCD_DATA

        ; Line 4: cells 6,7,8
        MOV  A, #LINE4
        LCALL LCD_CMD
        INC  R0
        MOV  A, @R0
        LCALL LCD_DATA
        MOV  A, #'|'
        LCALL LCD_DATA
        INC  R0
        MOV  A, @R0
        LCALL LCD_DATA
        MOV  A, #'|'
        LCALL LCD_DATA
        INC  R0
        MOV  A, @R0
        LCALL LCD_DATA
        RET

;=========================================
; PLAYER_INPUT - ONLY accepts keys 1-9
;=========================================
PLAYER_INPUT:
WAIT_KEY:
        LCALL KEYPAD_SCAN
        CJNE  A, #0FFH, GOT_KEY
        SJMP  WAIT_KEY

GOT_KEY:
        MOV   KEY_TEMP, A
        LCALL DEBOUNCE_DELAY
        
        ; Confirm key press
        LCALL KEYPAD_SCAN
        CJNE  A, KEY_TEMP, WAIT_KEY
        
        ; Check if key is 1-9
        MOV  A, KEY_TEMP
        CJNE A, #1, CK2
        SJMP VALID_KEY
CK2:    CJNE A, #2, CK3
        SJMP VALID_KEY
CK3:    CJNE A, #3, CK4
        SJMP VALID_KEY
CK4:    CJNE A, #4, CK5
        SJMP VALID_KEY
CK5:    CJNE A, #5, CK6
        SJMP VALID_KEY
CK6:    CJNE A, #6, CK7
        SJMP VALID_KEY
CK7:    CJNE A, #7, CK8
        SJMP VALID_KEY
CK8:    CJNE A, #8, CK9
        SJMP VALID_KEY
CK9:    CJNE A, #9, WAIT_KEY   ; Not 1-9, ignore

VALID_KEY:
        DEC   A                  ; Convert 1-9 to 0-8
        MOV   INDEX, A
        ADD   A, #BOARD
        MOV   R0, A
        MOV   A, @R0
        CJNE  A, #EMPTY, WAIT_KEY   ; Cell taken?
        
        MOV   @R0, #XMARK        ; Place X
        INC   MOVES

        ; Wait for key release
WAIT_REL:
        LCALL KEYPAD_SCAN
        CJNE  A, #0FFH, WAIT_REL
        LCALL DEBOUNCE_DELAY
        RET

;=========================================
; KEYPAD_SCAN - Returns 1-9 or FFH
;=========================================
KEYPAD_SCAN:
        MOV  P2, #0FFH      ; Enable internal pull-ups
        
        ; Scan Row 0 (keys 1,2,3,A)
        MOV  P3, #0FEH      ; P3.0 low only
        LCALL SIGNAL_DELAY
        MOV  A, P2
        ANL  A, #0FH
        CPL  A
        ANL  A, #0FH
        JNZ  CHECK_ROW0

        ; Scan Row 1 (keys 4,5,6,B)
        MOV  P3, #0FDH      ; P3.1 low only
        LCALL SIGNAL_DELAY
        MOV  A, P2
        ANL  A, #0FH
        CPL  A
        ANL  A, #0FH
        JNZ  CHECK_ROW1

        ; Scan Row 2 (keys 7,8,9,C)
        MOV  P3, #0FBH      ; P3.2 low only
        LCALL SIGNAL_DELAY
        MOV  A, P2
        ANL  A, #0FH
        CPL  A
        ANL  A, #0FH
        JNZ  CHECK_ROW2

        ; Scan Row 3 (keys *,0,#,D) - all ignored
        MOV  P3, #0F7H      ; P3.3 low only
        LCALL SIGNAL_DELAY
        MOV  A, P2
        ANL  A, #0FH
        CPL  A
        ANL  A, #0FH
        JNZ  IGNORE_ROW3

        ; No key pressed
        MOV  P3, #0FFH
        MOV  A, #0FFH
        RET

CHECK_ROW0:
        MOV  P3, #0FFH
        JB   ACC.0, R0C1
        MOV  A, #1
        RET
R0C1:   JB   ACC.1, R0C2
        MOV  A, #2
        RET
R0C2:   JB   ACC.2, R0C3
        MOV  A, #3
        RET
R0C3:   MOV  A, #0FFH       ; Ignore 'A'
        RET

CHECK_ROW1:
        MOV  P3, #0FFH
        JB   ACC.0, R1C1
        MOV  A, #4
        RET
R1C1:   JB   ACC.1, R1C2
        MOV  A, #5
        RET
R1C2:   JB   ACC.2, R1C3
        MOV  A, #6
        RET
R1C3:   MOV  A, #0FFH       ; Ignore 'B'
        RET

CHECK_ROW2:
        MOV  P3, #0FFH
        JB   ACC.0, R2C1
        MOV  A, #7
        RET
R2C1:   JB   ACC.1, R2C2
        MOV  A, #8
        RET
R2C2:   JB   ACC.2, R2C3
        MOV  A, #9
        RET
R2C3:   MOV  A, #0FFH       ; Ignore 'C'
        RET

IGNORE_ROW3:
        MOV  P3, #0FFH
        MOV  A, #0FFH        ; Ignore all row 3 keys
        RET

;=========================================
; Delay Routines
;=========================================
SIGNAL_DELAY:
        MOV  R4, #50
SD1:    NOP
        NOP
        NOP
        DJNZ R4, SD1
        RET

DEBOUNCE_DELAY:
        MOV  R5, #50
DD1:    MOV  R6, #100
DD2:    DJNZ R6, DD2
        DJNZ R5, DD1
        RET

;=========================================
; AI_MOVE - Simple AI opponent
;=========================================
AI_MOVE:
        ; Try to win with O
        MOV  A, #OMARK
        LCALL FIND_LINE
        JNC  AI_DONE

        ; Block player's X win
        MOV  A, #XMARK
        LCALL FIND_LINE
        JNC  AI_DONE

        ; Take centre
        MOV  R0, #BOARD+4
        MOV  A,  @R0
        CJNE A, #EMPTY, AI_CORNER
        MOV  @R0, #OMARK
        INC  MOVES
        RET

AI_CORNER:
        ; Try corners 0,2,6,8
        MOV  R0, #BOARD+0
        MOV  A,  @R0
        CJNE A, #EMPTY, AC2
        MOV  @R0, #OMARK
        INC  MOVES
        RET
AC2:    MOV  R0, #BOARD+2
        MOV  A,  @R0
        CJNE A, #EMPTY, AC3
        MOV  @R0, #OMARK
        INC  MOVES
        RET
AC3:    MOV  R0, #BOARD+6
        MOV  A,  @R0
        CJNE A, #EMPTY, AC4
        MOV  @R0, #OMARK
        INC  MOVES
        RET
AC4:    MOV  R0, #BOARD+8
        MOV  A,  @R0
        CJNE A, #EMPTY, AI_ANY
        MOV  @R0, #OMARK
        INC  MOVES
        RET

AI_ANY:
        ; Take any empty cell
        MOV  R0, #BOARD
        MOV  R7, #9
AIS:    MOV  A,  @R0
        CJNE A, #EMPTY, AIN
        MOV  @R0, #OMARK
        INC  MOVES
        RET
AIN:    INC  R0
        DJNZ R7, AIS
AI_DONE:
        RET

;=========================================
FIND_LINE:
        MOV  TEMP, A
        MOV  DPTR, #WIN_TABLE
        MOV  R6,   #8
FL_LP:  CLR  A
        MOVC A, @A+DPTR
        MOV  R1, A
        INC  DPTR
        CLR  A
        MOVC A, @A+DPTR
        MOV  R2, A
        INC  DPTR
        CLR  A
        MOVC A, @A+DPTR
        MOV  R3, A
        INC  DPTR

        MOV  A, R1
        ADD  A, #BOARD
        MOV  R0, A
        MOV  A, @R0
        CJNE A, TEMP, FL_SK

        MOV  A, R2
        ADD  A, #BOARD
        MOV  R0, A
        MOV  A, @R0
        CJNE A, TEMP, FL_SK

        MOV  A, R3
        ADD  A, #BOARD
        MOV  R0, A
        MOV  A, @R0
        CJNE A, #EMPTY, FL_SK

        MOV  @R0, #OMARK
        INC  MOVES
        CLR  C
        RET
FL_SK:  DJNZ R6, FL_LP
        SETB C
        RET

;=========================================
CHECK_GAME:
        MOV  A, #XMARK
        LCALL CHECK_WIN
        JNC  XW
        MOV  A, #OMARK
        LCALL CHECK_WIN
        JNC  OW
        MOV  A, MOVES
        CJNE A, #9, CG_NO
        MOV  STATE, #3        ; Draw
        RET
CG_NO:  MOV  STATE, #0        ; Game continues
        RET
XW:     MOV  STATE, #1        ; X wins
        RET
OW:     MOV  STATE, #2        ; O wins
        RET

;=========================================
CHECK_WIN:
        MOV  TEMP, A
        MOV  DPTR, #WIN_TABLE
        MOV  R6,   #8
CW_LP:  CLR  A
        MOVC A, @A+DPTR
        MOV  R1, A
        INC  DPTR
        CLR  A
        MOVC A, @A+DPTR
        MOV  R2, A
        INC  DPTR
        CLR  A
        MOVC A, @A+DPTR
        MOV  R3, A
        INC  DPTR

        MOV  A, R1
        ADD  A, #BOARD
        MOV  R0, A
        MOV  A, @R0
        CJNE A, TEMP, CW_SK
        MOV  A, R2
        ADD  A, #BOARD
        MOV  R0, A
        MOV  A, @R0
        CJNE A, TEMP, CW_SK
        MOV  A, R3
        ADD  A, #BOARD
        MOV  R0, A
        MOV  A, @R0
        CJNE A, TEMP, CW_SK
        CLR  C
        RET
CW_SK:  DJNZ R6, CW_LP
        SETB C
        RET

;=========================================
GAME_OVER:
        MOV  A, #LINE1
        LCALL LCD_CMD
        MOV  A, STATE
        CJNE A, #1, GO_O
        MOV  DPTR, #MSG_X
        SJMP GO_PR
GO_O:   CJNE A, #2, GO_D
        MOV  DPTR, #MSG_O
        SJMP GO_PR
GO_D:   MOV  DPTR, #MSG_DRAW
GO_PR:  LCALL LCD_STRING
        SJMP $

;=========================================
; LCD ROUTINES - CORRECTED for LM041L
;=========================================
LCD_INIT:
        ; Initial delay
        MOV  R0, #50
LI_WAIT:LCALL DELAY_MS
        DJNZ R0, LI_WAIT

        ; Function set sequence for 4-line LCD
        MOV  A, #30H
        LCALL LCD_CMD
        LCALL DELAY_MS

        MOV  A, #30H
        LCALL LCD_CMD
        LCALL DELAY_MS

        MOV  A, #30H
        LCALL LCD_CMD
        LCALL DELAY_MS

        MOV  A, #38H      ; 8-bit, 2 lines (for 4-line LCD)
        LCALL LCD_CMD
        LCALL DELAY_MS

        MOV  A, #08H      ; Display off
        LCALL LCD_CMD
        LCALL DELAY_MS

        MOV  A, #01H      ; Clear display
        LCALL LCD_CMD
        LCALL DELAY_MS
        LCALL DELAY_MS    ; Extra delay for clear

        MOV  A, #06H      ; Entry mode
        LCALL LCD_CMD
        LCALL DELAY_MS

        MOV  A, #0CH      ; Display on, cursor off
        LCALL LCD_CMD
        LCALL DELAY_MS
        RET

LCD_CMD:
        MOV  P1, A         ; Put data on P1
        CLR  RS            ; RS=0 for command
        CLR  RW            ; RW=0 for write
        SETB EN            ; Enable high
        LCALL PULSE_DLY
        CLR  EN            ; Enable low
        LCALL DELAY_MS
        RET

LCD_DATA:
        MOV  P1, A         ; Put data on P1
        SETB RS            ; RS=1 for data
        CLR  RW            ; RW=0 for write
        SETB EN            ; Enable high
        LCALL PULSE_DLY
        CLR  EN            ; Enable low
        LCALL DELAY_MS
        RET

LCD_STRING:
        CLR  A
        MOVC A, @A+DPTR
        JZ   LS_END
        LCALL LCD_DATA
        INC  DPTR
        SJMP LCD_STRING
LS_END: RET

PULSE_DLY:
        NOP
        NOP
        NOP
        NOP
        NOP
        RET

DELAY_MS:
        MOV  R5, #250
DM1:    MOV  R4, #2
DM2:    DJNZ R4, DM2
        DJNZ R5, DM1
        RET

;=========================================
; WIN TABLE and Messages
;=========================================
WIN_TABLE:
        DB 0,1,2    ; Row 1
        DB 3,4,5    ; Row 2
        DB 6,7,8    ; Row 3
        DB 0,3,6    ; Col 1
        DB 1,4,7    ; Col 2
        DB 2,5,8    ; Col 3
        DB 0,4,8    ; Diagonal \
        DB 2,4,6    ; Diagonal /

MSG_TITLE: DB "  TIC TAC TOE ",0
MSG_X:     DB "  X WINS!     ",0
MSG_O:     DB "  O WINS!     ",0
MSG_DRAW:  DB "  DRAW!       ",0

        END