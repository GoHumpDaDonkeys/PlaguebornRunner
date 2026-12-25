#include-once
Global $PB_ClearRunesRequest=False
Global $PB_RuneArmor[0][5], $PB_RuneArmorSelected=0
Global $PB_StoreRequest=0, $PB_StoreExpectedMods="", $PB_AutoRuneStorage=False
Global $PB_StoredArmor=0, $PB_StorageStatus="Scan bags in town to find identified rune armor."

Func PB_FindCarriedItem($id)
    For $bag=1 To 4
        Local $bp=Item_GetBagPtr($bag)
        If $bp=0 Then ContinueLoop
        For $slot=1 To Item_GetBagInfo($bp,"Slots")
            Local $item=Item_GetItemBySlot($bag,$slot)
            If $item<>0 And Item_GetItemInfoByPtr($item,"ItemID")=$id Then Return $item
        Next
    Next
    Return 0
EndFunc

Func PB_RefreshRuneArmor()
    Local $list[0][5]
    If Not $PB_Attached Or $PB_Transition Then Return
    For $bag=1 To 4
        Local $bp=Item_GetBagPtr($bag)
        If $bp=0 Then ContinueLoop
        For $slot=1 To Item_GetBagInfo($bp,"Slots")
            If $PB_Exit Or $PB_Stop Then Return
            Local $item=Item_GetItemBySlot($bag,$slot)
            If $item=0 Then ContinueLoop
            If Not PB_IsArmor($item) Or Not Item_GetItemInfoByPtr($item,"IsIdentified") Then ContinueLoop
            Local $summary=PB_RuneSummary($item)
            If $summary="" Then ContinueLoop
            Local $n=UBound($list)
            ReDim $list[$n+1][5]
            $list[$n][0]=Item_GetItemInfoByPtr($item,"ItemID")
            $list[$n][1]=$bag
            $list[$n][2]=$slot
            $list[$n][3]=$summary
            $list[$n][4]=Item_GetModStruct($item)
        Next
    Next
    $PB_RuneArmor=$list
    If $PB_RuneArmorSelected>=UBound($list) Then $PB_RuneArmorSelected=0
EndFunc

Func PB_StorageActive()
    Return $PB_Attached And Not $PB_Transition And Not $PB_Exit And Not $PB_Stop And ProcessExists($g_i_GWProcessId) And Map_GetInstanceInfo("Type")=0
EndFunc

Func PB_StorageMessage($message)
    $PB_StorageStatus=$message
    PB_Log($message)
EndFunc

Func PB_FreeStorageSlot()
    Local $result[2]=[0,0]
    For $bag=$GC_I_INVENTORY_STORAGE1 To $GC_I_INVENTORY_STORAGE14
        Local $bp=Item_GetBagPtr($bag)
        If $bp=0 Then ContinueLoop
        If Not Item_GetBagInfo($bp,"IsStorage") Or Item_GetBagInfo($bp,"ID")=0 Then ContinueLoop
        For $slot=1 To Item_GetBagInfo($bp,"Slots")
            Local $item=Item_GetItemBySlot($bag,$slot)
            If $item=0 Or Item_GetItemInfoByPtr($item,"ItemID")=0 Then
                $result[0]=$bag
                $result[1]=$slot
                Return $result
            EndIf
        Next
    Next
    Return $result
EndFunc

Func PB_StoredAt($id,$bag,$slot)
    Local $item=Item_GetItemBySlot($bag,$slot)
    If $item=0 Then Return False
    Return Item_GetItemInfoByPtr($item,"ItemID")=$id And PB_FindCarriedItem($id)=0
EndFunc

Func PB_StoreRuneArmor($id,$expectedMods)
    If Not PB_StorageActive() Then
        PB_StorageMessage("Storage test requires an attached character in a fully loaded town")
        Return False
    EndIf
    Local $item=PB_FindCarriedItem($id)
    If $item=0 Then
        PB_StorageMessage("Selected armor is no longer carried; scan bags again")
        Return False
    EndIf
    If Not PB_IsArmor($item) Then
        PB_StorageMessage("Selected item is not armor; scan carried armor again")
        Return False
    EndIf
    If Not Item_GetItemInfoByPtr($item,"IsIdentified") Then
        PB_StorageMessage("Selected armor is unidentified; identify it and scan again")
        Return False
    EndIf
    If String(Item_GetModStruct($item))<>String($expectedMods) Then
        PB_StorageMessage("Selected armor modifiers changed; scan again | item=" & $id)
        Return False
    EndIf
    Local $summary=PB_RuneSummary($item)
    If $summary="" Then
        PB_StorageMessage("Armor no longer matches an enabled rune preference")
        Return False
    EndIf
    PB_StorageMessage("Opening storage for " & $summary & " | item=" & $id)
    If Not PB_OpenStorageSafe() Then Return False
    Local $timer=TimerInit(), $destination
    Do
        If Not PB_StorageActive() Then Return False
        Sleep(100)
        $destination=PB_FreeStorageSlot()
        If $destination[0]<>0 Then ExitLoop
    Until TimerDiff($timer)>2500
    If $destination[0]=0 Then
        PB_StorageMessage("Storage unavailable or full; rune armor remains in carried bags")
        Return False
    EndIf
    ; Resolve again after opening storage; never reuse a stale item pointer.
    $item=PB_FindCarriedItem($id)
    If $item=0 Or String(Item_GetModStruct($item))<>String($expectedMods) Or Not PB_StorageActive() Then Return False
    Local $target=Item_GetItemBySlot($destination[0],$destination[1])
    If $target<>0 And Item_GetItemInfoByPtr($target,"ItemID")<>0 Then
        PB_StorageMessage("Destination changed; armor was not moved")
        Return False
    EndIf
    Item_MoveItem($item,$destination[0],$destination[1])
    $timer=TimerInit()
    While PB_StorageActive()
        If PB_StoredAt($id,$destination[0],$destination[1]) Then
            $PB_StoredArmor+=1
            PB_RecordArmorStored($summary)
            PB_StorageMessage("STORAGE CONFIRMED: " & $summary & " | item=" & $id & " | storage tab=" & $destination[0]-$GC_I_INVENTORY_STORAGE1+1 & ", slot=" & $destination[1])
            PB_RefreshRuneArmor()
            Return True
        EndIf
        If TimerDiff($timer)>3000 Then ExitLoop
        Sleep(100)
    WEnd
    PB_StorageMessage("Storage move not confirmed; inspect bags/storage before retrying")
    Return False
EndFunc

Func PB_AutoStoreRuneArmor()
    If Not $PB_AutoRuneStorage Or Not PB_StorageActive() Then Return
    PB_RefreshRuneArmor()
    ; Snapshot IDs because successful moves refresh the displayed candidate list.
    Local $candidates=$PB_RuneArmor
    For $i=0 To UBound($candidates)-1
        If Not PB_StorageActive() Then Return
        If Not StringInStr($PB_Looted,"|" & $candidates[$i][0] & "|") Then ContinueLoop
        If Not PB_StoreRuneArmor($candidates[$i][0],$candidates[$i][4]) Then
            PB_Halt("Rune armor storage failed - review Activity before resuming")
            Return
        EndIf
    Next
EndFunc

; A Stop during arrival can leave the transition marker set. Clear it only after
; stable, read-only town checks, so the manual storage test remains usable.
Func PB_UpdateIdleTownReadiness()
    Static $since=0, $previous=0
    If $PB_Running Or Not $PB_Attached Or Not $PB_Transition Then
        $since=0
        Return
    EndIf
    If Not ProcessExists($g_i_GWProcessId) Then Return
    Local $id=Agent_GetMyID()
    If Map_GetInstanceInfo("Type")<>0 Or $id=0 Or $id<>World_GetWorldInfo("MyID") Or Agent_GetAgentPtr($id)=0 Then
        $since=0
        Return
    EndIf
    If $since=0 Or $id<>$previous Then $since=TimerInit()
    $previous=$id
    If TimerDiff($since)>=1500 Then
        $PB_Transition=False
        $since=0
    EndIf
EndFunc
