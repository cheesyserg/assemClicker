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
ExitProcess             PROTO :DWORD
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
AboutDlgProc    PROTO :DWORD, :DWORD, :DWORD, :DWORD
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
ClickThreadProc PROTO :DWORD           ; NEW: thread entry point

.data
    WM_SETICON  equ 80h
    ICON_SMALL   equ 0
    ICON_BIG     equ 1
    WM_APP_STOP  equ 8001h
    CFG_COUNT    equ 5
    CB_COUNT     equ 5

    ; Batched input pair: down + up sent in a single SendInput call.
    ; Both are 28-byte INPUT structs declared back-to-back; SendInput(2, ...)
    ; reads inputDown followed immediately by inputUp.
    inputDown  INPUT <0, <0, 0, 0, 0002h, 0, 0>>
    inputUp    INPUT <0, <0, 0, 0, 0004h, 0, 0>>

    infoMsg    db "Random offset varies the delay between clicks to mimic human behavior.", 0
    infoCap    db "Info", 0
    errCap     db "Error", 0
    errThread  db "Could not start the click thread.", 0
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
    keyRand    db "RandOffset", 0

    ; Table-driven settings: control ID, INI key, load default
    cfgTable  dd 1001, offset keyHH, 0
              dd 1002, offset keyMM, 0
              dd 1003, offset keySS, 0
              dd 1004, offset keyMS, 100
              dd 1007, offset keyOffset, 40

    cbTable   dd 1008, offset cbLeft
              dd 1008, offset cbRight
              dd 1008, offset cbMiddle
              dd 1009, offset cbSingle
              dd 1009, offset cbDouble

    downFlags  db 0002h, 0008h, 0020h

    isRunning         dd 0
    currentHotKeyCode dd 75h
    savedHotKey       dd 0
    waitingForKey     dd 0
    moveToPos         dd 0        ; cached: move cursor to target each click?
    limitClicks       dd 0        ; cached: repeat-N-times mode active?
    randomOffset      dd 0        ; cached random offset range (ms)
    randState         dd 0        ; xorshift32 PRNG state
    hInstance  dd 0
    hMainWnd   dd 0
    hHotkeyDlg dd 0
    isPicking  dd 0
    hMouseHook dd 0
    hKbHook    dd 0
    hToolTip   dd 0
    baseInterval dd 0

    ; NEW: thread control
    hClickThread  dd 0
    threadRunning dd 0

    ; NEW: QPC state (declared in .data so thread can access them)
    qpcFreq    LARGE_INTEGER <0, 0>
    qpcTarget  LARGE_INTEGER <0, 0>
    qpcNow     LARGE_INTEGER <0, 0>
    ; interval in QPC ticks between clicks (computed at start)
    qpcInterval LARGE_INTEGER <0, 0>

.data?
    pt           POINT <>
    coordStr     db 64 dup(?)
    szKeyName    db 32 dup(?)
    szBtnBuffer  db 64 dup(?)
    tempBuf      db 32 dup(?)
    clicksLeft   dd ?
    targetX      dd ?
    targetY      dd ?
    clickType    dd ?
    mouseBtnIdx  dd ?

.code
start:
    invoke GetModuleHandleA, 0
    mov hInstance, eax
    invoke DialogBoxParamA, eax, 100, 0, offset DlgProc, 0
    invoke ExitProcess, 0

; ---------------------------------------------------------------------------
; SetQpcInterval — pick the next interval (base +/- random offset) and
; store it as QPC ticks in qpcInterval.
; ---------------------------------------------------------------------------
SetQpcInterval proc USES ebx base:DWORD, offsetRange:DWORD
    LOCAL hiQ:DWORD

    ; xorshift32 PRNG
    mov eax, randState
    mov ecx, eax
    shl ecx, 13
    xor eax, ecx
    mov ecx, eax
    shr ecx, 17
    xor eax, ecx
    mov ecx, eax
    shl ecx, 5
    xor eax, ecx
    mov randState, eax

    .if offsetRange != 0
        xor edx, edx
        mov ecx, offsetRange
        add ecx, ecx
        div ecx
        mov eax, base
        add eax, edx
        sub eax, offsetRange
        .if sdword ptr eax < 1
            mov eax, 1
        .endif
    .else
        mov eax, base
    .endif

    ; ms -> QPC ticks: (ms * qpcFreq) / 1000 (split 64/32 divide)
    mul qpcFreq.LowPart
    mov ecx, 1000
    mov ebx, eax
    mov eax, edx
    xor edx, edx
    div ecx
    mov hiQ, eax
    mov eax, ebx
    div ecx
    mov qpcInterval.LowPart, eax
    mov eax, hiQ
    mov qpcInterval.HighPart, eax
    ret
SetQpcInterval endp

; ---------------------------------------------------------------------------
; LoadSettings / SaveSettings — table-driven
; ---------------------------------------------------------------------------
LoadSettings proc USES esi edi hWnd:DWORD
    mov esi, offset cfgTable
    mov edi, CFG_COUNT
ls_loop:
    invoke GetPrivateProfileIntA, addr secMain, dword ptr [esi+4], dword ptr [esi+8], addr iniFile
    invoke SetDlgItemInt, hWnd, dword ptr [esi], eax, 0
    add esi, 12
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
    mov edi, CFG_COUNT
ss_loop:
    invoke GetDlgItemInt, hWnd, dword ptr [esi], 0, 0
    invoke wsprintfA, addr tempBuf, addr fmtInt, eax
    invoke WritePrivateProfileStringA, addr secMain, dword ptr [esi+4], addr tempBuf, addr iniFile
    add esi, 12
    dec edi
    jnz ss_loop
    invoke wsprintfA, addr tempBuf, addr fmtInt, currentHotKeyCode
    invoke WritePrivateProfileStringA, addr secMain, addr keyHK, addr tempBuf, addr iniFile
    invoke SendDlgItemMessageA, hWnd, 1006, 00F0h, 0, 0
    invoke wsprintfA, addr tempBuf, addr fmtInt, eax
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
UpdateMainButtons proc hWnd:DWORD
    call GetHotkeyName
    invoke wsprintfA, addr szBtnBuffer, addr fmtStart, addr szKeyName
    invoke SetDlgItemTextA, hWnd, 1018, addr szBtnBuffer
    invoke wsprintfA, addr szBtnBuffer, addr fmtStop, addr szKeyName
    invoke SetDlgItemTextA, hWnd, 1019, addr szBtnBuffer
    ret
UpdateMainButtons endp

; ---------------------------------------------------------------------------
; AboutDlgProc — unchanged
; ---------------------------------------------------------------------------
AboutDlgProc proc hWnd:DWORD, uMsg:DWORD, wParam:DWORD, lParam:DWORD
    .if uMsg == 0111h
        movzx eax, word ptr wParam
        .if eax == 1 || eax == 2
            invoke EndDialog, hWnd, 0
        .endif
    .elseif uMsg == 0010h
        invoke EndDialog, hWnd, 0
    .endif
    xor eax, eax
    ret
AboutDlgProc endp

; ---------------------------------------------------------------------------
; KbProc — unchanged
; ---------------------------------------------------------------------------
KbProc proc nCode:DWORD, wParam:DWORD, lParam:DWORD
    .if nCode == 0 && (wParam == 0100h || wParam == 0104h)
        .if waitingForKey == 1
            mov edx, lParam
            mov eax, [edx]
            .if eax == 10h || eax == 11h || eax == 12h
                mov eax, 1
                ret
            .endif
            mov currentHotKeyCode, eax
            call GetHotkeyName
            invoke SetDlgItemTextA, hHotkeyDlg, 2002, addr szKeyName
            mov waitingForKey, 0
            invoke UnhookWindowsHookEx, hKbHook
            mov hKbHook, 0
            invoke GetDlgItem, hHotkeyDlg, 1
            invoke SetFocus, eax
            mov eax, 1
            ret
        .endif
    .endif
    invoke CallNextHookEx, hKbHook, nCode, wParam, lParam
    ret
KbProc endp

; ---------------------------------------------------------------------------
; MouseProc — unchanged
; ---------------------------------------------------------------------------
MouseProc proc nCode:DWORD, wParam:DWORD, lParam:DWORD
    .if nCode == 0 && wParam == 0201h && isPicking == 1
        mov edx, lParam
        mov eax, [edx]
        mov ecx, [edx+4]
        mov targetX, eax
        mov targetY, ecx
        invoke SetDlgItemInt, hMainWnd, 1016, targetX, 1
        invoke SetDlgItemInt, hMainWnd, 1017, targetY, 1
        invoke SendDlgItemMessageA, hMainWnd, 1013, 00F1h, 0, 0
        invoke SendDlgItemMessageA, hMainWnd, 1014, 00F1h, 1, 0
        mov isPicking, 0
        invoke KillTimer, hMainWnd, 2
        .if hToolTip != 0
            invoke DestroyWindow, hToolTip
            mov hToolTip, 0
        .endif
        invoke UnhookWindowsHookEx, hMouseHook
        mov hMouseHook, 0
        mov eax, 1
        ret
    .endif
    invoke CallNextHookEx, hMouseHook, nCode, wParam, lParam
    ret
MouseProc endp

; ---------------------------------------------------------------------------
; HotkeyDlgProc — unchanged
; ---------------------------------------------------------------------------
HotkeyDlgProc proc hWnd:DWORD, uMsg:DWORD, wParam:DWORD, lParam:DWORD
    .if uMsg == 0110h
        mov eax, hWnd
        mov hHotkeyDlg, eax
        mov waitingForKey, 0
        call GetHotkeyName
        invoke SetDlgItemTextA, hWnd, 2002, addr szKeyName
    .elseif uMsg == 0111h
        movzx eax, word ptr wParam
        .if eax == 2001
            .if hKbHook == 0
                mov waitingForKey, 1
                invoke SetDlgItemTextA, hWnd, 2002, addr szPressAKey
                invoke SetWindowsHookExA, 13, offset KbProc, hInstance, 0
                mov hKbHook, eax
                .if eax == 0
                    mov waitingForKey, 0
                .endif
            .endif
        .elseif eax == 1 || eax == 2
            mov waitingForKey, 0
            .if hKbHook != 0
                invoke UnhookWindowsHookEx, hKbHook
                mov hKbHook, 0
            .endif
            invoke EndDialog, hWnd, eax
        .endif
    .endif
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
    mov ecx, 500
    div ecx
    mov spinTicks, eax

    ; Snap starting target = now
    invoke QueryPerformanceCounter, addr qpcTarget

    .while threadRunning == 1

    wait_loop:
        .if threadRunning == 0
            jmp thread_exit
        .endif

        invoke QueryPerformanceCounter, addr qpcNow
        ; remaining = qpcTarget - qpcNow (64-bit)
        mov eax, qpcTarget.LowPart
        sub eax, qpcNow.LowPart
        mov edx, qpcTarget.HighPart
        sbb edx, qpcNow.HighPart
        test edx, edx
        js  wait_done          ; target already passed
        jnz do_sleep           ; far in future -> coarse sleep
        cmp eax, spinTicks
        jbe fine_spin          ; <= 2 ms left -> spin for accuracy

    do_sleep:
        invoke Sleep, 1
        jmp wait_loop

    fine_spin:
        .if threadRunning == 0
            jmp thread_exit
        .endif
        invoke QueryPerformanceCounter, addr qpcNow
        mov eax, qpcNow.HighPart
        cmp eax, qpcTarget.HighPart
        ja  wait_done
        jb  fine_spin
        mov eax, qpcNow.LowPart
        cmp eax, qpcTarget.LowPart
        jb  fine_spin

    wait_done:

        ; ---- optional: move cursor to target position ----
        .if moveToPos == 1
            invoke SetCursorPos, targetX, targetY
        .endif

        ; ---- fire click: down + up in ONE SendInput call (2 events) ----
        invoke SendInput, 2, addr inputDown, sizeof INPUT
        test eax, eax
        jz  input_failed

        ; ---- double-click: fire a second pair if clickType == 1 ----
        .if clickType == 1
            invoke SendInput, 2, addr inputDown, sizeof INPUT
            test eax, eax
            jz  input_failed
        .endif

        ; ---- decrement click counter if limited clicks mode ----
        .if limitClicks == 1
            dec clicksLeft
            jnz no_limit_hit
            mov threadRunning, 0
            invoke PostMessageA, hMainWnd, WM_APP_STOP, 0, 0
            jmp thread_exit
        no_limit_hit:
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

    .endw

    jmp thread_exit

input_failed:
    mov threadRunning, 0
    invoke PostMessageA, hMainWnd, WM_APP_STOP, 0, 0

thread_exit:
    xor eax, eax
    ret
ClickThreadProc endp

; ---------------------------------------------------------------------------
; StartClicking
; ---------------------------------------------------------------------------
StartClicking proc hWnd:DWORD
    LOCAL interval_ms:DWORD
    LOCAL offset_ms:DWORD
    .if isRunning == 0 && hClickThread == 0

        ; Read button/click type from combo boxes
        invoke SendDlgItemMessageA, hWnd, 1008, 0147h, 0, 0
        cmp eax, 3
        jb  btn_ok
        xor eax, eax
    btn_ok:
        mov mouseBtnIdx, eax
        invoke SendDlgItemMessageA, hWnd, 1009, 0147h, 0, 0
        mov clickType, eax

        ; Apply correct down/up flags for chosen mouse button
        mov edx, mouseBtnIdx
        movzx eax, byte ptr [downFlags + edx]
        mov inputDown.mi.dwFlags, eax
        add eax, eax
        mov inputUp.mi.dwFlags, eax

        ; Build baseInterval in milliseconds from HH:MM:SS:MS fields
        invoke GetDlgItemInt, hWnd, 1001, 0, 0
        cmp eax, 999
        jbe hh_ok
        mov eax, 999
    hh_ok:
        imul eax, 3600000
        mov interval_ms, eax
        invoke GetDlgItemInt, hWnd, 1002, 0, 0
        cmp eax, 999
        jbe mm_ok
        mov eax, 999
    mm_ok:
        imul eax, 60000
        add interval_ms, eax
        invoke GetDlgItemInt, hWnd, 1003, 0, 0
        cmp eax, 999
        jbe ss_ok
        mov eax, 999
    ss_ok:
        imul eax, 1000
        add interval_ms, eax
        invoke GetDlgItemInt, hWnd, 1004, 0, 0
        cmp eax, 999
        jbe ms_ok
        mov eax, 999
    ms_ok:
        add interval_ms, eax
        mov eax, interval_ms
        .if eax == 0
            mov eax, 1
        .endif
        mov baseInterval, eax

        ; Apply random offset only when the "Random offset" checkbox is ticked
        invoke SendDlgItemMessageA, hWnd, 1006, 00F0h, 0, 0 ; BM_GETCHECK
        .if eax == 1
            invoke GetDlgItemInt, hWnd, 1007, 0, 0
            cmp eax, 1000000
            jbe off_ok
            mov eax, 1000000
        off_ok:
            mov offset_ms, eax
        .else
            mov offset_ms, 0
        .endif

        ; Seed PRNG and compute the initial interval in QPC ticks
        invoke QueryPerformanceFrequency, addr qpcFreq
        invoke QueryPerformanceCounter, addr qpcNow
        mov eax, qpcNow.LowPart
        or  eax, 1
        mov randState, eax
        invoke SetQpcInterval, baseInterval, offset_ms
        mov eax, offset_ms
        mov randomOffset, eax

        ; Guard against a zero-tick interval (e.g. QPF failure)
        mov eax, qpcInterval.LowPart
        or  eax, qpcInterval.HighPart
        .if eax == 0
            mov qpcInterval.LowPart, 1000
        .endif

        ; Read click limit ("Repeat" radio = 1010; "Repeat until stopped" = 1012)
        invoke SendDlgItemMessageA, hWnd, 1010, 00F0h, 0, 0 ; BM_GETCHECK
        mov limitClicks, eax
        invoke GetDlgItemInt, hWnd, 1011, 0, 0
        mov clicksLeft, eax
        .if clicksLeft == 0
            mov clicksLeft, 1
        .endif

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
        mov threadRunning, 1
        invoke CreateThread, 0, 0, offset ClickThreadProc, 0, 0, 0
        mov hClickThread, eax
        .if eax == 0
            mov threadRunning, 0
            invoke timeEndPeriod, 1
            invoke MessageBoxA, hWnd, addr errThread, addr errCap, 30h
        .else
            mov isRunning, 1
            ; Update UI buttons
            invoke GetDlgItem, hWnd, 1018
            invoke EnableWindow, eax, 0
            invoke GetDlgItem, hWnd, 1019
            invoke EnableWindow, eax, 1
        .endif

    .endif
    ret
StartClicking endp

; ---------------------------------------------------------------------------
; StopClicking
; ---------------------------------------------------------------------------
StopClicking proc hWnd:DWORD
    .if isRunning == 1
        ; ---- signal thread and wait for it ----
        mov threadRunning, 0
        .if hClickThread != 0
            invoke WaitForSingleObject, hClickThread, 500
            .if eax == 0
                invoke CloseHandle, hClickThread
                mov hClickThread, 0
            .endif
        .endif

        .if hClickThread == 0
            mov isRunning, 0
            invoke timeEndPeriod, 1
            ; Update UI buttons
            invoke GetDlgItem, hWnd, 1018
            invoke EnableWindow, eax, 1
            invoke GetDlgItem, hWnd, 1019
            invoke EnableWindow, eax, 0
        .endif
    .endif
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
        invoke SendDlgItemMessageA, hWnd, 1012, 00F1h, 1, 0
        invoke SendDlgItemMessageA, hWnd, 1013, 00F1h, 1, 0
        mov esi, offset cbTable
        mov edi, CB_COUNT
    dlg_cb_loop:
        invoke SendDlgItemMessageA, hWnd, dword ptr [esi], 0143h, 0, dword ptr [esi+4]
        add esi, 8
        dec edi
        jnz dlg_cb_loop
        invoke SendDlgItemMessageA, hWnd, 1008, 014Eh, 0, 0
        invoke SendDlgItemMessageA, hWnd, 1009, 014Eh, 0, 0

    .elseif uMsg == 0111h ; WM_COMMAND
        movzx eax, word ptr wParam
        .if eax == 1005
            invoke MessageBoxA, hWnd, addr infoMsg, addr infoCap, 40h
        .elseif eax == 1015
            .if isPicking == 0
                mov isPicking, 1
                invoke CreateWindowExA, 88h, addr szStatic, 0, 90800001h, 0, 0, 100, 20, 0, 0, hInstance, 0
                mov hToolTip, eax
                invoke SetTimer, hWnd, 2, 15, 0
                invoke SetWindowsHookExA, 14, offset MouseProc, hInstance, 0
                mov hMouseHook, eax
            .endif
        .elseif eax == 1020
            mov eax, currentHotKeyCode
            mov savedHotKey, eax
            invoke DialogBoxParamA, hInstance, 200, hWnd, offset HotkeyDlgProc, 0
            .if eax == 1
                invoke UnregisterHotKey, hWnd, 1
                invoke RegisterHotKey, hWnd, 1, 0, currentHotKeyCode
                invoke UpdateMainButtons, hWnd
            .else
                mov eax, savedHotKey
                mov currentHotKeyCode, eax
            .endif
        .elseif eax == 1021
            invoke DialogBoxParamA, hInstance, 300, hWnd, offset AboutDlgProc, 0
        .elseif eax == 1018
            invoke StartClicking, hWnd
        .elseif eax == 1019
            invoke StopClicking, hWnd
        .endif

    .elseif uMsg == 0312h ; WM_HOTKEY
        .if isRunning == 1
            invoke StopClicking, hWnd
        .else
            invoke StartClicking, hWnd
        .endif
        invoke UpdateMainButtons, hWnd

    .elseif uMsg == 0113h ; WM_TIMER
        .if wParam == 2
            ; ---- Tooltip position-update timer (pick mode) ----
            invoke GetCursorPos, addr pt
            mov eax, pt.x
            mov ecx, pt.y
            invoke wsprintfA, addr coordStr, addr fmtStr, eax, ecx
            invoke SendMessageA, hToolTip, 0Ch, 0, addr coordStr
            mov eax, pt.x
            add eax, 15
            mov ecx, pt.y
            add ecx, 15
            invoke SetWindowPos, hToolTip, -1, eax, ecx, 160, 40, 10h
            invoke GetAsyncKeyState, 1Bh ; VK_ESCAPE
            test ax, 8000h
            jz skip_esc
                mov isPicking, 0
                invoke KillTimer, hWnd, 2
                .if hToolTip != 0
                    invoke DestroyWindow, hToolTip
                    mov hToolTip, 0
                .endif
                invoke UnhookWindowsHookEx, hMouseHook
                mov hMouseHook, 0
            skip_esc:
        .endif

    .elseif uMsg == WM_APP_STOP
        invoke StopClicking, hWnd

    .elseif uMsg == 0010h ; WM_CLOSE
        .if hMouseHook != 0
            invoke UnhookWindowsHookEx, hMouseHook
            mov hMouseHook, 0
        .endif
        .if hToolTip != 0
            invoke DestroyWindow, hToolTip
            mov hToolTip, 0
        .endif
        mov isPicking, 0
        invoke KillTimer, hWnd, 2
        invoke StopClicking, hWnd   ; ensures thread is joined before exit
        invoke SaveSettings, hWnd
        invoke UnregisterHotKey, hWnd, 1
        invoke EndDialog, hWnd, 0
    .endif

    xor eax, eax
    ret
DlgProc endp

end start
