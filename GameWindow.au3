#include-once
Global $PB_MinimizeGame=False,$PB_MinimizedWindow=0

Func PB_UpdateGameWindow()
    Local $minimize=$PB_MinimizeGame And $PB_RenderApplied And $PB_Running And Not $PB_Stop And Not $PB_Exit
    If Not $minimize Then
        PB_RestoreGameWindow()
        Return
    EndIf
    If $PB_MinimizedWindow<>0 Or Not $PB_Attached Or $PB_Preview Then Return
    Local $window=$g_h_GWWindow
    If $window=0 Or Not WinExists($window) Then Return
    If WinGetProcess($window)<>$g_i_GWProcessId Then Return
    ; Leave a window already minimized by its owner alone.
    If BitAND(WinGetState($window),16) Then Return
    WinSetState($window,"",@SW_MINIMIZE)
    If BitAND(WinGetState($window),16) Then
        $PB_MinimizedWindow=$window
        PB_Log("Game window minimized; runner remains active")
    EndIf
EndFunc

Func PB_RestoreGameWindow()
    If $PB_MinimizedWindow=0 Then Return
    Local $window=$PB_MinimizedWindow
    $PB_MinimizedWindow=0
    If Not WinExists($window) Then Return
    If WinGetProcess($window)<>$g_i_GWProcessId Then Return
    If BitAND(WinGetState($window),16) Then WinSetState($window,"",@SW_RESTORE)
EndFunc
