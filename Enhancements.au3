#include-once
Global $PB_FinishRun=False,$PB_SessionClock=0,$PB_SessionSeconds=0,$PB_SupplyClock=0
Global $PB_FreeSlots=-1,$PB_IDUses=0,$PB_Wallet=0,$PB_StorageGold=0
Global $PB_Finds[0][6],$PB_Celebration="",$PB_CelebrationClock=0
Global $PB_ProfStored[11],$PB_RegularStored=0,$PB_EliteStored=0
Global $PB_PresetName="My choices",$PB_PresetStatus="Presets only change Keep choices. Owned progress stays intact."
Global $PB_IDAuto=False,$PB_IDBelow=10,$PB_IDTarget=100,$PB_IDReserve=10000,$PB_IDCap=500,$PB_IDUseStorage=False
Global $PB_IDRequest=False,$PB_IDBusy=False,$PB_IDStatus="Automatic kit buying is off.",$PB_IDBought=0
Global $PB_WindowX=Number(IniRead($PB_CONFIG,"Window","X",80)),$PB_WindowY=Number(IniRead($PB_CONFIG,"Window","Y",40))

Func PB_ElapsedSeconds()
    Return $PB_SessionSeconds+($PB_SessionClock ? Int(TimerDiff($PB_SessionClock)/1000) : 0)
EndFunc
Func PB_SessionPause()
    If $PB_SessionClock Then $PB_SessionSeconds+=Int(TimerDiff($PB_SessionClock)/1000)
    $PB_SessionClock=0
EndFunc
Func PB_ElapsedText()
    Local $s=PB_ElapsedSeconds()
    Return Int($s/3600) & "h " & Mod(Int($s/60),60) & "m " & Mod($s,60) & "s"
EndFunc
Func PB_ReadIDUses()
    Local $uses=0
    For $bag=1 To 4
        Local $bp=Item_GetBagPtr($bag)
        If $bp=0 Then ContinueLoop
        For $slot=1 To Item_GetBagInfo($bp,"Slots")
            Local $p=Item_GetItemBySlot($bag,$slot)
            If $p=0 Then ContinueLoop
            Switch Item_GetItemInfoByPtr($p,"ModelID")
                Case 38620
                    Return 1000000
                Case 2989
                    $uses+=Int(Item_GetItemInfoByPtr($p,"Value")/2)
                Case 5899
                    $uses+=Int(Item_GetItemInfoByPtr($p,"Value")/2.5)
            EndSwitch
        Next
    Next
    Return $uses
EndFunc
Func PB_RefreshSupplies($force=False)
    If Not $PB_Attached Or $PB_Transition Or $PB_Exit Or Not ProcessExists($g_i_GWProcessId) Then Return
    If Not $force And $PB_SupplyClock And TimerDiff($PB_SupplyClock)<4000 Then Return
    $PB_SupplyClock=TimerInit()
    $PB_FreeSlots=CountSlots()
    $PB_IDUses=PB_ReadIDUses()
    $PB_Lockpicks=GetNumberOfLockpicks()
    $PB_Wallet=Item_GetInventoryInfo("GoldCharacter")
    $PB_StorageGold=Item_GetInventoryInfo("GoldStorage")
EndFunc
Func PB_RememberFind($id,$kind,$name,$stats,$keep=False)
    Local $index=-1
    For $j=0 To UBound($PB_Finds)-1
        If $PB_Finds[$j][0]=$id Then $index=$j
    Next
    If $index<0 Then
        Local $n=UBound($PB_Finds)
        If $n>=12 Then
            For $j=1 To $n-1
                For $c=0 To 5
                    $PB_Finds[$j-1][$c]=$PB_Finds[$j][$c]
                Next
            Next
            $index=$n-1
        Else
            ReDim $PB_Finds[$n+1][6]
            $index=$n
        EndIf
        $PB_Finds[$index][5]=@HOUR & ":" & @MIN & ":" & @SEC
    EndIf
    $PB_Finds[$index][0]=$id
    $PB_Finds[$index][1]=$kind
    $PB_Finds[$index][2]=$name
    $PB_Finds[$index][3]=$stats
    $PB_Finds[$index][4]=$keep
EndFunc
Func PB_RecordPickup($id,$model,$kind)
    Local $name="Item " & $id,$detail="Awaiting identification in town."
    If PB_TomeType($model)>0 Then
        $name=PB_TomeName($model)
        $detail="Confirmed tome pickup."
        $kind=PB_TomeType($model)=1 ? 9 : 10
    EndIf
    PB_RememberFind($id,$kind,$name,$detail)
EndFunc
Func PB_RecordIdentifiedFind($item)
    Local $id=Item_GetItemInfoByPtr($item,"ItemID")
    If Not StringInStr($PB_Looted,"|" & $id & "|") Then Return
    Local $kind=PB_Kind($item),$stats="",$keeper=False
    If $kind>=0 Then
        $stats="Q" & Item_GetItemReq($item)
        Local $attr=Item_GetItemAttribute($item)
        For $a=1 To UBound($PB_Attrs)-1
            If $PB_Attrs[$a][1]=$attr Then $stats &= " / " & $PB_Attrs[$a][0]
        Next
        Local $mods=Item_GetModStruct($item)
        For $m=1 To UBound($PB_Mods)-1
            If PB_ModMatch($mods,$m,$attr,$kind) Then $stats &= " / " & $PB_Mods[$m][0]
        Next
        For $t=0 To UBound($PB_Targets)-1
            If $PB_Targets[$t][5] And PB_Matches($item,$t) Then $keeper=True
        Next
    Else
        $stats=PB_RuneSummary($item)
        $keeper=$stats<>""
        If $stats="" Then $stats="Identified loot retained for review."
    EndIf
    PB_RememberFind($id,$kind,PB_ItemName($item),$stats,$keeper)
EndFunc
Func PB_NewCollectionPiece($title)
    $PB_Celebration="NEW COLLECTION PIECE  /  " & $title
    $PB_CelebrationClock=TimerInit()
EndFunc
Func PB_RecordArmorStored($summary)
    Local $prof[11]=["General","Warrior","Ranger","Monk","Necromancer","Mesmer","Elementalist","Assassin","Ritualist","Paragon","Dervish"]
    For $p=0 To 10
        If StringInStr($summary,$prof[$p] & " ") Then
            $PB_ProfStored[$p]+=1
            Return
        EndIf
    Next
    $PB_ProfStored[0]+=1
EndFunc
Func PB_PresetKeep($mode,$req)
    If $mode=0 Then Return $req=8
    Return $req=9
EndFunc
Func PB_ApplyPreset($mode)
    For $t=0 To UBound($PB_Targets)-1
        If $mode<2 Then
            $PB_Targets[$t][5]=Number(PB_PresetKeep($mode,$PB_Targets[$t][1]))
        Else
            $PB_Targets[$t][5]=Number(IniRead($PB_CONFIG,"Preset_" & $PB_PresetName,"Target_" & $t,$PB_Targets[$t][5]))
        EndIf
    Next
    PB_SaveCollection()
    $PB_PresetStatus="Keep choices applied; Owned progress preserved."
EndFunc
Func PB_SavePreset()
    $PB_PresetName=StringRegExpReplace($PB_PresetName,"[^a-zA-Z0-9 _-]","")
    If StringStripWS($PB_PresetName,8)="" Then
        $PB_PresetStatus="Enter a preset name."
        Return
    EndIf
    Local $choices=""
    For $t=0 To UBound($PB_Targets)-1
        $choices &= "Target_" & $t & "=" & $PB_Targets[$t][5] & @LF
    Next
    If Not IniWriteSection($PB_CONFIG,"Preset_" & $PB_PresetName,$choices) Then
        $PB_PresetStatus="Could not save preset."
        Return
    EndIf
    $PB_PresetStatus="Saved: " & $PB_PresetName
EndFunc
Func PB_KitReason($uses,$price,$wallet,$storage=0)
    If $PB_IDBelow<1 Or $PB_IDBelow>100 Or $PB_IDTarget<$PB_IDBelow Or $PB_IDTarget>200 Then Return "Kit limits: trigger 1-100, target at least trigger and at most 200 uses."
    If $PB_IDReserve<0 Or $PB_IDCap<1 Then Return "Kit reserve must be nonnegative and cap positive."
    If $uses>=$PB_IDTarget Then Return "Identification supply target reached."
    If $price<=0 Or $price>$PB_IDCap Then Return "Kit price exceeds cap or is unconfirmed."
    If $PB_IDUseStorage Then
        If $storage-$price<$PB_IDReserve Then Return "Storage gold reserve would be crossed."
        If $wallet+$price>100000 Then Return "Wallet lacks room for exact kit funding."
    Else
        If $wallet-$price<$PB_IDReserve Then Return "Character gold reserve would be crossed."
    EndIf
    Return ""
EndFunc
Func PB_RestockIDKits($automatic=False)
    If Not PB_StorageActive() Or Map_GetMapID()<>194 Or $PB_LockpickBusy Or $PB_IDBusy Then
        $PB_IDStatus="Stop in fully loaded Kaineng before kit restocking."
        Return
    EndIf
    Local $uses=PB_ReadIDUses()
    If $automatic And (Not $PB_IDAuto Or $uses>=$PB_IDBelow) Then Return
    $PB_IDStatus=PB_KitReason($uses,1,0,1000000)
    If $uses>=$PB_IDTarget Or $PB_IDBelow<1 Or $PB_IDBelow>100 Or $PB_IDTarget<$PB_IDBelow Or $PB_IDTarget>200 Or $PB_IDReserve<0 Or $PB_IDCap<1 Then Return
    $PB_IDBusy=True
    $PB_LockpickBusy=True
    $PB_LockpickCancel=False
    $PB_LockpickAutoVisit=False
    $PB_LockpickClock=TimerInit()
    Local $x=Agent_GetAgentInfo(-2,"X"),$y=Agent_GetAgentInfo(-2,"Y"),$walletFloor=Item_GetInventoryInfo("GoldCharacter"),$pending=0,$merchant=PB_FindSupplyMerchant()
    If $merchant Then
        Local $timer=TimerInit(),$ptr=0
        Local $ready=PB_ReadyKitMerchant($merchant)
        For $visit=1 To 2
            If Not $ready Or Not PB_LockpickActive() Or ($automatic And Not $PB_IDAuto) Then ExitLoop
            $ptr=Merchant_GetMerchantItemPtr(5899)
            If $ptr=0 Or GetDistance(-2,$merchant)>160 Then
                $PB_IDStatus="Superior identification kit stock not confirmed."
                ExitLoop
            EndIf
            Local $price=Item_GetItemInfoByPtr($ptr,"Value")*2,$before=PB_ReadIDUses(),$wallet=Item_GetInventoryInfo("GoldCharacter"),$storage=Item_GetInventoryInfo("GoldStorage"),$offerID=Item_GetItemInfoByPtr($ptr,"ItemID")
            $PB_IDStatus=PB_KitReason($before,$price,$wallet,$storage)
            If $PB_IDStatus<>"" Then ExitLoop
            If CountSlots()<1 Then
                $PB_IDStatus="No free slot for identification kit."
                ExitLoop
            EndIf
            Local $totalBefore=$wallet+$storage,$storageFunding=$PB_IDUseStorage
            If $storageFunding Then
                $pending=$price
                Item_WithdrawGold($price)
                $timer=TimerInit()
                Local $funded=False
                While PB_LockpickActive()
                    If Item_GetInventoryInfo("GoldCharacter")=$wallet+$price And Item_GetInventoryInfo("GoldStorage")=$storage-$price Then
                        $funded=True
                        ExitLoop
                    EndIf
                    If TimerDiff($timer)>2000 Then ExitLoop
                    Sleep(50)
                WEnd
                If Not $funded Then
                    $PB_IDStatus="Exact kit funding not confirmed; no purchase sent."
                    ExitLoop
                EndIf
                PB_Log("ID KIT FUNDING CONFIRMED: " & $price & " storage gold withdrawn")
            EndIf
            If Not PB_LockpickActive() Or ($automatic And Not $PB_IDAuto) Then ExitLoop
            If Not PB_ReadyKitMerchant($merchant) Then ExitLoop
            $ptr=Merchant_GetMerchantItemPtr(5899)
            If $ptr=0 Then
                $PB_IDStatus="Kit stock disappeared after funding; no purchase sent."
                ExitLoop
            EndIf
            If Item_GetItemInfoByPtr($ptr,"ItemID")<>$offerID Or Item_GetItemInfoByPtr($ptr,"Value")*2<>$price Or $PB_IDUseStorage<>$storageFunding Then
                $PB_IDStatus="Kit offer or funding choice changed; no purchase sent."
                ExitLoop
            EndIf
            $PB_IDStatus=PB_KitReason($before,$price,$wallet,$storage)
            If $PB_IDStatus<>"" Then ExitLoop
            PB_Log("ID KIT BUY REQUEST: offer=" & $offerID & " | price=" & $price & " | distance=" & Round(GetDistance(-2,$merchant)) & " | wallet=" & Item_GetInventoryInfo("GoldCharacter") & " | uses before=" & $before)
            If Not Merchant_BuyItem(5899,1,False) Then
                $PB_IDStatus="Kit purchase command rejected."
                ExitLoop
            EndIf
            $timer=TimerInit()
            Local $confirmed=False
            While PB_LockpickActive()
                If PB_ReadIDUses()>$before And Item_GetInventoryInfo("GoldCharacter")+Item_GetInventoryInfo("GoldStorage")=$totalBefore-$price Then
                    $confirmed=True
                    ExitLoop
                EndIf
                If TimerDiff($timer)>5000 Then ExitLoop
                Sleep(50)
            WEnd
            If Not $confirmed Then
                $PB_IDStatus="Kit purchase unconfirmed; no retry. Uses=" & PB_ReadIDUses() & " (before " & $before & "), wallet=" & Item_GetInventoryInfo("GoldCharacter") & ", storage=" & Item_GetInventoryInfo("GoldStorage")
                ExitLoop
            EndIf
            $pending=0
            $PB_IDBought+=1
            $PB_IDStatus="Superior identification kit purchase confirmed."
            PB_Log($PB_IDStatus)
        Next
    Else
        $PB_IDStatus="Cannot locate Kaineng merchant; move near Natsuko or Ryukichi."
    EndIf
    If $PB_LockpickCancel Then $PB_IDStatus="Kit restocking cancelled. Check supplies before retrying."
    PB_Log("ID KIT VISIT RESULT: " & $PB_IDStatus)
    PB_LockpickRefund($pending,$walletFloor)
    PB_SupplyReturnToOrigin($x,$y)
    $PB_LockpickBusy=False
    $PB_IDBusy=False
    PB_RefreshSupplies(True)
EndFunc

Func PB_ReadyKitMerchant($merchant)
    Agent_GoNPC($merchant)
    Local $clock=TimerInit(),$arrived=0,$reopened=False
    While PB_LockpickActive()
        If GetDistance(-2,$merchant)<=160 Then
            If Not $reopened Then
                ; A cached catalogue is not proof that a fresh interaction completed.
                Agent_GoNPC($merchant)
                $arrived=TimerInit()
                $reopened=True
            EndIf
            If TimerDiff($arrived)>=700 Then
                Local $offer=Merchant_GetMerchantItemPtr(5899)
                If $offer<>0 Then
                    PB_Log("ID KIT MERCHANT READY: distance=" & Round(GetDistance(-2,$merchant)) & " | offer=" & Item_GetItemInfoByPtr($offer,"ItemID"))
                    Return True
                EndIf
            EndIf
        Else
            $reopened=False
        EndIf
        If TimerDiff($clock)>20000 Then ExitLoop
        Sleep(100)
    WEnd
    $PB_IDStatus="Merchant interaction/kit stock not ready at close range; no buy sent."
    Return False
EndFunc
