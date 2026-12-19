.386
.model flat, stdcall
option casemap:none

includelib user32.lib
includelib kernel32.lib
includelib winmm.lib          ; NEW: for timeBeginPeriod / timeEndPeriod

; --- 1. STRUCTURES ---
POINT STRUCT
    x DWORD ?
    y DWORD ?
POINT ENDS

MOUSEINPUT STRUCT
    dx_         DWORD ?
    dy_         DWORD ?
    mouseData   DWORD ?
    dwFlags     DWORD ?
    time        DWORD ?
    dwExtraInfo DWORD ?
MOUSEINPUT ENDS

INPUT STRUCT
    type_       DWORD ?
    mi          MOUSEINPUT <>
INPUT ENDS

; NEW: LARGE_INTEGER for QueryPerformanceCounter
LARGE_INTEGER STRUCT
    LowPart  DWORD ?
    HighPart DWORD ?
LARGE_INTEGER ENDS

; --- 2. PROTOTYPES ---
GetModuleHandleA        PROTO :DWORD
DialogBoxParamA         PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
RegisterHotKey          PROTO :DWORD, :DWORD, :DWORD, :DWORD
UnregisterHotKey        PROTO :DWORD, :DWORD
SetDlgItemInt           PROTO :DWORD, :DWORD, :DWORD, :DWORD
GetDlgItemInt           PROTO :DWORD, :DWORD, :DWORD, :DWORD
SetDlgItemTextA         PROTO :DWORD, :DWORD, :DWORD
SetTimer                PROTO :DWORD, :DWORD, :DWORD, :DWORD
KillTimer               PROTO :DWORD, :DWORD
SendInput               PROTO :DWORD, :DWORD, :DWORD
EndDialog               PROTO :DWORD, :DWORD
MessageBoxA             PROTO :DWORD, :DWORD, :DWORD, :DWORD
SendDlgItemMessageA     PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
EnableWindow            PROTO :DWORD, :DWORD
GetDlgItem              PROTO :DWORD, :DWORD
SetFocus                PROTO :DWORD
SetCursorPos            PROTO :DWORD, :DWORD
SetWindowsHookExA       PROTO :DWORD, :DWORD, :DWORD, :DWORD
UnhookWindowsHookEx     PROTO :DWORD
CallNextHookEx          PROTO :DWORD, :DWORD, :DWORD, :DWORD
GetCursorPos            PROTO :DWORD
CreateWindowExA         PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
SetWindowPos            PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
DestroyWindow           PROTO :DWORD
GetAsyncKeyState        PROTO :DWORD
MapVirtualKeyA          PROTO :DWORD, :DWORD
GetKeyNameTextA         PROTO :DWORD, :DWORD, :DWORD
wsprintfA               PROTO C :DWORD, :DWORD, :VARARG
GetPrivateProfileIntA   PROTO :DWORD, :DWORD, :DWORD, :DWORD
WritePrivateProfileStringA PROTO :DWORD, :DWORD, :DWORD, :DWORD
GetTickCount            PROTO
LoadIconA               PROTO :DWORD, :DWORD
SendMessageA            PROTO :DWORD, :DWORD, :DWORD, :DWORD

; NEW: Thread, timer precision, and QPC APIs
CreateThread            PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
WaitForSingleObject     PROTO :DWORD, :DWORD
CloseHandle             PROTO :DWORD
timeBeginPeriod         PROTO :DWORD
timeEndPeriod           PROTO :DWORD
QueryPerformanceCounter   PROTO :DWORD
QueryPerformanceFrequency PROTO :DWORD
PostMessageA              PROTO :DWORD, :DWORD, :DWORD, :DWORD
Sleep                     PROTO :DWORD

DlgProc         PROTO :DWORD, :DWORD, :DWORD, :DWORD
HotkeyDlgProc  PROTO :DWORD, :DWORD, :DWORD, :DWORD
MouseProc       PROTO :DWORD, :DWORD, :DWORD
KbProc          PROTO :DWORD, :DWORD, :DWORD
GetHotkeyName   PROTO
UpdateMainButtons PROTO :DWORD
StartClicking   PROTO :DWORD
StopClicking    PROTO :DWORD
SaveSettings    PROTO :DWORD
LoadSettings    PROTO :DWORD
SetQpcInterval  PROTO :DWORD, :DWORD
IntToBuf        PROTO
StopPicking     PROTO
SetRunButtons   PROTO :DWORD, :DWORD
ClickThreadProc PROTO :DWORD           ; NEW: thread entry point

.data
    WM_SETICON  equ 80h
    ICON_SMALL   equ 0
    ICON_BIG     equ 1
    WM_APP_STOP  equ 8001h
    CFG_COUNT    equ 5
    CB_COUNT     equ 5
    INT_COUNT    equ 4

    ; Batched input pair: down + up sent in a single SendInput call.
    ; Both are 28-byte INPUT structs declared back-to-back; SendInput(2, ...)
    ; reads inputDown followed immediately by inputUp.
    ; (declared in .data? below; flags are set in StartClicking)

    infoMsg    db "Random offset varies the delay between clicks to mimic human behavior.", 0
    infoCap    db "Info", 0
    errCap     db "Error", 0
    errThread  db "Click thread failed.", 0
    aboutCap   db "About", 0
    aboutMsg   db "OP Assem Auto Clicker APP_VERSION_TOKEN", 13, 10, "Credits: KDRN", 0
    szStatic   db "STATIC", 0
    fmtStr     db "X: %d, Y: %d", 13, 10, "Click to Pick", 0
    fmtInt     db "%d", 0
    cbLeft     db "Left", 0
    cbRight    db "Right", 0
    cbMiddle   db "Middle", 0
    cbSingle   db "Single", 0
    cbDouble   db "Double", 0
    szPressAKey db "[Press a key...]", 0
    fmtStart   db "Start (%s)", 0
    fmtStop    db "Stop (%s)", 0
    iniFile    db ".\settings.ini", 0
    secMain    db "Settings", 0
    keyHH      db "Hours", 0
    keyMM      db "Mins", 0
    keySS      db "Secs", 0
    keyMS      db "MS", 0
    keyOffset  db "Offset", 0
    keyHK      db "Hotkey", 0
    keyRand    db "Rand", 0

    ; Packed settings table: key ptr, then (default << 16) | control ID
    cfgTable  dd offset keyHH, 000003E9h
              dd offset keyMM, 000003EAh
              dd offset keySS, 000003EBh
              dd offset keyMS, 006403ECh
              dd offset keyOffset, 002803EFh

    cbTable   dd 1008, offset cbLeft
              dd 1008, offset cbRight
              dd 1008, offset cbMiddle
              dd 1009, offset cbSingle
              dd 1009, offset cbDouble

    intTable  dd 1001, 3600000
              dd 1002, 60000
              dd 1003, 1000
              dd 1004, 1

    downFlags  db 0002h, 0008h, 0020h

.data?
    currentHotKeyCode dd ?
    inputDown    INPUT <>
    inputUp      INPUT <>
    pt           POINT <>
    coordStr     db 64 dup(?)
    szKeyName    db 32 dup(?)
    szBtnBuffer  db 64 dup(?)
    tempBuf      db 32 dup(?)
    clicksLeft   dd ?
    targetX      dd ?
    targetY      dd ?
    clickType    dd ?

    isRunning    dd ?
    savedHotKey  dd ?
    waitingForKey dd ?
    moveToPos    dd ?        ; cached: move cursor to target each click?
    limitClicks  dd ?        ; cached: repeat-N-times mode active?
    randomOffset dd ?        ; cached random offset range (ms)
    randState    dd ?        ; xorshift32 PRNG state
    hInstance    dd ?
    hMainWnd     dd ?
    hHotkeyDlg   dd ?
    isPicking    dd ?
    hMouseHook   dd ?
    hKbHook      dd ?
    hToolTip     dd ?
    baseInterval dd ?
    hClickThread dd ?
    threadRunning dd ?

    qpcFreq      LARGE_INTEGER <>
    qpcTarget    LARGE_INTEGER <>
    qpcNow       LARGE_INTEGER <>
    qpcInterval  LARGE_INTEGER <>

.code
start:
    invoke GetModuleHandleA, 0
    mov hInstance, eax
    invoke DialogBoxParamA, eax, 100, 0, offset DlgProc, 0
    ret

; ---------------------------------------------------------------------------
; SetQpcInterval — pick the next interval (base +/- random offset) and
; store it as QPC ticks in qpcInterval.
; ---------------------------------------------------------------------------
SetQpcInterval proc base:DWORD, offsetRange:DWORD

    mov eax, base
    .if offsetRange != 0
        ; 32-bit LCG PRNG
        imul eax, dword ptr [randState], 109
        add eax, 101
        mov randState, eax
        xor edx, edx
        mov ecx, offsetRange
        add ecx, ecx
        div ecx
        mov eax, base
        add eax, edx
        sub eax, offsetRange
        .if sdword ptr eax < 1
            push 1
            pop eax
        .endif
    .endif

    ; ms -> QPC ticks: (ms * qpcFreq) / 1000 (split 64/32 divide)
    mul qpcFreq.LowPart
    push 1000
    pop  ecx
    push eax
    mov eax, edx
    xor edx, edx
    div ecx
    mov qpcInterval.HighPart, eax
    pop eax
    div ecx
    mov qpcInterval.LowPart, eax
    ret
SetQpcInterval endp

; ---------------------------------------------------------------------------
; IntToBuf — format EAX as decimal into tempBuf
; ---------------------------------------------------------------------------
IntToBuf proc
    invoke wsprintfA, addr tempBuf, addr fmtInt, eax
    ret
IntToBuf endp

; ---------------------------------------------------------------------------
; LoadSettings / SaveSettings — table-driven
; ---------------------------------------------------------------------------
LoadSettings proc USES esi edi hWnd:DWORD
    mov esi, offset cfgTable
    push CFG_COUNT
    pop  edi
ls_loop:
    movzx eax, word ptr [esi+6]
    invoke GetPrivateProfileIntA, addr secMain, dword ptr [esi], eax, addr iniFile
    movzx edx, word ptr [esi+4]
    invoke SetDlgItemInt, hWnd, edx, eax, 0
    add esi, 8
    dec edi
    jnz ls_loop
    invoke GetPrivateProfileIntA, addr secMain, addr keyHK, 75h, addr iniFile
    mov currentHotKeyCode, eax
    invoke GetPrivateProfileIntA, addr secMain, addr keyRand, 0, addr iniFile
    invoke SendDlgItemMessageA, hWnd, 1006, 00F1h, eax, 0
    ret
LoadSettings endp

SaveSettings proc USES esi edi hWnd:DWORD
    mov esi, offset cfgTable
    push CFG_COUNT
    pop  edi
ss_loop:
    movzx edx, word ptr [esi+4]
    invoke GetDlgItemInt, hWnd, edx, 0, 0
    call IntToBuf
    invoke WritePrivateProfileStringA, addr secMain, dword ptr [esi], addr tempBuf, addr iniFile
    add esi, 8
    dec edi
    jnz ss_loop
    mov eax, currentHotKeyCode
    call IntToBuf
    invoke WritePrivateProfileStringA, addr secMain, addr keyHK, addr tempBuf, addr iniFile
    invoke SendDlgItemMessageA, hWnd, 1006, 00F0h, 0, 0
    call IntToBuf
    invoke WritePrivateProfileStringA, addr secMain, addr keyRand, addr tempBuf, addr iniFile
    ret
SaveSettings endp

; ---------------------------------------------------------------------------
; GetHotkeyName — resolve currentHotKeyCode into szKeyName
; ---------------------------------------------------------------------------
GetHotkeyName proc
    invoke MapVirtualKeyA, currentHotKeyCode, 0
    shl eax, 16
    invoke GetKeyNameTextA, eax, addr szKeyName, 32
    ret
GetHotkeyName endp

; ---------------------------------------------------------------------------
; UpdateMainButtons — unchanged
; ---------------------------------------------------------------------------
UpdateMainButtons proc USES esi edi hWnd:DWORD
    call GetHotkeyName
    mov esi, offset fmtStart
    mov edi, 1018
umb_loop:
    invoke wsprintfA, addr szBtnBuffer, esi, addr szKeyName
    invoke SetDlgItemTextA, hWnd, edi, addr szBtnBuffer
    add esi, 11
    inc edi
    cmp di, 1020
    jl  umb_loop
    ret
UpdateMainButtons endp

; ---------------------------------------------------------------------------
; KbProc
; ---------------------------------------------------------------------------
KbProc proc nCode:DWORD, wParam:DWORD, lParam:DWORD
    cmp nCode, 0
    jne kb_pass
    mov eax, wParam
    cmp ax, 0100h
    je  kb_check
    cmp ax, 0104h
    jne kb_pass
kb_check:
    cmp waitingForKey, 1
    jne kb_pass
    mov edx, lParam
    mov eax, [edx]
    lea edx, [eax-10h]
    cmp edx, 2
    jbe kb_swallow
kb_accept:
    mov currentHotKeyCode, eax
    call GetHotkeyName
    invoke SetDlgItemTextA, hHotkeyDlg, 2002, addr szKeyName
    xor edx, edx
    mov waitingForKey, edx
    invoke UnhookWindowsHookEx, hKbHook
    xor edx, edx
    mov hKbHook, edx
    invoke GetDlgItem, hHotkeyDlg, 1
    invoke SetFocus, eax
kb_swallow:
    push 1
    pop eax
    ret
kb_pass:
    invoke CallNextHookEx, hKbHook, nCode, wParam, lParam
    ret
KbProc endp

; ---------------------------------------------------------------------------
; StopPicking — tear down pick-mode timer, tooltip and mouse hook
; ---------------------------------------------------------------------------
StopPicking proc
    xor eax, eax
    mov isPicking, eax
    invoke KillTimer, hMainWnd, 2
    invoke DestroyWindow, hToolTip
    xor eax, eax
    mov hToolTip, eax
    invoke UnhookWindowsHookEx, hMouseHook
    xor eax, eax
    mov hMouseHook, eax
    ret
StopPicking endp

; ---------------------------------------------------------------------------
; SetRunButtons — toggle Start/Stop button enabled state
; ---------------------------------------------------------------------------
SetRunButtons proc hWnd:DWORD, runMode:DWORD
    invoke GetDlgItem, hWnd, 1018
    mov edx, runMode
    xor edx, 1
    invoke EnableWindow, eax, edx
    invoke GetDlgItem, hWnd, 1019
    invoke EnableWindow, eax, runMode
    ret
SetRunButtons endp

; ---------------------------------------------------------------------------
; MouseProc — unchanged
; ---------------------------------------------------------------------------
MouseProc proc nCode:DWORD, wParam:DWORD, lParam:DWORD
    cmp nCode, 0
    jne mp_pass
    cmp word ptr wParam, 0201h
    jne mp_pass
    cmp isPicking, 1
    jne mp_pass
    mov edx, lParam
    mov eax, [edx]
    mov targetX, eax
    mov eax, [edx+4]
    mov targetY, eax
    invoke SetDlgItemInt, hMainWnd, 1016, targetX, 1
    invoke SetDlgItemInt, hMainWnd, 1017, targetY, 1
    invoke SendDlgItemMessageA, hMainWnd, 1013, 00F1h, 0, 0
    invoke SendDlgItemMessageA, hMainWnd, 1014, 00F1h, 1, 0
    call StopPicking
    inc eax
    ret
mp_pass:
    invoke CallNextHookEx, hMouseHook, nCode, wParam, lParam
    ret
MouseProc endp

; ---------------------------------------------------------------------------
; HotkeyDlgProc — unchanged
; ---------------------------------------------------------------------------
HotkeyDlgProc proc hWnd:DWORD, uMsg:DWORD, wParam:DWORD, lParam:DWORD
    mov eax, uMsg
    cmp eax, 0110h
    je  hk_init
    cmp eax, 0111h
    jne hk_ret
    movzx eax, word ptr wParam
    cmp ax, 2001
    je  hk_arm
    cmp eax, 1
    je  hk_end
    cmp eax, 2
    jne hk_ret
hk_end:
    xor edx, edx
    mov waitingForKey, edx
    cmp hKbHook, 0
    je  hk_close
    invoke UnhookWindowsHookEx, hKbHook
    xor edx, edx
    mov hKbHook, edx
hk_close:
    invoke EndDialog, hWnd, eax
    jmp hk_ret
hk_arm:
    cmp hKbHook, 0
    jne hk_ret
    push 1
    pop  eax
    mov waitingForKey, eax
    invoke SetDlgItemTextA, hWnd, 2002, addr szPressAKey
    invoke SetWindowsHookExA, 13, offset KbProc, hInstance, 0
    mov hKbHook, eax
    test eax, eax
    jnz hk_ret
    mov waitingForKey, eax
    jmp hk_ret
hk_init:
    mov eax, hWnd
    mov hHotkeyDlg, eax
    xor eax, eax
    mov waitingForKey, eax
    call GetHotkeyName
    invoke SetDlgItemTextA, hWnd, 2002, addr szKeyName
hk_ret:
    xor eax, eax
    ret
HotkeyDlgProc endp

; ---------------------------------------------------------------------------
; ClickThreadProc
;
; Runs on its own thread. Uses QueryPerformanceCounter for sub-millisecond
; pacing. Sleep(1) handles the bulk of long intervals; only the final ~2 ms
; spins, keeping high-CPS accuracy without pegging a core for hours.
; ---------------------------------------------------------------------------
ClickThreadProc proc param:DWORD
    LOCAL spinTicks:DWORD

    ; 2 ms in QPC ticks = qpcFreq / 500
    mov eax, qpcFreq.LowPart
    xor edx, edx
    push 500
    pop  ecx
    div ecx
    mov spinTicks, eax

    ; Snap starting target = now
    invoke QueryPerformanceCounter, addr qpcTarget

wait_loop:
    cmp threadRunning, 0
    jne wait_go
    ret
wait_go:

    invoke QueryPerformanceCounter, addr qpcNow
    ; remaining = qpcTarget - qpcNow (64-bit)
    mov eax, qpcTarget.LowPart
    sub eax, qpcNow.LowPart
    mov edx, qpcTarget.HighPart
    sbb edx, qpcNow.HighPart
    js  wait_done          ; target already passed
    jnz do_sleep           ; far in future -> coarse sleep
    cmp eax, spinTicks
    ja  do_sleep           ; > 2 ms left -> sleep
    jmp wait_loop          ; <= 2 ms left -> spin

do_sleep:
    invoke Sleep, 1
    jmp wait_loop

wait_done:

    ; ---- optional: move cursor to target position ----
    .if moveToPos == 1
        invoke SetCursorPos, targetX, targetY
    .endif

    ; ---- fire click: down + up in ONE SendInput call (2 events) ----
    invoke SendInput, 2, addr inputDown, sizeof INPUT
    test eax, eax
    jz  stop_now

    ; ---- double-click: fire a second pair if clickType == 1 ----
    .if clickType == 1
        invoke SendInput, 2, addr inputDown, sizeof INPUT
        test eax, eax
        jz  stop_now
    .endif

    ; ---- decrement click counter if limited clicks mode ----
    .if limitClicks == 1
        dec clicksLeft
        jz  stop_now
    .endif

    ; ---- pick the next interval (per-click random offset) ----
    .if randomOffset != 0
        invoke SetQpcInterval, baseInterval, randomOffset
    .endif

    ; ---- advance target; resync instead of bursting after a lag ----
    invoke QueryPerformanceCounter, addr qpcNow
    mov eax, qpcTarget.LowPart
    add eax, qpcInterval.LowPart
    mov edx, qpcTarget.HighPart
    adc edx, qpcInterval.HighPart
    cmp edx, qpcNow.HighPart
    ja  store_target
    jb  resync_target
    cmp eax, qpcNow.LowPart
    ja  store_target
resync_target:
    mov eax, qpcNow.LowPart
    add eax, qpcInterval.LowPart
    mov edx, qpcNow.HighPart
    adc edx, qpcInterval.HighPart
store_target:
    mov qpcTarget.LowPart, eax
    mov qpcTarget.HighPart, edx
    jmp wait_loop

stop_now:
    xor eax, eax
    mov threadRunning, eax
    invoke PostMessageA, hMainWnd, WM_APP_STOP, 0, 0
    ret
ClickThreadProc endp

; ---------------------------------------------------------------------------
; StartClicking
; ---------------------------------------------------------------------------
StartClicking proc USES esi edi hWnd:DWORD
    LOCAL interval_ms:DWORD
    LOCAL offset_ms:DWORD
    mov eax, isRunning
    or  eax, hClickThread
    jnz start_ret

        ; Read button/click type from combo boxes
        invoke SendDlgItemMessageA, hWnd, 1008, 0147h, 0, 0
        cmp eax, 3
        jb  btn_ok
        xor eax, eax
    btn_ok:
        movzx eax, byte ptr [downFlags + eax]
        mov inputDown.mi.dwFlags, eax
        add eax, eax
        mov inputUp.mi.dwFlags, eax
        invoke SendDlgItemMessageA, hWnd, 1009, 0147h, 0, 0
        mov clickType, eax

        ; Build baseInterval in milliseconds from HH:MM:SS:MS fields
        mov esi, offset intTable
        push INT_COUNT
        pop  edi
        xor eax, eax
        mov interval_ms, eax
    int_loop:
        invoke GetDlgItemInt, hWnd, dword ptr [esi], 0, 0
        mov edx, 999
        cmp eax, edx
        jbe int_ok
        mov eax, edx
    int_ok:
        imul eax, dword ptr [esi+4]
        add interval_ms, eax
        add esi, 8
        dec edi
        jnz int_loop
        mov eax, interval_ms
        test eax, eax
        jnz base_ok
        inc eax
    base_ok:
        mov baseInterval, eax

        ; Apply random offset only when the "Random offset" checkbox is ticked
        invoke SendDlgItemMessageA, hWnd, 1006, 00F0h, 0, 0 ; BM_GETCHECK
        .if eax == 1
            invoke GetDlgItemInt, hWnd, 1007, 0, 0
            mov edx, 1000000
            cmp eax, edx
            jbe off_ok
            mov eax, edx
        off_ok:
        .endif
        mov offset_ms, eax

        ; Seed PRNG and compute the initial interval in QPC ticks
        invoke QueryPerformanceFrequency, addr qpcFreq
        invoke QueryPerformanceCounter, addr qpcNow
        mov eax, qpcNow.LowPart
        mov randState, eax
        mov eax, offset_ms
        mov randomOffset, eax
        invoke SetQpcInterval, baseInterval, eax

        ; Read click limit ("Repeat" radio = 1010; "Repeat until stopped" = 1012)
        invoke SendDlgItemMessageA, hWnd, 1010, 00F0h, 0, 0 ; BM_GETCHECK
        mov limitClicks, eax
        invoke GetDlgItemInt, hWnd, 1011, 0, 0
        test eax, eax
        jnz clicks_ok
        inc eax
    clicks_ok:
        mov clicksLeft, eax

        ; Cache repeat / cursor-move radio states
        invoke SendDlgItemMessageA, hWnd, 1014, 00F0h, 0, 0
        mov moveToPos, eax

        ; Read target position (signed for multi-monitor negative coords)
        invoke GetDlgItemInt, hWnd, 1016, 0, 1
        mov targetX, eax
        invoke GetDlgItemInt, hWnd, 1017, 0, 1
        mov targetY, eax

        ; ---- set 1 ms system timer resolution ----
        invoke timeBeginPeriod, 1

        ; ---- spawn the click thread ----
        xor eax, eax
        inc eax
        mov threadRunning, eax
        invoke CreateThread, 0, 0, offset ClickThreadProc, 0, 0, 0
        mov hClickThread, eax
        .if eax == 0
            mov threadRunning, eax
            invoke timeEndPeriod, 1
            invoke MessageBoxA, hWnd, addr errThread, addr errCap, 30h
        .else
            xor eax, eax
            inc eax
            mov isRunning, eax
            ; Update UI buttons
            invoke SetRunButtons, hWnd, 1
        .endif

start_ret:
    ret
StartClicking endp

; ---------------------------------------------------------------------------
; StopClicking
; ---------------------------------------------------------------------------
StopClicking proc hWnd:DWORD
    cmp isRunning, 1
    jne sc_out
    xor eax, eax
    mov threadRunning, eax
    mov eax, hClickThread
    test eax, eax
    jz  sc_joined
    invoke WaitForSingleObject, hClickThread, 500
    test eax, eax
    jnz sc_out
    invoke CloseHandle, hClickThread
    xor eax, eax
    mov hClickThread, eax
sc_joined:
    mov isRunning, eax
    invoke timeEndPeriod, 1
    invoke SetRunButtons, hWnd, 0
sc_out:
    ret
StopClicking endp

; ---------------------------------------------------------------------------
; DlgProc — MODIFIED
;
; Changes vs original:
;   - WM_TIMER handler (wParam==1) removed — clicking is now driven by
;     the thread, not by WM_TIMER.
;   - wParam==99h (0113h message) used as thread→UI signal to stop when
;     the click-limit count reaches zero.
;   - All other logic unchanged.
; ---------------------------------------------------------------------------
DlgProc proc USES esi edi hWnd:DWORD, uMsg:DWORD, wParam:DWORD, lParam:DWORD
    .if uMsg == 0110h ; WM_INITDIALOG
        mov eax, hWnd
        mov hMainWnd, eax

        invoke LoadIconA, hInstance, 200
        invoke SendMessageA, hWnd, WM_SETICON, ICON_BIG, eax
        invoke SendMessageA, hWnd, WM_SETICON, ICON_SMALL, eax

        invoke LoadSettings, hWnd
        invoke RegisterHotKey, hWnd, 1, 0, currentHotKeyCode
        invoke UpdateMainButtons, hWnd
        invoke SetDlgItemInt, hWnd, 1011, 1, 0
        mov esi, 1012
        push 2
        pop  edi
    dlg_radio_loop:
        invoke SendDlgItemMessageA, hWnd, esi, 00F1h, 1, 0
        inc esi
        dec edi
        jnz dlg_radio_loop
        mov esi, offset cbTable
        push CB_COUNT
        pop  edi
    dlg_cb_loop:
        invoke SendDlgItemMessageA, hWnd, dword ptr [esi], 0143h, 0, dword ptr [esi+4]
        add esi, 8
        dec edi
        jnz dlg_cb_loop
        mov esi, 1008
        push 2
        pop  edi
    dlg_sel_loop:
        invoke SendDlgItemMessageA, hWnd, esi, 014Eh, 0, 0
        inc esi
        dec edi
        jnz dlg_sel_loop

    .elseif uMsg == 0111h ; WM_COMMAND
        movzx eax, word ptr wParam
        sub ax, 1000
        .if eax == 5
            invoke MessageBoxA, hWnd, addr infoMsg, addr infoCap, 40h
        .elseif eax == 15
            .if isPicking == 0
                xor eax, eax
                inc eax
                mov isPicking, eax
                invoke CreateWindowExA, 88h, addr szStatic, 0, 90800001h, 0, 0, 100, 20, 0, 0, hInstance, 0
                mov hToolTip, eax
                invoke SetTimer, hWnd, 2, 15, 0
                invoke SetWindowsHookExA, 14, offset MouseProc, hInstance, 0
                mov hMouseHook, eax
            .endif
        .elseif eax == 20
            mov eax, currentHotKeyCode
            mov savedHotKey, eax
            invoke DialogBoxParamA, hInstance, 200, hWnd, offset HotkeyDlgProc, 0
            dec eax
            jnz dlg_hotkey_cancel
            invoke UnregisterHotKey, hWnd, 1
            invoke RegisterHotKey, hWnd, 1, 0, currentHotKeyCode
            invoke UpdateMainButtons, hWnd
            jmp dlg_hotkey_done
        dlg_hotkey_cancel:
            mov eax, savedHotKey
            mov currentHotKeyCode, eax
        dlg_hotkey_done:
        .elseif eax == 21
            invoke MessageBoxA, hWnd, addr aboutMsg, addr aboutCap, 40h
        .elseif eax == 18
            invoke StartClicking, hWnd
        .elseif eax == 19
            invoke StopClicking, hWnd
        .endif

    .elseif uMsg == 0312h ; WM_HOTKEY
        .if isRunning == 1
            invoke StopClicking, hWnd
        .else
            invoke StartClicking, hWnd
        .endif

    .elseif uMsg == 0113h ; WM_TIMER
        .if wParam == 2
            ; ---- Tooltip position-update timer (pick mode) ----
            mov esi, offset pt
            invoke GetCursorPos, esi
            mov eax, dword ptr [esi]
            mov ecx, dword ptr [esi+4]
            invoke wsprintfA, addr coordStr, addr fmtStr, eax, ecx
            invoke SendMessageA, hToolTip, 0Ch, 0, addr coordStr
            mov eax, dword ptr [esi]
            add eax, 15
            mov ecx, dword ptr [esi+4]
            add ecx, 15
            invoke SetWindowPos, hToolTip, -1, eax, ecx, 160, 40, 10h
            invoke GetAsyncKeyState, 1Bh ; VK_ESCAPE
            test ah, 80h
            jz skip_esc
                call StopPicking
            skip_esc:
        .endif

    .elseif uMsg == WM_APP_STOP
        invoke StopClicking, hWnd

    .elseif uMsg == 0010h ; WM_CLOSE
        call StopPicking
        invoke StopClicking, hWnd   ; ensures thread is joined before exit
        invoke SaveSettings, hWnd
        invoke UnregisterHotKey, hWnd, 1
        invoke EndDialog, hWnd, 0
    .endif

    xor eax, eax
    ret
DlgProc endp

end start
