#include-once
; Project-local correction; supplied library files stay unchanged.
; Reference: GWCA/Source/UIMgr.cpp SendUIMessage pattern (-0x1A).
Global $g_b_AddPattern=True,$g_b_Scanner=True
Global $PB_UIMessageTarget=0,$PB_UIMessageValidated=False
Func PB_AddStoragePattern()
    Scanner_AddPattern("PB_UIMessageSafe","E8????????5DC38945085DE9",-0x1A,"Func")
EndFunc
Func PB_UIEntryValid($address,$start,$end,$first,$second,$third)
    Return $start>0 And $end>$start And $address>=$start And $address+3<=$end And $first=0x55 And $second=0x8B And $third=0xEC
EndFunc
Func PB_ValidateUIEntry($address)
    Local $start=0,$end=0
    If Not Scanner_GetSection($GC_I_SECTION_TEXT,$start,$end) Then Return False
    If $address<$start Or $address+3>$end Then Return False
    Return PB_UIEntryValid($address,$start,$end,Memory_Read($address,"byte"),Memory_Read($address+1,"byte"),Memory_Read($address+2,"byte"))
EndFunc
Func PB_ReplaceUILabel($value)
    ; This library's Memory_SetValue appends; assembly reads the first binding.
    Local $found=False
    For $n=1 To $g_amx2_Labels[0][0]
        If $g_amx2_Labels[$n][0]="UIMessage" Then
            $g_amx2_Labels[$n][1]=Ptr($value)
            $found=True
        EndIf
    Next
    Return $found
EndFunc
Func PB_ResolveStorageConnection()
    Local $original=Memory_GetValue("UIMessage"),$alternate=Scanner_GetScanResult("PB_UIMessageSafe",$g_ap_ScanResults,"Func")
    $PB_UIMessageTarget=0
    $PB_UIMessageValidated=False
    ; Scanner variants differ by one byte; only an exact validated prologue wins.
    Local $candidates[6]=[$original,$original+1,$original-1,$alternate,$alternate+1,$alternate-1]
    For $n=0 To 5
        If PB_ValidateUIEntry($candidates[$n]) Then
            $PB_UIMessageTarget=$candidates[$n]
            ExitLoop
        EndIf
    Next
    If $PB_UIMessageTarget<>0 Then
        $PB_UIMessageValidated=PB_ReplaceUILabel($PB_UIMessageTarget)
        If Not $PB_UIMessageValidated Or Memory_GetValue("UIMessage")<>$PB_UIMessageTarget Then
            $PB_UIMessageValidated=False
            $PB_UIMessageTarget=0
        EndIf
    EndIf
    PB_Log("STORAGE UI SCAN: library=" & Ptr($original) & " | alternate=" & Ptr($alternate) & " | validated=" & Ptr($PB_UIMessageTarget) & " | active label=" & Ptr(Memory_GetValue("UIMessage")))
EndFunc
Func PB_OpenStorageSafe()
    If Not PB_StorageActive() Then Return False
    If Not $PB_UIMessageValidated Or Memory_GetValue("UIMessage")<>$PB_UIMessageTarget Or Not PB_ValidateUIEntry($PB_UIMessageTarget) Then
        PB_Log("STORAGE BLOCKED: UI function entry not validated; no storage command sent")
        If $PB_Running Then PB_Halt("Storage connection invalid - no command sent; review Activity")
        Return False
    EndIf
    Local $slot=$g_p_QueueBase+256*$g_i_QueueCounter
    If Memory_Read($slot,"ptr")<>0 Then
        PB_Log("STORAGE BLOCKED: command queue slot occupied; no command sent")
        Return False
    EndIf
    PB_Log("STORAGE OPEN REQUEST: validated UI=" & Ptr($PB_UIMessageTarget))
    Ui_Xunlai()
    Local $clock=TimerInit()
    While PB_StorageActive()
        If Memory_Read($slot,"ptr")=0 Then
            Sleep(300)
            Return PB_StorageActive()
        EndIf
        If TimerDiff($clock)>2500 Then ExitLoop
        Sleep(50)
    WEnd
    PB_Log("Storage open command not acknowledged; item transfer blocked")
    Return False
EndFunc
