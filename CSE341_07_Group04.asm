; MEMORY HEIST 4.4 | 8086 DOS EXE | 80 x 25 color text
; WASD select, 1..5 ADD/SUB/XOR/AND/NOT, P save, R restore, U unlock, Q quit.
; B/C or click BX/CX to copy AX. T or click DX to reset operands.
; E switches between the original memory operations and register operations.
; 6/7/8/9 select AX/BX/CX/DX as destination. F/G/H/J select source.
; V MOV destination,source. L loads the destination. K stores it to a red cell.
; Register mode keeps all four registers independent during navigation.
; The displayed segment and offset belong to the game, not to DS or DX.
; Each level has 3 restores. PUSH saves a full snapshot on a software LIFO.
; Level 1 has 4 repairs. Level 2 adds offset 14h. Level 3 adds 08h as well.
; Speed rule: only redraw what changed. SCREEN OFFSET = row*160 + col*2

.MODEL SMALL
.STACK 100H

.DATA
    str_title    DB '  MEMORY HEIST v4.4 - VIRTUAL MEMORY PUZZLE (emu8086) ', 0
    str_map_hdr  DB '[ VIRTUAL MEMORY MAP (----:0000 - 001E) ]', 0
    str_reg_hdr  DB '[ LIVE REGISTERS ]', 0
    str_flg_hdr  DB '[ FLAGS ]', 0
    str_stat_hdr DB '[ MISSION STATUS ]', 0
    str_inst_hdr DB '[ INSTRUCTIONS - Click or Press Key ]', 0
    btn_text     DB '  ADD  '
                 DB '  SUB  '
                 DB '  XOR  '
                 DB '  AND  '
                 DB '  NOT  '
                 DB ' PUSH  '
                 DB '  POP  '
                 DB ' UNLK  '
                 DB ' QUIT  '
    btn_attr     DB 30H,30H,30H,30H,30H,0E0H,0E0H,0A0H,0CFH
    btn_no       DB 0
    btn_color    DB 0
    held_btn     DB 0FFH

    str_ax       DB 'AX:', 0
    str_bx       DB 'BX:', 0
    str_cx       DB 'CX:', 0
    str_dx       DB 'DX:', 0
    str_tgt      DB 'TGT:', 0
    str_zf       DB 'ZF:', 0
    str_cf       DB 'CF:', 0
    str_sf       DB 'SF:', 0
    str_of       DB 'OF:', 0
    str_hp       DB 'HP   :', 0
    str_mv       DB 'MOVES:', 0
    str_sc       DB 'SCORE:', 0
    str_rc       DB 'RECOV:', 0

    str_leg1     DB 'GRN=Safe  RED=Corrupt  CYN=Fixed  YEL=Lock  MAG=Trap  <=Selected', 0
    str_msg_ready DB 'WASD | 1-5 ops | P save R undo U unlock Q quit | B/C copy M/N store T reset', 0
    str_msg_win   DB 'VICTORY! All corrupted blocks recovered! Press any key...', 0
    str_msg_lose  DB 'MISSION FAILED! Out of HP or Moves. Press any key...', 0
    str_msg_rec   DB 'SUCCESS! Block recovered! +100 Score.', 0
    str_msg_trap  DB 'TRAP TRIGGERED! Memory glitch! -1 HP, -1 move.', 0
    str_msg_lock  DB 'BLOCK LOCKED! Click [UNLK] to decode address first.', 0
    str_msg_chk   DB 'Checkpoint saved (PUSH).', 0
    str_msg_pop   DB 'Checkpoint restored (POP).', 0
    str_msg_nochk DB 'NO CHECKPOINT available to restore!', 0
    str_msg_full  DB 'CHECKPOINT STACK FULL (Max 3).', 0
    str_msg_next  DB 'LEVEL CLEARED! Next level started.', 0
    str_msg_nolk  DB 'This block is not locked.', 0

    str_protect  DB 'Choose a red corrupted word. Other words are read-only.', 0
    str_bonus    DB 'Bonus lock solved! +25 points.', 0
    str_reset    DB 'Reset BX=00FF, CX=000F, DX=0001.', 0
    str_copy     DB 'Operand copied from AX. Press T to reset operands.', 0
    str_no       DB 'No restores left in this level.', 0
    str_bad      DB 'Wrong physical address. One move used. Try again with UNLK.', 0
    str_ok       DB 'Unlocked! Repair the red word to earn 100 points.', 0
    str_quit     DB 'Mission ended. Press any key to exit.', 0
    str_lv1      DB 'Locks optional        ', 0
    str_lv2      DB 'Repair lock 14h       ', 0
    str_lv3      DB 'Repair locks 08h + 14h', 0
    str_lv       DB 'LV  /3  SAVES    UNDO    GOAL', 0
    str_help DB 'E mode | 6-9 dest | F G H J source | V MOV | L load dest | K store dest',0
    str_prompt DB 0
    str_choices DB '   1) -----h    2) -----h    3) -----h    ESC cancel',0
    segments_game DW 1000H,2000H,2FFFH
    game_seg DW 0
    game_off DW 0
    physical DW 0,0
    choices DW 6 DUP(0)
    reg_keys DB '6789FGHJ'
    reg_labels DB 'AXBXCXDX'
    reg_toolbar DB '[E MEM] [V MOV] [L LD] [K ST]',0
    str_regmode DB 'REG mode: 1-5 update DEST. K writes DEST to a red block.',0
    str_memmode DB 'MEM mode: 1-5 update red blocks. ADD/SUB/AND use CX. XOR uses BX.',0
    str_moved DB 'MOV complete. Destination now holds the source value.',0
    str_loaded DB 'Selected memory word loaded into the destination register.',0
    str_regop DB 'Register updated. Memory unchanged. Press K to store.',0
    str_operands DB 'Operands selected. E switches between MEM and REG operations.',0
    str_modes DB 'MEMREG'
    str_off DB 'OFF:',0
    str_d DB '[D]',0
    str_s DB '[S]',0
    str_stored   DB 'Register stored into the selected memory word.', 0
    str_sto      DB '[STO]', 0
    str_hex      DB '0123456789ABCDEF'

    ; Status: 0=Safe 1=Corrupt 2=Recovered 3=Locked 4=Hidden trap 5=Triggered trap
    base_status  DB 0,1,0,4, 3,0,1,0, 0,4,3,1, 1,0,4,0
    base_values  DW 0010H,00A5H,0022H,0000H,0030H,0044H,0055H,0066H
                 DW 0077H,0000H,00FFH,0012H,003CH,0088H,0000H,0001H
    mem_target   DW 0010H,005AH,0022H,0000H,003FH,0044H,00AAH,0066H
                 DW 0077H,0000H,000FH,00EDH,0033H,0088H,0000H,0001H

    ; --- Snapshot block: 70 bytes, keep these lines together ---
    mem_status   DB 16 DUP(0)
    mem_val      DW 16 DUP(0)
    reg_ax       DW 00A5H
    reg_bx       DW 00FFH
    reg_cx       DW 000FH
    reg_dx       DW 0001H
    flg_zf       DB 0
    flg_cf       DB 0
    flg_sf       DB 0
    flg_of       DB 0
    sel_block    DB 1
    hp           DB 3
    moves        DB 25
    score        DW 0
    recovered_cnt DB 0
    dest_idx DB 0
    source_idx DB 2
    reg_mode DB 0
    state_pad DB 0
    ; --- End of snapshot block ---

    ; Private checkpoint stack: 3 snapshots x 35 words, plus spare words
    chk_stack    DW 115 DUP(0)
    chk_base     DW 0
    chk_sp       DW OFFSET chk_base
    old_ss       DW 0
    old_sp       DW 0
    chk_top      DB 0
    undos        DB 3
    level_num    DB 1
    decoding     DB 0
    quitting     DB 0
    scan_all     DB 0
    total_corrupt DB 4
    prev_sel     DB 1
    msg_ptr      DW OFFSET str_msg_ready
    flg_di       DW 2022,2034,2046,2058

    status_attr  DB 20H, 0CFH, 3FH, 0E0H, 20H, 0DFH
    cell_pos     DW 0403H, 040DH, 0417H, 0421H
                 DW 0703H, 070DH, 0717H, 0721H
                 DW 0A03H, 0A0DH, 0A17H, 0A21H
                 DW 0D03H, 0D0DH, 0D17H, 0D21H
    cell_di      DW 646, 666, 686, 706
                 DW 1126, 1146, 1166, 1186
                 DW 1606, 1626, 1646, 1666
                 DW 2086, 2106, 2126, 2146

    ; "What is on screen now" copies. FF = nothing drawn yet.
    shadow_stat  DB 16 DUP(0FFH)
    shadow_val   DW 16 DUP(0FFFFH)
    old_ax       DW 0FFFFH
    old_bx       DW 0FFFFH
    old_cx       DW 0FFFFH
    old_dx       DW 0FFFFH
    old_tgt      DW 0FFFFH
    old_sc       DW 0FFFFH
    old_hp       DB 0FFH
    old_mv       DB 0FFH
    old_rc       DB 0FFH
    old_lv       DB 0FFH
    old_top      DB 0FFH
    old_undo     DB 0FFH
    old_flg      DB 4 DUP(0FFH)
    old_msg      DW 0FFFFH

    has_mouse    DB 0
    mouse_col    DB 0
    mouse_row    DB 0

.CODE
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX
    CLD
    MOV AX, 0003H          ; 80x25 color text
    INT 10H
    MOV AH, 01H            ; hide text cursor
    MOV CX, 2000H
    INT 10H
    MOV AX, 1003H          ; bright backgrounds instead of blinking
    MOV BX, 0000H
    INT 10H
    MOV AX, 0B800H
    MOV ES, AX

    CALL LEVEL_INIT
    CALL DRAW_STATIC_UI
    CALL DRAW_ALL_CELLS
    CALL DRAW_PANEL

    MOV AX, 0000H          ; mouse init
    INT 33H
    CMP AX, 0FFFFH
    JNE GAME_LOOP
    MOV has_mouse, 1
    CALL SHOW_MOUSE

GAME_LOOP:
    MOV AH, 01H            ; key waiting?
    INT 16H
    JZ CHECK_MOUSE
    MOV AH, 00H
    INT 16H
    MOV BL, sel_block
    MOV prev_sel, BL
    CMP decoding, 0
    JE NORMAL_KEY
    CALL ANSWER_KEY
    JMP UPDATE_SCREEN
NORMAL_KEY:
    CALL HANDLE_KEY
    JMP UPDATE_SCREEN

CHECK_MOUSE:
    CMP has_mouse, 1
    JNE GAME_LOOP
    MOV AX, 0003H
    INT 33H
    TEST BX, 1             ; left button down?
    JZ GAME_LOOP

    SHR CX, 1              ; pixels -> text cells
    SHR CX, 1
    SHR CX, 1
    MOV mouse_col, CL
    SHR DX, 1
    SHR DX, 1
    SHR DX, 1
    MOV mouse_row, DL

    CALL HIT_BUTTON        ; light up the pressed instruction
    JC WAIT_REL
    CMP decoding, 0
    JE PRESS_BUTTON
    CMP AL, 8              ; only QUIT stays active during an address question
    JNE WAIT_REL
PRESS_BUTTON:
    MOV held_btn, AL
    MOV btn_color, 0F0H
    CALL HIDE_MOUSE
    CALL DRAW_BUTTON
    CALL SHOW_MOUSE

WAIT_REL:
    MOV AX, 0003H
    INT 33H
    TEST BX, 1
    JNZ WAIT_REL

    MOV AL, held_btn       ; put the button color back
    CMP AL, 0FFH
    JE NOT_HELD
    MOV BL, AL
    XOR BH, BH
    MOV AH, btn_attr[BX]
    MOV btn_color, AH
    CALL HIDE_MOUSE
    CALL DRAW_BUTTON
    CALL SHOW_MOUSE
    MOV held_btn, 0FFH
NOT_HELD:
    MOV BL, sel_block
    MOV prev_sel, BL
    CMP decoding, 0
    JE NORMAL_MOUSE
    CALL ANSWER_MOUSE
    JMP UPDATE_SCREEN
NORMAL_MOUSE:
    CALL HANDLE_MOUSE_CLICK

UPDATE_SCREEN:
    CALL HIDE_MOUSE
    CALL UPDATE_CELLS
    CALL DRAW_PANEL
    CALL SHOW_MOUSE

    CMP quitting, 0
    JNE GAME_QUIT
    MOV AL, recovered_cnt
    CMP AL, total_corrupt
    JB CHECK_LOSS
    CMP level_num, 3
    JE GAME_WIN
    INC level_num
    CALL LEVEL_INIT
    MOV msg_ptr, OFFSET str_msg_next
    CALL HIDE_MOUSE
    CALL DRAW_ALL_CELLS
    CALL DRAW_PANEL
    CALL SHOW_MOUSE
    CALL FLUSH_KEYS
    JMP GAME_LOOP
CHECK_LOSS:
    CMP hp, 0
    JE GAME_LOSE
    CMP moves, 0
    JE GAME_LOSE
    JMP GAME_LOOP

GAME_QUIT:
    MOV msg_ptr, OFFSET str_quit
    JMP GAME_END
GAME_WIN:
    MOV msg_ptr, OFFSET str_msg_win
    JMP GAME_END
GAME_LOSE:
    MOV msg_ptr, OFFSET str_msg_lose
GAME_END:
    MOV decoding, 0
    CALL HIDE_MOUSE
    CALL DRAW_MSG
    CALL FLUSH_KEYS        ; so an extra key press cannot skip the message
    MOV AH, 00H
    INT 16H
    MOV AX, 0003H
    INT 10H
    MOV AX, 4C00H
    INT 21H
MAIN ENDP

FLUSH_KEYS PROC
FK_LOOP:
    MOV AH, 01H
    INT 16H
    JZ FK_DONE
    MOV AH, 00H
    INT 16H
    JMP FK_LOOP
FK_DONE:
    RET
FLUSH_KEYS ENDP

HIDE_MOUSE PROC
    CMP has_mouse, 1
    JNE HM_DONE
    PUSH AX                ; DRAW_BUTTON needs the original button ID in AL
    MOV AX, 0002H
    INT 33H
    POP AX
HM_DONE:
    RET
HIDE_MOUSE ENDP

SHOW_MOUSE PROC
    CMP has_mouse, 1
    JNE SM_DONE
    MOV AX, 0001H
    INT 33H
SM_DONE:
    RET
SHOW_MOUSE ENDP

; Redraw only the cells that look different
UPDATE_CELLS PROC
    CMP scan_all, 0
    JNE SCAN_CELLS
    MOV AL, prev_sel
    CMP AL, sel_block
    JE SAME_SEL
    CALL DRAW_ONE_CELL     ; remove marker from old cell
    MOV AL, sel_block
    CALL DRAW_ONE_CELL
    RET
SAME_SEL:
    CALL DRAW_IF_CHANGED
    RET
SCAN_CELLS:                ; after POP: several cells may differ
    MOV scan_all, 0
    MOV AL, prev_sel
    CALL DRAW_ONE_CELL
    MOV AL, sel_block
    CALL DRAW_ONE_CELL
    MOV AL, 0
SCAN_LOOP:
    PUSH AX
    CALL DRAW_IF_CHANGED
    POP AX
    INC AL
    CMP AL, 16
    JB SCAN_LOOP
    RET
UPDATE_CELLS ENDP

; AL = cell number
DRAW_IF_CHANGED PROC
    MOV BL, AL
    XOR BH, BH
    MOV AH, mem_status[BX]
    CMP AH, shadow_stat[BX]
    JNE DIC_DRAW
    SHL BX, 1
    MOV DX, mem_val[BX]
    CMP DX, shadow_val[BX]
    JE DIC_DONE
DIC_DRAW:
    CALL DRAW_ONE_CELL
DIC_DONE:
    RET
DRAW_IF_CHANGED ENDP

SYNC_REG_AX PROC
    MOV BL, sel_block
    XOR BH, BH
    SHL BX, 1
    MOV game_off, BX
    CMP reg_mode, 0
    JNE SYNC_FINISH
    MOV AX, mem_val[BX]
    MOV reg_ax, AX
SYNC_FINISH:
    RET
SYNC_REG_AX ENDP

HANDLE_MOUSE_CLICK PROC
    MOV AL, mouse_row
    CMP AL, 4
    JB CHECK_BTNS
    CMP AL, 15
    JA CHECK_BTNS
    MOV AL, mouse_col
    CMP AL, 3
    JB CHECK_BTNS
    CMP AL, 42
    JA CHECK_BTNS

    MOV AL, mouse_row
    SUB AL, 4
    XOR AH, AH
    MOV BL, 3
    DIV BL
    CMP AH, 2
    JE GAP_RET
    MOV CH, AL
    MOV AL, mouse_col
    SUB AL, 3
    XOR AH, AH
    MOV BL, 10
    DIV BL
    CMP AH, 9
    JE GAP_RET
    MOV CL, AL
    MOV AL, CH
    SHL AL, 1
    SHL AL, 1
    ADD AL, CL
    CALL SELECT_BLOCK
GAP_RET:
    RET

CHECK_BTNS:
    CALL REG_MOUSE
    JNC V43_MOUSE
    RET
V43_MOUSE:
    CMP mouse_row, 20
    JAE BUTTON_ROW
    CMP mouse_col, 58      ; [STO] beside BX and CX
    JB REG_LEFT
    CMP mouse_col, 62
    JA REG_LEFT
    CMP mouse_row, 5
    JNE TRY_STC
    CALL STORE_BX
    RET
TRY_STC:
    CMP mouse_row, 6
    JNE REG_LEFT
    CALL STORE_CX
    RET
REG_LEFT:
    CMP mouse_col, 48
    JB NO_REG
    CMP mouse_col, 55
    JA NO_REG
    MOV AL, mouse_row
    CMP AL, 5
    JE CLICK_B
    CMP AL, 6
    JE CLICK_C
    CMP AL, 7
    JNE NO_REG
    CALL RESET_OPS
NO_REG:
    RET
CLICK_B:
    CALL LOAD_B
    RET
CLICK_C:
    CALL LOAD_C
    RET
BUTTON_ROW:
    CALL HIT_BUTTON
    JC BTN_DONE
    CMP AL, 0
    JNE SKIP0
    CALL OP_ADD
    RET
SKIP0:
    CMP AL, 1
    JNE SKIP1
    CALL OP_SUB
    RET
SKIP1:
    CMP AL, 2
    JNE SKIP2
    CALL OP_XOR
    RET
SKIP2:
    CMP AL, 3
    JNE SKIP3
    CALL OP_AND
    RET
SKIP3:
    CMP AL, 4
    JNE SKIP4
    CALL OP_NOT
    RET
SKIP4:
    CMP AL, 5
    JNE SKIP5
    CALL OP_PUSH_CHK
    RET
SKIP5:
    CMP AL, 6
    JNE SKIP6
    CALL OP_POP_CHK
    RET
SKIP6:
    CMP AL, 7
    JNE SKIP7
    CALL OP_UNLOCK
    RET
SKIP7:
    MOV quitting, 1        ; button 8 = QUIT
BTN_DONE:
    RET
HANDLE_MOUSE_CLICK ENDP

; Carry clear: AL = button 0..8 under the click. Carry set: none.
HIT_BUTTON PROC
    CMP mouse_row, 20
    JB HB_NONE
    CMP mouse_row, 21
    JA HB_NONE
    MOV AL, mouse_col
    CMP AL, 2
    JB HB_NONE
    CMP AL, 72
    JA HB_NONE
    SUB AL, 2
    XOR AH, AH
    MOV BL, 8
    DIV BL                 ; AL = button, AH = column inside it
    CMP AH, 7
    JE HB_NONE             ; gap between buttons
    CLC
    RET
HB_NONE:
    STC
    RET
HIT_BUTTON ENDP

; AL = button number, btn_color = color
DRAW_BUTTON PROC
    MOV btn_no, AL
    MOV CL, AL
    SHL CL, 1
    SHL CL, 1
    SHL CL, 1
    ADD CL, 2              ; left column = 2 + 8 * number
    MOV CH, 20
    MOV DH, 21
    MOV DL, CL
    ADD DL, 6
    MOV BH, btn_color
    MOV AX, 0600H
    INT 10H                ; two-row colored tile
    MOV AL, btn_no
    MOV BL, 16
    MUL BL                 ; 8 columns x 2 bytes per button
    MOV DI, AX
    ADD DI, 3204           ; row 20, column 2
    MOV AL, btn_no
    MOV BL, 7
    MUL BL                 ; 7 letters per label
    LEA SI, btn_text
    ADD SI, AX
    MOV AH, btn_color
    MOV CX, 7
DB_LOOP:
    LODSB
    STOSW
    LOOP DB_LOOP
    RET
DRAW_BUTTON ENDP

DRAW_BUTTONS PROC
    MOV BX, 0
DBS_LOOP:
    MOV AL, btn_attr[BX]
    MOV btn_color, AL
    MOV AL, BL
    PUSH BX
    CALL DRAW_BUTTON
    POP BX
    INC BX
    CMP BX, 9
    JB DBS_LOOP
    RET
DRAW_BUTTONS ENDP

HANDLE_KEY PROC
    CMP AL, 'a'
    JB CHK_KEYS
    CMP AL, 'z'
    JA CHK_KEYS
    SUB AL, 32
CHK_KEYS:
    CALL EXTENDED_KEY
    JNC V43_KEYS
    RET
V43_KEYS:
    CMP AL, 'B'
    JNE TRY_C
    CALL LOAD_B
    RET
TRY_C:
    CMP AL, 'C'
    JNE TRY_T
    CALL LOAD_C
    RET
TRY_T:
    CMP AL, 'T'
    JNE TRY_M
    CALL RESET_OPS
    RET
TRY_M:
    CMP AL, 'M'
    JNE TRY_N
    CALL STORE_BX
    RET
TRY_N:
    CMP AL, 'N'
    JNE TRY_W
    CALL STORE_CX
    RET
TRY_W:
    CMP AL, 'W'
    JE MOVE_UP
    CMP AL, 'S'
    JE MOVE_DOWN
    CMP AL, 'A'
    JE MOVE_LEFT
    CMP AL, 'D'
    JE MOVE_RIGHT
    CMP AL, '1'
    JE KEY_ADD
    CMP AL, '2'
    JE KEY_SUB
    CMP AL, '3'
    JE KEY_XOR
    CMP AL, '4'
    JE KEY_AND
    CMP AL, '5'
    JE KEY_NOT
    CMP AL, 'P'
    JE KEY_PUSH
    CMP AL, 'R'
    JE KEY_POP
    CMP AL, 'U'
    JE KEY_UNL
    CMP AL, 'Q'
    JNE KEY_DONE
    MOV quitting, 1
    RET

MOVE_UP:
    MOV AL, sel_block
    CMP AL, 4
    JB KEY_DONE
    SUB AL, 4
    CALL SELECT_BLOCK
    RET
MOVE_DOWN:
    MOV AL, sel_block
    CMP AL, 12
    JAE KEY_DONE
    ADD AL, 4
    CALL SELECT_BLOCK
    RET
MOVE_LEFT:
    MOV AL, sel_block
    TEST AL, 3
    JZ KEY_DONE
    DEC AL
    CALL SELECT_BLOCK
    RET
MOVE_RIGHT:
    MOV AL, sel_block
    AND AL, 3
    CMP AL, 3
    JE KEY_DONE
    MOV AL, sel_block
    INC AL
    CALL SELECT_BLOCK
    RET
KEY_ADD:
    CALL OP_ADD
    RET
KEY_SUB:
    CALL OP_SUB
    RET
KEY_XOR:
    CALL OP_XOR
    RET
KEY_AND:
    CALL OP_AND
    RET
KEY_NOT:
    CALL OP_NOT
    RET
KEY_PUSH:
    CALL OP_PUSH_CHK
    RET
KEY_POP:
    CALL OP_POP_CHK
    RET
KEY_UNL:
    CALL OP_UNLOCK
KEY_DONE:
    RET
HANDLE_KEY ENDP

SELECT_BLOCK PROC
    MOV msg_ptr, OFFSET str_msg_ready
    MOV sel_block, AL
    MOV BL, AL
    XOR BH, BH
    CMP mem_status[BX], 4
    JNE SEL_DONE
    MOV mem_status[BX], 5
    DEC hp
    DEC moves
    MOV msg_ptr, OFFSET str_msg_trap
SEL_DONE:
    CALL SYNC_REG_AX
    RET
SELECT_BLOCK ENDP

OP_ADD PROC
    CMP reg_mode, 0
    JE MEM_ADD
    MOV AL, 1
    JMP REG_ALU
MEM_ADD:
    CALL CHECK_OPERABLE
    JC ADD_ABORT
    ADD AX, reg_cx
    CALL UPDATE_FLAGS
    CALL STORE_RESULT
ADD_ABORT:
    RET
OP_ADD ENDP

OP_SUB PROC
    CMP reg_mode, 0
    JE MEM_SUB
    MOV AL, 2
    JMP REG_ALU
MEM_SUB:
    CALL CHECK_OPERABLE
    JC SUB_ABORT
    SUB AX, reg_cx
    CALL UPDATE_FLAGS
    CALL STORE_RESULT
SUB_ABORT:
    RET
OP_SUB ENDP

OP_XOR PROC
    CMP reg_mode, 0
    JE MEM_XOR
    MOV AL, 3
    JMP REG_ALU
MEM_XOR:
    CALL CHECK_OPERABLE
    JC XOR_ABORT
    XOR AX, reg_bx
    CALL UPDATE_FLAGS
    CALL STORE_RESULT
XOR_ABORT:
    RET
OP_XOR ENDP

OP_AND PROC
    CMP reg_mode, 0
    JE MEM_AND
    MOV AL, 4
    JMP REG_ALU
MEM_AND:
    CALL CHECK_OPERABLE
    JC AND_ABORT
    AND AX, reg_cx
    CALL UPDATE_FLAGS
    CALL STORE_RESULT
AND_ABORT:
    RET
OP_AND ENDP

OP_NOT PROC
    CMP reg_mode, 0
    JE MEM_NOT
    MOV AL, 5
    JMP REG_ALU
MEM_NOT:
    CALL CHECK_OPERABLE
    JC NOT_ABORT
    NOT AX                 ; NOT changes no flags
    CALL STORE_RESULT
NOT_ABORT:
    RET
OP_NOT ENDP

OP_UNLOCK PROC
    MOV BL, sel_block
    XOR BH, BH
    CMP mem_status[BX], 3
    JNE UNL_NOT
    CALL MAKE_CHOICES
    MOV decoding, 1
    MOV msg_ptr, OFFSET str_prompt
    RET
UNL_NOT:
    MOV msg_ptr, OFFSET str_msg_nolk
    RET
OP_UNLOCK ENDP

CHECK_OPERABLE PROC
    MOV BL, sel_block
    XOR BH, BH
    CMP mem_status[BX], 3
    JNE CHECK_RED
    MOV msg_ptr, OFFSET str_msg_lock
    STC
    RET
CHECK_RED:
    CMP mem_status[BX], 1
    JE OPERABLE_OK
    MOV msg_ptr, OFFSET str_protect
    STC
    RET
OPERABLE_OK:
    MOV msg_ptr, OFFSET str_msg_ready
    DEC moves
    SHL BX, 1
    MOV AX, mem_val[BX]
    CLC
    RET
CHECK_OPERABLE ENDP

; Call right after the ALU instruction. Keeps AX intact.
UPDATE_FLAGS PROC
    PUSHF
    POP DX
    PUSH AX
    MOV AL, 0
    TEST DX, 0040H
    JZ NO_ZF
    MOV AL, 1
NO_ZF:
    MOV flg_zf, AL
    MOV AL, 0
    TEST DX, 0001H
    JZ NO_CF
    MOV AL, 1
NO_CF:
    MOV flg_cf, AL
    MOV AL, 0
    TEST DX, 0080H
    JZ NO_SF
    MOV AL, 1
NO_SF:
    MOV flg_sf, AL
    MOV AL, 0
    TEST DX, 0800H
    JZ NO_OF
    MOV AL, 1
NO_OF:
    MOV flg_of, AL
    POP AX
    RET
UPDATE_FLAGS ENDP

STORE_RESULT PROC
    MOV BL, sel_block
    XOR BH, BH
    MOV SI, BX
    SHL BX, 1
    MOV mem_val[BX], AX
    CMP reg_mode, 0
    JNE KEEP_AX
    MOV reg_ax, AX
KEEP_AX:
    CMP mem_status[SI], 1
    JNE STORE_DONE
    CMP AX, mem_target[BX]
    JNE STORE_DONE
    MOV mem_status[SI], 2
    INC recovered_cnt
    ADD score, 100
    MOV msg_ptr, OFFSET str_msg_rec
STORE_DONE:
    RET
STORE_RESULT ENDP

; Copy CX bytes inside DS. Keeps the video segment in ES.
COPY_DATA PROC
    PUSH ES
    PUSH DS
    POP ES
    REP MOVSB
    POP ES
    RET
COPY_DATA ENDP

LEVEL_INIT PROC
    LEA SI, base_status
    LEA DI, mem_status
    MOV CX, 48
    CALL COPY_DATA
    MOV sel_block, 1
    MOV chk_top, 0
    MOV chk_sp, OFFSET chk_base
    MOV undos, 3
    MOV recovered_cnt, 0
    MOV hp, 3
    MOV moves, 25
    MOV total_corrupt, 4
    MOV decoding, 0
    MOV flg_zf, 0
    MOV flg_cf, 0
    MOV flg_sf, 0
    MOV flg_of, 0
    CMP level_num, 1
    JE LEVEL_READY
    MOV moves, 18
    MOV total_corrupt, 5
    CMP level_num, 2
    JE LEVEL_READY
    MOV moves, 15
    MOV total_corrupt, 6
LEVEL_READY:
    MOV dest_idx, 0
    MOV source_idx, 2
    MOV reg_mode, 0
    XOR BX, BX
    MOV BL, level_num
    DEC BX
    SHL BX, 1
    MOV AX, segments_game[BX]
    MOV game_seg, AX
    CALL SYNC_REG_AX
    CALL RESET_OPS
    MOV msg_ptr, OFFSET str_msg_ready
    RET
LEVEL_INIT ENDP

LOAD_B PROC
    MOV AX, reg_ax
    MOV reg_bx, AX
    MOV msg_ptr, OFFSET str_copy
    RET
LOAD_B ENDP

LOAD_C PROC
    MOV AX, reg_ax
    MOV reg_cx, AX
    MOV msg_ptr, OFFSET str_copy
    RET
LOAD_C ENDP

RESET_OPS PROC
    MOV reg_dx, 0001H
    MOV reg_bx, 00FFH
    MOV reg_cx, 000FH
    MOV msg_ptr, OFFSET str_reset
    RET
RESET_OPS ENDP

; Register -> memory transfer (red blocks only, costs 1 move)
STORE_BX PROC
    CALL CHECK_OPERABLE
    JC SB_DONE
    MOV AX, reg_bx
    MOV msg_ptr, OFFSET str_stored
    CALL STORE_RESULT
SB_DONE:
    RET
STORE_BX ENDP

STORE_CX PROC
    CALL CHECK_OPERABLE
    JC SC_DONE
    MOV AX, reg_cx
    MOV msg_ptr, OFFSET str_stored
    CALL STORE_RESULT
SC_DONE:
    RET
STORE_CX ENDP

ANSWER_MOUSE PROC
    CALL HIT_BUTTON
    JC CHECK_CHOICE
    CMP AL, 8
    JNE AM_DONE
    MOV quitting, 1
    RET
CHECK_CHOICE:
    CMP mouse_row, 23
    JNE AM_DONE
    MOV AL, mouse_col
    CMP AL, 15
    JB AM_DONE
    CMP AL, 23
    JBE AM_ONE
    CMP AL, 28
    JB AM_DONE
    CMP AL, 36
    JBE AM_TWO
    CMP AL, 41
    JB AM_DONE
    CMP AL, 49
    JBE AM_THREE
    CMP AL, 54
    JB AM_DONE
    CMP AL, 63
    JA AM_DONE
    MOV AL, 27
    JMP AM_RUN
AM_ONE:
    MOV AL, '1'
    JMP AM_RUN
AM_TWO:
    MOV AL, '2'
    JMP AM_RUN
AM_THREE:
    MOV AL, '3'
AM_RUN:
    CALL ANSWER_KEY
AM_DONE:
    RET
ANSWER_MOUSE ENDP

ANSWER_KEY PROC
    CMP AL, 27
    JNE AK_NOT_ESC
    MOV decoding, 0
    MOV msg_ptr, OFFSET str_msg_ready
    RET
AK_NOT_ESC:
    CMP AL, 'q'
    JE AK_QUIT
    CMP AL, 'Q'
    JE AK_QUIT
    SUB AL, '1'
    CMP AL, 2
    JBE AK_CHECK
    RET
AK_QUIT:
    MOV quitting, 1
    RET
AK_CHECK:
    MOV decoding, 0
    DEC moves
    XOR AH, AH
    MOV BX, AX
    SHL BX, 1
    SHL BX, 1
    MOV AX, choices[BX]
    CMP AX, physical
    JNE AK_WRONG
    MOV AX, choices[BX+2]
    CMP AX, physical[2]
    JNE AK_WRONG
    MOV BL, sel_block
    XOR BH, BH
    CMP level_num, 3
    JE AK_RED
    CMP level_num, 1
    JE AK_BONUS
    CMP BL, 10
    JE AK_RED
AK_BONUS:
    MOV mem_status[BX], 0
    SHL BX, 1
    MOV AX, mem_target[BX]
    MOV mem_val[BX], AX
    CALL SYNC_REG_AX
    ADD score, 25
    MOV msg_ptr, OFFSET str_bonus
    RET
AK_RED:
    MOV mem_status[BX], 1
    MOV msg_ptr, OFFSET str_ok
    RET
AK_WRONG:
    MOV msg_ptr, OFFSET str_bad
    RET
ANSWER_KEY ENDP

OP_PUSH_CHK PROC
    CMP undos, 0
    JE NO_RESTORE
    CMP chk_top, 3
    JAE CHK_FULL
    CLI                    ; no interrupts while the stack is switched
    MOV old_ss, SS
    MOV old_sp, SP
    MOV AX, DS
    MOV SS, AX             ; use the private checkpoint stack
    MOV SP, chk_sp
    LEA BX, mem_status
    MOV SI, 0
    MOV CX, 35             ; 70 bytes of game data
SV_LOOP:
    MOV AX, [BX+SI]
    PUSH AX                ; PUSH one word of the game state
    ADD SI, 2
    LOOP SV_LOOP
    MOV chk_sp, SP
    MOV SS, old_ss         ; back to the program stack
    MOV SP, old_sp
    STI
    INC chk_top
    MOV msg_ptr, OFFSET str_msg_chk
    RET
CHK_FULL:
    MOV msg_ptr, OFFSET str_msg_full
    RET
NO_RESTORE:
    MOV msg_ptr, OFFSET str_no
    RET
OP_PUSH_CHK ENDP

OP_POP_CHK PROC
    CMP undos, 0
    JE POP_LIMIT
    CMP chk_top, 0
    JE CHK_EMPTY
    DEC chk_top
    DEC undos
    CLI
    MOV old_ss, SS
    MOV old_sp, SP
    MOV AX, DS
    MOV SS, AX
    MOV SP, chk_sp
    LEA BX, mem_status
    MOV SI, 68
    MOV CX, 35
RS_LOOP:
    POP AX                 ; POP in reverse order
    MOV [BX+SI], AX
    SUB SI, 2
    LOOP RS_LOOP
    MOV chk_sp, SP
    MOV SS, old_ss
    MOV SP, old_sp
    STI
    XOR AX, AX
    MOV AL, sel_block
    SHL AX, 1
    MOV game_off, AX
    MOV scan_all, 1
    MOV msg_ptr, OFFSET str_msg_pop
    RET
POP_LIMIT:
    MOV msg_ptr, OFFSET str_no
    RET
CHK_EMPTY:
    MOV msg_ptr, OFFSET str_msg_nochk
    RET
OP_POP_CHK ENDP

; ============================================================================
; DRAWING
; ============================================================================

; SI = string, DI = screen offset, AH = color
PRINT_STR PROC
PS_LOOP:
    LODSB
    CMP AL, 0
    JE PS_DONE
    STOSW
    JMP PS_LOOP
PS_DONE:
    RET
PRINT_STR ENDP

; AL = byte, DI = screen offset, AH = color. Changes BX, DL.
PRINT_HEX_BYTE PROC
    MOV DL, AL
    MOV BL, AL
    SHR BL, 1
    SHR BL, 1
    SHR BL, 1
    SHR BL, 1
    XOR BH, BH
    MOV AL, str_hex[BX]
    STOSW
    MOV BL, DL
    AND BL, 0FH
    MOV AL, str_hex[BX]
    STOSW
    RET
PRINT_HEX_BYTE ENDP

; DX = word, DI = screen offset, AH = color
PRINT_HEX_WORD PROC
    PUSH DX
    MOV AL, DH
    CALL PRINT_HEX_BYTE
    POP DX
    MOV AL, DL
    CALL PRINT_HEX_BYTE
    RET
PRINT_HEX_WORD ENDP

; AL = 0..99
PRINT_DEC2 PROC
    XOR AH, AH
    MOV BL, 10
    DIV BL
    MOV DL, AH
    MOV AH, 1FH
    ADD AL, '0'
    STOSW
    MOV AL, DL
    ADD AL, '0'
    STOSW
    RET
PRINT_DEC2 ENDP

; DX = score, 4 decimal digits
PRINT_SCORE PROC
    MOV AX, DX
    MOV BX, 10
    MOV CX, 4
SC_DIV:
    XOR DX, DX
    DIV BX
    PUSH DX
    LOOP SC_DIV
    MOV CX, 4
SC_OUT:
    POP AX
    ADD AL, '0'
    MOV AH, 1FH
    STOSW
    LOOP SC_OUT
    RET
PRINT_SCORE ENDP

; AL = cell number 0..15
DRAW_ONE_CELL PROC
    MOV BL, AL
    XOR BH, BH
    MOV SI, BX             ; SI = index
    MOV BL, mem_status[SI]
    MOV shadow_stat[SI], BL
    MOV BH, status_attr[BX]
    PUSH BX                ; BH = color
    PUSH SI
    SHL SI, 1
    MOV CX, cell_pos[SI]
    MOV DX, CX
    ADD DX, 0108H          ; 2 rows x 9 columns
    MOV AX, 0600H
    INT 10H                ; fill the box in one call
    POP SI
    POP BX
    MOV AH, BH

    MOV CX, SI             ; CL = index
    SHL SI, 1
    MOV DI, cell_di[SI]
    MOV AL, CL
    SHL AL, 1              ; label = byte offset
    CALL PRINT_HEX_BYTE
    MOV DI, cell_di[SI]
    ADD DI, 160
    MOV DX, mem_val[SI]
    MOV shadow_val[SI], DX
    CALL PRINT_HEX_WORD
    CMP CL, sel_block
    JNE CELL_DONE
    MOV DI, cell_di[SI]
    ADD DI, 14
    MOV AX, 0F03CH          ; selection marker '<'
    STOSW
CELL_DONE:
    RET
DRAW_ONE_CELL ENDP

DRAW_ALL_CELLS PROC
    MOV CX, 16
    MOV AL, 0
ALL_LOOP:
    PUSH AX
    PUSH CX
    CALL DRAW_ONE_CELL
    POP CX
    POP AX
    INC AL
    LOOP ALL_LOOP
    RET
DRAW_ALL_CELLS ENDP

; Level number, goal and hint change only with the level
DRAW_LEVEL PROC
    MOV AL, level_num
    CMP AL, old_lv
    JE DL_DONE
    MOV old_lv, AL
    MOV AH, 1FH
    ADD AL, '0'
    MOV DI, 172
    STOSW
    MOV AL, total_corrupt
    ADD AL, '0'
    MOV DI, 226
    STOSW
    MOV DI, 256
    LEA SI, str_lv1
    CMP level_num, 1
    JE LV_HINT
    LEA SI, str_lv2
    CMP level_num, 2
    JE LV_HINT
    LEA SI, str_lv3
LV_HINT:
    CALL PRINT_STR
DL_DONE:
    RET
DRAW_LEVEL ENDP

; Repaints only the values that differ from what is on screen
DRAW_PANEL PROC
    CALL DRAW_REG_TOOLS
    CALL DRAW_LEVEL

    MOV AL, chk_top
    CMP AL, old_top
    JE P_UNDO
    MOV old_top, AL
    MOV AH, 1FH
    ADD AL, '0'
    MOV DI, 194
    STOSW
P_UNDO:
    MOV AL, undos
    CMP AL, old_undo
    JE P_AX
    MOV old_undo, AL
    MOV AH, 1FH
    ADD AL, '0'
    MOV DI, 210
    STOSW
P_AX:
    MOV DX, reg_ax
    CMP DX, old_ax
    JE P_BX
    MOV old_ax, DX
    MOV DI, 744
    MOV AH, 1FH
    CALL PRINT_HEX_WORD
P_BX:
    MOV DX, reg_bx
    CMP DX, old_bx
    JE P_CX
    MOV old_bx, DX
    MOV DI, 904
    MOV AH, 1FH
    CALL PRINT_HEX_WORD
P_CX:
    MOV DX, reg_cx
    CMP DX, old_cx
    JE P_DX
    MOV old_cx, DX
    MOV DI, 1064
    MOV AH, 1FH
    CALL PRINT_HEX_WORD
P_DX:
    MOV DX, reg_dx
    CMP DX, old_dx
    JE P_TGT
    MOV old_dx, DX
    MOV DI, 1224
    MOV AH, 1FH
    CALL PRINT_HEX_WORD
P_TGT:
    MOV BL, sel_block
    XOR BH, BH
    SHL BX, 1
    MOV DX, mem_target[BX]
    CMP DX, old_tgt
    JE P_HP
    MOV old_tgt, DX
    MOV DI, 1544
    MOV AH, 1BH
    CALL PRINT_HEX_WORD
P_HP:
    MOV AL, hp
    CMP AL, old_hp
    JE P_MV
    MOV old_hp, AL
    MOV DI, 2510
    MOV AH, 1FH
    CALL PRINT_HEX_BYTE
P_MV:
    MOV AL, moves
    CMP AL, old_mv
    JE P_SC
    MOV old_mv, AL
    MOV DI, 2670
    CALL PRINT_DEC2
P_SC:
    MOV DX, score
    CMP DX, old_sc
    JE P_RC
    MOV old_sc, DX
    MOV DI, 2830
    CALL PRINT_SCORE
P_RC:
    MOV AL, recovered_cnt
    CMP AL, old_rc
    JE P_FLAGS
    MOV old_rc, AL
    MOV DI, 2990
    MOV AH, 1FH
    CALL PRINT_HEX_BYTE
P_FLAGS:
    XOR SI, SI
FLAG_LOOP:
    MOV AL, flg_zf[SI]
    CMP AL, old_flg[SI]
    JE FLAG_NEXT
    MOV old_flg[SI], AL
    MOV AH, 17H
    CMP AL, 0
    JE FLAG_PUT
    MOV AH, 2FH
FLAG_PUT:
    ADD AL, '0'
    MOV BX, SI
    SHL BX, 1
    MOV DI, flg_di[BX]
    STOSW
FLAG_NEXT:
    INC SI
    CMP SI, 4
    JB FLAG_LOOP

    MOV AX, msg_ptr
    CMP AX, old_msg
    JE PANEL_DONE
    CALL DRAW_MSG
PANEL_DONE:
    RET
DRAW_PANEL ENDP

DRAW_MSG PROC
    MOV AX, 0600H          ; clear message line in one call
    MOV BH, 0EH
    MOV CX, 1700H
    MOV DX, 174FH
    INT 10H
    MOV SI, msg_ptr
    MOV old_msg, SI
    MOV DI, 3686
    MOV AH, 0EH
    CALL PRINT_STR
    CMP decoding, 0
    JE MSG_DONE
    MOV DX, game_seg
    CALL PRINT_HEX_WORD
    MOV AL, ':'
    STOSW
    MOV DX, game_off
    CALL PRINT_HEX_WORD
    LEA SI, str_choices
    CALL PRINT_STR
    MOV DI, 3716
    XOR SI, SI
CHOICE_PRINT:
    MOV BX, choices[SI+2]
    MOV AL, str_hex[BX]
    STOSW
    MOV DX, choices[SI]
    CALL PRINT_HEX_WORD
    ADD DI, 16
    ADD SI, 4
    CMP SI, 12
    JB CHOICE_PRINT
MSG_DONE:
    RET
DRAW_MSG ENDP

DRAW_STATIC_UI PROC
    MOV AX, 0600H          ; clear whole screen in one call
    MOV BH, 17H
    MOV CX, 0000H
    MOV DX, 184FH
    INT 10H

    MOV AH, 3FH
    MOV DI, 20
    LEA SI, str_title
    CALL PRINT_STR
    MOV AH, 1FH
    MOV DI, 166
    LEA SI, str_lv
    CALL PRINT_STR
    MOV AH, 1EH
    MOV DI, 326
    LEA SI, str_map_hdr
    CALL PRINT_STR
    MOV DI, 416
    LEA SI, str_reg_hdr
    CALL PRINT_STR
    MOV DI, 1856
    LEA SI, str_flg_hdr
    CALL PRINT_STR
    MOV DI, 2336
    LEA SI, str_stat_hdr
    CALL PRINT_STR
    MOV DI, 3046
    LEA SI, str_inst_hdr
    CALL PRINT_STR

    MOV AH, 1FH
    MOV DI, 736
    LEA SI, str_ax
    CALL PRINT_STR
    MOV DI, 896
    LEA SI, str_bx
    CALL PRINT_STR
    MOV DI, 1056
    LEA SI, str_cx
    CALL PRINT_STR
    MOV DI, 1216
    LEA SI, str_dx
    CALL PRINT_STR
    MOV DI, 2016
    LEA SI, str_zf
    CALL PRINT_STR
    MOV DI, 2028
    LEA SI, str_cf
    CALL PRINT_STR
    MOV DI, 2040
    LEA SI, str_sf
    CALL PRINT_STR
    MOV DI, 2052
    LEA SI, str_of
    CALL PRINT_STR
    MOV DI, 2496
    LEA SI, str_hp
    CALL PRINT_STR
    MOV DI, 2656
    LEA SI, str_mv
    CALL PRINT_STR
    MOV DI, 2816
    LEA SI, str_sc
    CALL PRINT_STR
    MOV DI, 2976
    LEA SI, str_rc
    CALL PRINT_STR
    MOV DI, 3526
    LEA SI, str_leg1
    CALL PRINT_STR
    MOV AH, 1BH
    MOV DI, 1536
    LEA SI, str_tgt
    CALL PRINT_STR
    MOV AH, 70H
    MOV DI, 3846           ; row 24
    LEA SI, str_help
    CALL PRINT_STR
    CALL DRAW_BUTTONS
    MOV AH, 70H
    MOV DI, 916            ; row 5, column 58
    LEA SI, str_sto
    CALL PRINT_STR
    MOV DI, 1076           ; row 6, column 58
    LEA SI, str_sto
    CALL PRINT_STR
    RET
DRAW_STATIC_UI ENDP

; DX is player data. Segment and offset are separate virtual addresses.
; 16-bit MUL produces the full segment base in DX:AX. ADC propagates
; a carry from the offset, e.g. 2FFF:0014 gives 30004h.
MAKE_CHOICES PROC
    MOV AX, game_seg
    MOV CX, 16
    MUL CX
    ADD AX, game_off
    ADC DX, 0
    MOV physical, AX
    MOV physical[2], DX
    MOV choices, AX
    MOV choices[2], DX
    ADD AX, 16
    ADC DX, 0
    MOV choices[4], AX
    MOV choices[6], DX
    SUB AX, 18
    SBB DX, 0
    MOV choices[8], AX
    MOV choices[10], DX
    ; Rotate the correct position by level and map row.
    MOV AL, sel_block
    SHR AL, 1
    SHR AL, 1
    ADD AL, level_num
    SUB AL, 2
    XOR AH, AH
    MOV BL, 3
    DIV BL
    MOV BL, AH
    XOR BH, BH
    SHL BX, 1
    SHL BX, 1
    MOV AX, choices
    XCHG AX, choices[BX]
    MOV choices, AX
    MOV AX, choices[2]
    XCHG AX, choices[BX+2]
    MOV choices[2], AX
    RET
MAKE_CHOICES ENDP

; The contiguous virtual registers are addressed by byte offsets 0,2,4,6.
; Carry set indicates a handled key. Legacy keys continue in HANDLE_KEY.
EXTENDED_KEY PROC
    CMP AL, 'E'
    JNE EXT_MOV
    XOR reg_mode, 1
    MOV msg_ptr, OFFSET str_regmode
    CMP reg_mode, 1
    JNE BACK_TO_MEM
    STC
    RET
BACK_TO_MEM:
    CALL SYNC_REG_AX
    MOV msg_ptr, OFFSET str_memmode
    STC
    RET
EXT_MOV:
    CMP AL, 'V'
    JNE EXT_LOAD
    CALL GET_OPERANDS
    MOV AX, reg_ax[SI]
    MOV reg_ax[DI], AX
    MOV msg_ptr, OFFSET str_moved
    JMP EXT_USED
EXT_LOAD:
    CMP AL, 'L'
    JNE EXT_STORE
    MOV BX, game_off
    SHR BX, 1
    CMP mem_status[BX], 3
    JNE EXT_READ
    MOV msg_ptr, OFFSET str_msg_lock
    JMP EXT_USED
EXT_READ:
    CALL GET_OPERANDS
    MOV BX, game_off
    MOV AX, mem_val[BX]
    MOV reg_ax[DI], AX
    MOV msg_ptr, OFFSET str_loaded
    JMP EXT_USED
EXT_STORE:
    CMP AL, 'K'
    JNE EXT_SCAN
    CALL CHECK_OPERABLE
    JC EXT_USED
    CALL GET_OPERANDS
    MOV AX, reg_ax[DI]
    CALL STORE_RESULT
    JMP EXT_USED
EXT_SCAN:
    XOR BX, BX
EXT_LOOP:
    CMP AL, reg_keys[BX]
    JE EXT_SET
    INC BX
    CMP BX, 8
    JB EXT_LOOP
    CLC
    RET
EXT_SET:
    MOV msg_ptr, OFFSET str_operands
    CMP BL, 4
    JAE EXT_SOURCE
    SHL BL, 1
    MOV dest_idx, BL
    JMP EXT_USED
EXT_SOURCE:
    SUB BL, 4
    SHL BL, 1
    MOV source_idx, BL
EXT_USED:
    STC
    RET
EXTENDED_KEY ENDP

GET_OPERANDS PROC
    XOR BX, BX
    MOV BL, dest_idx
    MOV DI, BX
    MOV BL, source_idx
    MOV SI, BX
    RET
GET_OPERANDS ENDP

; Register mode operates on the chosen pair without writing the map.
REG_ALU PROC
    MOV CL, AL
    CALL GET_OPERANDS
    MOV AX, reg_ax[DI]
    MOV DX, reg_ax[SI]
    CMP CL, 1
    JE R_ADD
    CMP CL, 2
    JE R_SUB
    CMP CL, 3
    JE R_XOR
    CMP CL, 4
    JE R_AND
    NOT AX
    JMP R_WRITE
R_ADD:
    ADD AX, DX
    JMP R_FLAGS
R_SUB:
    SUB AX, DX
    JMP R_FLAGS
R_XOR:
    XOR AX, DX
    JMP R_FLAGS
R_AND:
    AND AX, DX
R_FLAGS:
    CALL UPDATE_FLAGS
R_WRITE:
    MOV reg_ax[DI], AX
    DEC moves
    MOV msg_ptr, OFFSET str_regop
    RET
REG_ALU ENDP

REG_MOUSE PROC
    MOV AL, mouse_row
    CMP AL, 8
    JE TOOL_CLICK
    CMP AL, 4
    JB TOOL_MISS
    CMP AL, 7
    JA TOOL_MISS
    SUB AL, 4
    XOR AH, AH
    MOV BX, AX
    MOV AL, mouse_col
    CMP AL, 64
    JB TOOL_MISS
    CMP AL, 66
    JBE TOOL_REG
    CMP AL, 69
    JB TOOL_MISS
    CMP AL, 71
    JA TOOL_MISS
    ADD BX, 4
TOOL_REG:
    MOV AL, reg_keys[BX]
    JMP TOOL_DO
TOOL_CLICK:
    MOV BL, mouse_col
    CMP BL, 48
    JB TOOL_MISS
    MOV AL, 'E'
    CMP BL, 54
    JBE TOOL_DO
    CMP BL, 56
    JB TOOL_MISS
    MOV AL, 'V'
    CMP BL, 62
    JBE TOOL_DO
    CMP BL, 64
    JB TOOL_MISS
    MOV AL, 'L'
    CMP BL, 69
    JBE TOOL_DO
    CMP BL, 71
    JB TOOL_MISS
    CMP BL, 76
    JA TOOL_MISS
    MOV AL, 'K'
TOOL_DO:
    CALL EXTENDED_KEY
    RET
TOOL_MISS:
    CLC
    RET
REG_MOUSE ENDP

DRAW_REG_TOOLS PROC
    MOV DI, 370
    MOV AH, 1EH
    MOV DX, game_seg
    CALL PRINT_HEX_WORD
    MOV DI, 1558
    MOV AH, 1BH
    LEA SI, str_off
    CALL PRINT_STR
    MOV DX, game_off
    CALL PRINT_HEX_WORD
    MOV DI, 1376
    MOV AH, 70H
    LEA SI, reg_toolbar
    CALL PRINT_STR
    LEA SI, str_modes
    CMP reg_mode, 0
    JE MODE_LABEL
    ADD SI, 3
    MOV AH, 3FH
MODE_LABEL:
    MOV DI, 1382
    MOV CX, 3
MODE_LOOP:
    LODSB
    STOSW
    LOOP MODE_LOOP
    MOV DI, 768
    XOR BX, BX
REG_MARK:
    MOV AH, 17H
    CMP BL, dest_idx
    JNE MARK_D
    MOV AH, 3FH
MARK_D:
    LEA SI, str_d
    CALL PRINT_STR
    ADD DI, 4
    MOV AH, 17H
    CMP BL, source_idx
    JNE MARK_S
    MOV AH, 6FH
MARK_S:
    LEA SI, str_s
    CALL PRINT_STR
    ADD DI, 144
    ADD BL, 2
    CMP BL, 8
    JB REG_MARK
    ; Show destination and source names
    CALL GET_OPERANDS
    MOV BX, DI
    MOV DI, 1578
    MOV AL, reg_labels[BX]
    MOV AH, 1FH
    STOSW
    MOV AL, 'X'
    STOSW
    MOV AL, ','
    STOSW
    MOV AL, reg_labels[SI]
    STOSW
    MOV AL, 'X'
    STOSW
    RET
DRAW_REG_TOOLS ENDP

END MAIN
