#include-once
Global $PB_SellEnabled=False,$PB_SellBusy=False,$PB_SellRequest=False,$PB_SellReviewRequest=False,$PB_SellAdopt=-1,$PB_SellCancel=False
Global $PB_SoldItems=0,$PB_SaleGold=0,$PB_SellStatus="Only verified runner loot is sold. Unidentified and untracked gear stays protected."
Global $PB_LootLedger[0][3],$PB_SaleReview[0][6],$PB_SaleChoice=0
Global Const $PB_LEDGER=@ScriptDir & "\Config\LootLedger.ini"
Func PB_GearSignature($item)
    Return Item_GetItemInfoByPtr($item,"ModelID") & "|" & Item_GetItemInfoByPtr($item,"ItemType") & "|" & Item_GetItemInfoByPtr($item,"Rarity") & "|" & Item_GetItemReq($item) & "|" & StringUpper(Item_GetModStruct($item))
EndFunc
Func PB_LoadSaleLedger()
    Local $rows=IniReadSection($PB_LEDGER,"Loot")
    If Not IsArray($rows) Then Return
    For $n=1 To $rows[0][0]
        Local $key=StringSplit($rows[$n][0],"_",2)
        If UBound($key)<>2 Then ContinueLoop
        Local $bag=Number($key[0]),$slot=Number($key[1])
        If $bag<1 Or $bag>4 Or $slot<1 Or $slot>250 Then ContinueLoop
        PB_SetLootSignature($bag,$slot,$rows[$n][1],False)
    Next
EndFunc
Func PB_SaveSaleLedger()
    Local $tmp=$PB_LEDGER & ".tmp"
    FileDelete($tmp)
    FileWrite($tmp,"[Loot]" & @CRLF)
    For $n=0 To UBound($PB_LootLedger)-1
        If $PB_LootLedger[$n][2]<>"" Then IniWrite($tmp,"Loot",$PB_LootLedger[$n][0] & "_" & $PB_LootLedger[$n][1],$PB_LootLedger[$n][2])
    Next
    If Not FileMove($tmp,$PB_LEDGER,1) Then PB_Log("Loot tracking could not be saved; preserve gear for manual review if restarting")
EndFunc
Func PB_SetLootSignature($bag,$slot,$signature,$save=True)
    Local $row=-1
    For $n=0 To UBound($PB_LootLedger)-1
        If $PB_LootLedger[$n][0]=$bag And $PB_LootLedger[$n][1]=$slot Then $row=$n
    Next
    If $row<0 Then
        $row=UBound($PB_LootLedger)
        ReDim $PB_LootLedger[$row+1][3]
    EndIf
    $PB_LootLedger[$row][0]=$bag
    $PB_LootLedger[$row][1]=$slot
    $PB_LootLedger[$row][2]=$signature
    If $save Then PB_SaveSaleLedger()
EndFunc
Func PB_SaleTracked($item,$bag,$slot)
    Local $signature=PB_GearSignature($item)
    For $n=0 To UBound($PB_LootLedger)-1
        If $PB_LootLedger[$n][0]=$bag And $PB_LootLedger[$n][1]=$slot And $PB_LootLedger[$n][2]=$signature Then Return True
    Next
    Return False
EndFunc
Func PB_TrackLootByID($id)
    For $bag=1 To 4
        Local $bp=Item_GetBagPtr($bag)
        If $bp=0 Then ContinueLoop
        For $slot=1 To Item_GetBagInfo($bp,"Slots")
            Local $item=Item_GetItemBySlot($bag,$slot)
            If $item=0 Then ContinueLoop
            If Item_GetItemInfoByPtr($item,"ItemID")<>$id Then ContinueLoop
            If PB_Kind($item)>=0 Or PB_IsArmor($item) Then PB_SetLootSignature($bag,$slot,PB_GearSignature($item))
            Return
        Next
    Next
EndFunc
Func PB_GearKeepReason($item)
    If Not Item_GetItemInfoByPtr($item,"IsIdentified") Then Return "Unidentified - protected"
    If Item_GetItemInfoByPtr($item,"Customized")<>0 Or Item_GetItemInfoByPtr($item,"Equipped")<>0 Then Return "Customized/equipped - protected"
    If PB_Kind($item)<0 And Not PB_IsArmor($item) Then Return "Supplies/non-gear - protected"
    If PB_RuneSummary($item)<>"" Then Return "Selected rune - KEEP"
    For $t=0 To UBound($PB_Targets)-1
        If $PB_Targets[$t][5] And PB_Matches($item,$t) Then Return "Selected weapon - KEEP"
    Next
    If PB_Kind($item)>=0 And Item_GetItemReq($item)=9 Then
        If StringStripWS(PB_ItemName($item),8)="" Then Return "Missing weapon name - review"
        If PB_Kind($item)=0 And PB_IsPlagueborn($item) Then Return "Q9 shield - review unrecognized rolls"
    EndIf
    If Item_GetItemInfoByPtr($item,"Quantity")<>1 Or Item_GetItemInfoByPtr($item,"Value")<=0 Then Return "Unsupported quantity/value - protected"
    Return ""
EndFunc
Func PB_SaleReason($item,$bag,$slot)
    Local $reason=PB_GearKeepReason($item)
    If $reason<>"" Then Return $reason
    If Not PB_SaleTracked($item,$bag,$slot) Then Return "Origin unverified - protected"
    Return ""
EndFunc
Func PB_ReviewSales()
    ReDim $PB_SaleReview[0][6]
    If Not PB_StorageActive() Then
        $PB_SellStatus="Attach and stop in town to review carried gear."
        Return
    EndIf
    For $bag=1 To 4
        Local $bp=Item_GetBagPtr($bag)
        If $bp=0 Then ContinueLoop
        For $slot=1 To Item_GetBagInfo($bp,"Slots")
            Local $p=Item_GetItemBySlot($bag,$slot)
            If $p=0 Then ContinueLoop
            If PB_Kind($p)<0 And Not PB_IsArmor($p) Then ContinueLoop
            Local $n=UBound($PB_SaleReview),$reason=PB_SaleReason($p,$bag,$slot)
            ReDim $PB_SaleReview[$n+1][6]
            $PB_SaleReview[$n][0]=$bag
            $PB_SaleReview[$n][1]=$slot
            $PB_SaleReview[$n][2]=Item_GetItemInfoByPtr($p,"ItemID")
            $PB_SaleReview[$n][3]=PB_GearSignature($p)
            $PB_SaleReview[$n][4]=PB_ItemName($p)
            $PB_SaleReview[$n][5]=$reason="" ? "SELL - runner loot, no Keep match" : $reason
        Next
    Next
    $PB_SaleChoice=0
    $PB_SellStatus="Review complete. Older untracked gear must be marked individually before it can be sold."
EndFunc
Func PB_AdoptSaleItem($row)
    If Not PB_StorageActive() Or $PB_Running Or $row<0 Or $row>=UBound($PB_SaleReview) Then Return
    Local $b=$PB_SaleReview[$row][0],$s=$PB_SaleReview[$row][1],$p=Item_GetItemBySlot($b,$s)
    If $p=0 Then Return
    If Item_GetItemInfoByPtr($p,"ItemID")<>$PB_SaleReview[$row][2] Or PB_GearSignature($p)<>$PB_SaleReview[$row][3] Then
        $PB_SellStatus="Selected item changed. Review bags again."
        Return
    EndIf
    If PB_GearKeepReason($p)<>"" Then
        $PB_SellStatus="Item is protected by its identification, Keep or equipment state."
        Return
    EndIf
    PB_TrackLootByID(Item_GetItemInfoByPtr($p,"ItemID"))
    PB_Log("Manually marked runner loot: " & $PB_SaleReview[$row][4] & " | bag=" & $b & " slot=" & $s)
    PB_ReviewSales()
EndFunc
Func PB_SellTownLoot()
    If $PB_SellBusy Or Not PB_StorageActive() Or Map_GetMapID()<>194 Then
        $PB_SellStatus="Merchant cleanup requires an attached character in fully loaded Kaineng."
        Return
    EndIf
    $PB_SellBusy=True
    $PB_SellCancel=False
    $PB_LockpickBusy=True
    $PB_LockpickCancel=False
    $PB_LockpickAutoVisit=False
    $PB_LockpickClock=TimerInit()
    Local $x=Agent_GetAgentInfo(-2,"X"),$y=Agent_GetAgentInfo(-2,"Y"),$merchant=0,$ready=False,$failed=False,$sold=0
    ; Snapshot only validated eligible gear, never supplies or unidentified possessions.
    Local $items[0][4]
    For $bag=1 To 4
        Local $bp=Item_GetBagPtr($bag)
        If $bp=0 Then ContinueLoop
        For $slot=1 To Item_GetBagInfo($bp,"Slots")
            Local $p=Item_GetItemBySlot($bag,$slot)
            If $p=0 Then ContinueLoop
            If PB_SaleReason($p,$bag,$slot)<>"" Then ContinueLoop
            Local $n=UBound($items)
            ReDim $items[$n+1][4]
            $items[$n][0]=$bag
            $items[$n][1]=$slot
            $items[$n][2]=Item_GetItemInfoByPtr($p,"ItemID")
            $items[$n][3]=PB_GearSignature($p)
        Next
    Next
    If UBound($items)>0 Then
        $merchant=PB_FindSupplyMerchant()
        If $merchant Then $ready=PB_ReadyKitMerchant($merchant)
        If Not $ready Then
            $failed=True
            $PB_SellStatus="Merchant interaction not ready; nothing sold."
        EndIf
    EndIf
    For $n=0 To UBound($items)-1
        If Not $ready Or Not PB_LockpickActive() Or $PB_SellCancel Then ExitLoop
        Local $b=$items[$n][0],$s=$items[$n][1],$id=$items[$n][2],$p=Item_GetItemBySlot($b,$s)
        If $p=0 Then ContinueLoop
        If Item_GetItemInfoByPtr($p,"ItemID")<>$id Or PB_GearSignature($p)<>$items[$n][3] Then ContinueLoop
        If PB_SaleReason($p,$b,$s)<>"" Then ContinueLoop
        If GetDistance(-2,$merchant)>160 Then
            $failed=True
            $PB_SellStatus="Merchant moved out of range; no further sales."
            ExitLoop
        EndIf
        Local $wallet=Item_GetInventoryInfo("GoldCharacter"),$value=Item_GetItemInfoByPtr($p,"Value")
        If $wallet+$value>100000 Then
            $failed=True
            $PB_SellStatus="Character gold cap would be crossed; deposit gold before continuing."
            ExitLoop
        EndIf
        PB_Log("MERCHANT SELL REQUEST: item=" & $id & " | bag=" & $b & " slot=" & $s & " | value=" & $value)
        If Not Merchant_SellItem($id,1,False) Then
            $failed=True
            $PB_SellStatus="Merchant sell command rejected; no retry."
            ExitLoop
        EndIf
        Local $clock=TimerInit(),$confirmed=False
        While PB_LockpickActive() And Not $PB_SellCancel
            If PB_FindCarriedItem($id)=0 And Item_GetInventoryInfo("GoldCharacter")=$wallet+$value Then
                $confirmed=True
                ExitLoop
            EndIf
            If TimerDiff($clock)>5000 Then ExitLoop
            Sleep(50)
        WEnd
        If Not $confirmed Then
            $failed=True
            $PB_SellStatus="Sale not confirmed; no retry. Inspect bags and Activity."
            ExitLoop
        EndIf
        $sold+=1
        $PB_SoldItems+=1
        $PB_SaleGold+=$value
        PB_SetLootSignature($b,$s,"")
        PB_Log("MERCHANT SALE CONFIRMED: item=" & $id & " | gold=" & $value)
    Next
    If Not $failed Then $PB_SellStatus="Merchant cleanup: " & $sold & " items sold; Keep matches and protected gear retained."
    If $PB_SellCancel Then $PB_SellStatus="Merchant cleanup cancelled."
    PB_Log($PB_SellStatus)
    PB_SupplyReturnToOrigin($x,$y)
    $PB_LockpickBusy=False
    $PB_SellBusy=False
    PB_RefreshSupplies(True)
    If $failed And $PB_Running Then PB_Halt($PB_SellStatus)
EndFunc
Func PB_RecoverBagSpace()
    If Not $PB_SellEnabled Then
        PB_Halt("Bags nearly full - selling is disabled")
        Return
    EndIf
    If Map_GetMapID()<>194 Or Map_GetInstanceInfo("Type")<>0 Then
        If Not PB_TravelTown() Then Return
    EndIf
    PB_ScanBags($PB_Identify)
    If Not PB_Active() Then Return
    PB_AutoStoreRuneArmor()
    If Not PB_Active() Then Return
    If $PB_StoreTomes Then PB_StoreCarriedTomes(False)
    If Not PB_Active() Then Return
    PB_SellTownLoot()
    If PB_Active() And CountSlots()<3 Then PB_Halt("Bags still full of protected/untracked gear - review Merchant Cleanup in town")
EndFunc
