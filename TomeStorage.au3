#include-once
Global $PB_TomeScan=False,$PB_TomeBusy=False
Global $PB_PickRegular=True,$PB_PickElite=True,$PB_StoreTomes=False,$PB_StoreTomesRequest=False
Global $PB_TomeStatus="Scan in town first. Only existing stacks with room are used."
Global $PB_TomesStored=0,$PB_TomePending[20]
Global $PB_TomeProf[10]=["Assassin","Mesmer","Necromancer","Elementalist","Monk","Warrior","Ranger","Dervish","Ritualist","Paragon"]

Func PB_TomeType($model)
    If $model>=21786 And $model<=21795 Then Return 2
    If $model>=21796 And $model<=21805 Then Return 1
    Return 0
EndFunc

Func PB_TomeName($model)
    If Not PB_TomeType($model) Then Return "Unknown tome"
    Return (PB_TomeType($model)=2 ? "Elite " : "Regular ") & $PB_TomeProf[Mod($model-21786,10)] & " Tome"
EndFunc

Func PB_CarriedModelQty($model)
    Local $quantity=0
    For $bag=1 To 4
        Local $bp=Item_GetBagPtr($bag)
        If $bp=0 Then ContinueLoop
        For $slot=1 To Item_GetBagInfo($bp,"Slots")
            Local $item=Item_GetItemBySlot($bag,$slot)
            If $item<>0 And Item_GetItemInfoByPtr($item,"ModelID")=$model Then $quantity+=Item_GetItemInfoByPtr($item,"Quantity")
        Next
    Next
    Return $quantity
EndFunc

Func PB_TomeMessage($message)
    $PB_TomeStatus=$message
    PB_Log($message)
EndFunc

Func PB_TomeDestination($model)
    Local $result[6]=[0,0,0,0,0,0]
    For $bag=$GC_I_INVENTORY_STORAGE1 To $GC_I_INVENTORY_STORAGE14
        Local $bp=Item_GetBagPtr($bag)
        If $bp=0 Then ContinueLoop
        If Not Item_GetBagInfo($bp,"IsStorage") Or Item_GetBagInfo($bp,"ID")=0 Then ContinueLoop
        For $slot=1 To Item_GetBagInfo($bp,"Slots")
            Local $item=Item_GetItemBySlot($bag,$slot)
            If $item=0 Or Item_GetItemInfoByPtr($item,"ItemID")=0 Then ContinueLoop
            If Item_GetItemInfoByPtr($item,"ModelID")<>$model Then ContinueLoop
            Local $qty=Item_GetItemInfoByPtr($item,"Quantity")
            If $qty<=0 Or $qty>=250 Then ContinueLoop
            $result[0]=$bag
            $result[1]=$slot
            $result[2]=250-$qty
            $result[3]=Item_GetItemInfoByPtr($item,"ItemID")
            $result[4]=Item_GetBagInfo($bp,"ID")
            $result[5]=$qty
            Return $result
        Next
    Next
    Return $result
EndFunc

Func PB_TomeChest()
    ; Use normal NPC interaction instead of the remote UI open shortcut.
    Local $agents=Agent_GetAgentArray($GC_I_AGENT_TYPE_LIVING),$best=0,$distance=1e9
    If Not IsArray($agents) Then Return False
    For $n=1 To $agents[0]
        If Not PB_StorageActive() Then Return False
        If Agent_GetAgentInfo($agents[$n],"PlayerNumber")<>5052 Then ContinueLoop
        Local $id=Agent_GetAgentInfo($agents[$n],"ID")
        If $id<=0 Then ContinueLoop
        Local $d=Agent_GetDistance($id)
        If $d>=0 And $d<$distance Then
            $best=$id
            $distance=$d
        EndIf
    Next
    If Not $best Or Not PB_StorageActive() Then Return False
    PB_TomeMessage("TOME OPEN: approaching Xunlai Chest " & $best)
    Agent_GoNPC($best)
    Local $clock=TimerInit(),$near=0
    While PB_StorageActive() And TimerDiff($clock)<25000
        Sleep(100)
        If Not PB_StorageActive() Or Agent_GetAgentInfo($best,"PlayerNumber")<>5052 Then Return False
        Local $range=Agent_GetDistance($best)
        If $range<0 Or $range>180 Or Item_GetBagPtr($GC_I_INVENTORY_STORAGE1)=0 Then
            $near=0
            ContinueLoop
        EndIf
        If Not $near Then $near=TimerInit()
        If TimerDiff($near)>1200 Then
            PB_TomeMessage("TOME SCAN: chest in range, storage readable")
            Return True
        EndIf
    WEnd
    Return False
EndFunc

Func PB_StoreTome($id,$model,$limit,$scan, ByRef $noRoom)
    Local $moved=0
    While $moved<$limit And PB_StorageActive()
        Local $plan=PB_TomeDestination($model)
        If Not $plan[0] Then
            $noRoom=True
            PB_TomeMessage("No matching stack with room. Kept in bags: " & PB_TomeName($model))
            Return $moved
        EndIf
        Local $beforeTarget=$plan[5],$beforeCarried=PB_CarriedModelQty($model)
        Local $amount=_Min($limit-$moved,$plan[2])
        Local $detail=PB_TomeName($model) & " | tab=" & ($plan[0]-$GC_I_INVENTORY_STORAGE1+1) & " | slot=" & $plan[1] & " | stack=" & $beforeTarget & " | add=" & $amount
        If $scan Then
            PB_TomeMessage("PREVIEW ONLY: " & $detail)
            Return 0
        EndIf
        Sleep(200)
        If Not PB_StorageActive() Then Return $moved
        Local $target=Item_GetItemBySlot($plan[0],$plan[1]),$source=PB_FindCarriedItem($id)
        If Not $target Or Not $source Or $id=$plan[3] Then Return $moved
        If Item_GetBagInfo($plan[0],"ID")<>$plan[4] Or Item_GetItemInfoByPtr($target,"ItemID")<>$plan[3] Then Return $moved
        If Item_GetItemInfoByPtr($target,"ModelID")<>$model Or Item_GetItemInfoByPtr($target,"Quantity")<>$beforeTarget Then Return $moved
        If Item_GetItemInfoByPtr($source,"ModelID")<>$model Or Item_GetItemInfoByPtr($source,"Quantity")<$amount Then Return $moved
        If $amount<=0 Or Not PB_StorageActive() Then Return $moved
        PB_TomeMessage("TOME MOVE: " & $detail)
        Item_MoveItem_($id,$plan[0],$plan[1],$amount)
        Local $wait=TimerInit(),$confirmed=False
        While PB_StorageActive()
            $target=Item_GetItemBySlot($plan[0],$plan[1])
            If $target<>0 And Item_GetItemInfoByPtr($target,"ModelID")=$model Then
                If Item_GetItemInfoByPtr($target,"Quantity")=$beforeTarget+$amount And PB_CarriedModelQty($model)=$beforeCarried-$amount Then
                    $confirmed=True
                    ExitLoop
                EndIf
            EndIf
            If TimerDiff($wait)>3000 Then ExitLoop
            Sleep(100)
        WEnd
        If Not $confirmed Then
            PB_TomeMessage("Tome transfer not confirmed; stopped without retrying. Inspect carried/storage quantities.")
            Return $moved
        EndIf
        $moved+=$amount
        $PB_TomesStored+=$amount
        If PB_TomeType($model)=1 Then
            $PB_RegularStored+=$amount
        Else
            $PB_EliteStored+=$amount
        EndIf
        PB_TomeMessage("TOME STORAGE CONFIRMED: " & $amount & " " & PB_TomeName($model) & " | tab=" & ($plan[0]-$GC_I_INVENTORY_STORAGE1+1) & ", slot=" & $plan[1] & ", stack=" & ($beforeTarget+$amount))
    WEnd
    Return $moved
EndFunc

Func PB_StoreCarriedTomes($manual=False,$scan=False)
    If $PB_TomeBusy Then Return
    $PB_TomeBusy=True
    PB_TomeBatch($manual,$scan)
    $PB_TomeBusy=False
EndFunc

Func PB_TomeBatch($manual,$scan)
    If Not PB_StorageActive() Then
        PB_TomeMessage("Attach in a fully loaded town first.")
        Return
    EndIf
    Local $ids[0],$before=$PB_TomesStored,$checked=0
    For $bag=1 To 4
        Local $bp=Item_GetBagPtr($bag)
        If Not $bp Then ContinueLoop
        For $slot=1 To Item_GetBagInfo($bp,"Slots")
            Local $item=Item_GetItemBySlot($bag,$slot)
            If Not $item Then ContinueLoop
            Local $model=Item_GetItemInfoByPtr($item,"ModelID")
            If Not PB_TomeType($model) Then ContinueLoop
            If Not $manual And $PB_TomePending[$model-21786]<=0 Then ContinueLoop
            Local $n=UBound($ids)
            ReDim $ids[$n+1]
            $ids[$n]=Item_GetItemInfoByPtr($item,"ItemID")
        Next
    Next
    If Not UBound($ids) Then
        If $manual Then PB_TomeMessage("No carried tomes found.")
        Return
    EndIf
    If Not PB_TomeChest() Then
        PB_TomeMessage("Xunlai Chest not reached or storage unavailable. No moves sent.")
        If $PB_Running Then PB_Halt($PB_TomeStatus)
        Return
    EndIf
    For $i=0 To UBound($ids)-1
        If Not PB_StorageActive() Then Return
        Local $src=PB_FindCarriedItem($ids[$i])
        If Not $src Then ContinueLoop
        $model=Item_GetItemInfoByPtr($src,"ModelID")
        If Not PB_TomeType($model) Then ContinueLoop
        Local $index=$model-21786,$wanted=Item_GetItemInfoByPtr($src,"Quantity")
        If Not $manual Then $wanted=_Min($wanted,$PB_TomePending[$index])
        If $wanted<=0 Then ContinueLoop
        $checked+=1
        Local $noRoom=False
        Local $stored=PB_StoreTome($ids[$i],$model,$wanted,$scan,$noRoom)
        If $scan Then ContinueLoop
        $PB_TomePending[$index]=_Max(0,$PB_TomePending[$index]-$stored)
        If $stored<$wanted Then
            If $noRoom Then ContinueLoop
            PB_TomeMessage("Transfer interrupted or unconfirmed. Check bags and Activity before retrying.")
            If $PB_Running Then PB_Halt($PB_TomeStatus)
            Return
        EndIf
    Next
    If $checked>1 Then PB_TomeMessage("Checked " & $checked & " carried stacks. Stored " & ($PB_TomesStored-$before) & ". See Activity for details.")
EndFunc
