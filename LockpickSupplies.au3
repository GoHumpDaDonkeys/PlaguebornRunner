#include-once
Global $PB_LockpickAuto=False,$PB_LockpickBelow=10,$PB_LockpickTarget=50,$PB_LockpickReserve=10000,$PB_LockpickMaxPrice=1500,$PB_LockpickUseStorage=False
Global $PB_LockpickRequest=False,$PB_LockpickBusy=False,$PB_LockpickCancel=False,$PB_LockpickAutoVisit=False,$PB_LockpickClock=0
Global $PB_LockpickUnitPrice=1500,$PB_LockpickBought=0,$PB_LockpickSpent=0,$PB_LockpickMerchantModel=0
Global $PB_LockpickStatus="Auto-buy is off. Attach in town to check supplies."

Func PB_LockpickMessage($text)
    $PB_LockpickStatus=$text
    PB_Log("Supplies: " & $text)
EndFunc

Func PB_LockpickActive()
    Return PB_StorageActive() And Map_GetMapID()=194 And Not $PB_LockpickCancel And (Not $PB_LockpickAutoVisit Or $PB_LockpickAuto) And TimerDiff($PB_LockpickClock)<60000
EndFunc

Func PB_LockpickConfigReason()
    If $PB_LockpickBelow<1 Or $PB_LockpickBelow>249 Or $PB_LockpickTarget<=$PB_LockpickBelow Or $PB_LockpickTarget>250 Then Return "Use a trigger of 1-249 and a higher target up to 250"
    If $PB_LockpickReserve<0 Or $PB_LockpickReserve>1000000 Then Return "Choose a nonnegative gold reserve up to 1,000,000"
    If $PB_LockpickMaxPrice<1 Or $PB_LockpickMaxPrice>100000 Then Return "Choose a positive unit price cap up to 100,000 gold"
    Return ""
EndFunc

Func PB_LockpickBudgetReason($count,$price,$wallet,$storage)
    Local $config=PB_LockpickConfigReason()
    If $config<>"" Then Return $config
    If $count>=$PB_LockpickTarget Then Return "Restock target reached"
    If $price<=0 Or $price>$PB_LockpickMaxPrice Then Return "Merchant price is missing or above your unit cap"
    If $PB_LockpickUseStorage Then
        If $storage-$price<$PB_LockpickReserve Then Return "Storage gold reserve would be crossed"
        If $wallet+$price>100000 Then Return "Wallet lacks room for exact storage funding"
    Else
        If $wallet-$price<$PB_LockpickReserve Then Return "Character gold reserve would be crossed"
    EndIf
    Return ""
EndFunc

Func PB_FindSupplyMerchant()
    Local $agents=Agent_GetAgentArray($GC_I_AGENT_TYPE_LIVING),$clock=TimerInit()
    For $i=1 To $agents[0]
        If Not PB_LockpickActive() Then Return 0
        If Not Agent_GetAgentInfo($agents[$i],"IsNPC") Then ContinueLoop
        If $PB_LockpickMerchantModel<>0 And Agent_GetAgentInfo($agents[$i],"ModelID")=$PB_LockpickMerchantModel Then Return $agents[$i]
        Local $name=Agent_GetAgentInfo($agents[$i],"Name")
        If StringInStr($name,"Natsuko") Or StringInStr($name,"Ryukichi") Then
            $PB_LockpickMerchantModel=Agent_GetAgentInfo($agents[$i],"ModelID")
            Return $agents[$i]
        EndIf
        If TimerDiff($clock)>10000 Then ExitLoop
    Next
    Return 0
EndFunc

Func PB_LockpickOffer($merchant)
    Local $offer[2]=[0,0] ; merchant item ID and verified unit cost
    If Not PB_LockpickActive() Then Return $offer
    Agent_GoNPC($merchant)
    Local $wait=TimerInit()
    While PB_LockpickActive()
        Local $item=Merchant_GetMerchantItemPtr(22751)
        If $item<>0 And GetDistance(-2,$merchant)<350 Then
            If Item_GetItemInfoByPtr($item,"ModelID")=22751 Then
                $offer[0]=Item_GetItemInfoByPtr($item,"ItemID")
                $offer[1]=Item_GetItemInfoByPtr($item,"Value")*2
                If $offer[0]>0 And $offer[1]>0 Then Return $offer
            EndIf
        EndIf
        If TimerDiff($wait)>25000 Then ExitLoop
        Sleep(100)
    WEnd
    PB_LockpickMessage("Merchant stock not confirmed; move near Natsuko or Ryukichi and retry")
    Return $offer
EndFunc

Func PB_LockpickRefund($amount,$walletFloor)
    If $amount<=0 Or Not PB_StorageActive() Then Return
    Local $excess=_Min($amount,Item_GetInventoryInfo("GoldCharacter")-$walletFloor)
    If $excess<=0 Then
        PB_LockpickMessage("Unspent funding could not be reconciled; inspect character gold")
        Return
    EndIf
    Local $storage=Item_GetInventoryInfo("GoldStorage"),$wallet=Item_GetInventoryInfo("GoldCharacter")
    Item_DepositGold($excess)
    Local $wait=TimerInit()
    While PB_StorageActive()
        If Item_GetInventoryInfo("GoldStorage")=$storage+$excess And Item_GetInventoryInfo("GoldCharacter")=$wallet-$excess Then
            PB_LockpickMessage("Unspent storage funding returned: " & $excess & " gold")
            Return
        EndIf
        If TimerDiff($wait)>2000 Then ExitLoop
        Sleep(50)
    WEnd
    PB_LockpickMessage("Funding return unconfirmed; inspect gold balances")
EndFunc

Func PB_SupplyReturnToOrigin($x,$y)
    ; Active runs continue from the merchant instead of backtracking to spawn.
    If PB_Active() Then
        PB_Log("Town service finished; continuing toward the Bukdek exit")
        Return
    EndIf
    If Not PB_StorageActive() Then Return
    If ComputeDistance(Agent_GetAgentInfo(-2,"X"),Agent_GetAgentInfo(-2,"Y"),$x,$y)<120 Then Return
    Map_Move($x,$y,0)
    Local $wait=TimerInit()
    While PB_StorageActive()
        If ComputeDistance(Agent_GetAgentInfo(-2,"X"),Agent_GetAgentInfo(-2,"Y"),$x,$y)<120 Then Return
        If TimerDiff($wait)>25000 Then
            If $PB_Running Then PB_Halt("Restock visit finished; reposition near the Kaineng spawn/exit before resuming")
            Return
        EndIf
        Sleep(100)
    WEnd
EndFunc

Func PB_RestockLockpicks($automatic=False)
    If $PB_LockpickBusy Then Return
    If Not PB_StorageActive() Or Map_GetMapID()<>194 Then
        PB_LockpickMessage("Restocking requires an attached character in fully loaded Kaineng")
        Return
    EndIf
    $PB_Lockpicks=GetNumberOfLockpicks()
    Local $config=PB_LockpickConfigReason()
    If $config<>"" Then
        PB_LockpickMessage($config)
        Return
    EndIf
    If $automatic And (Not $PB_LockpickAuto Or $PB_Lockpicks>=$PB_LockpickBelow) Then Return
    If $PB_Lockpicks>=$PB_LockpickTarget Then
        PB_LockpickMessage("Already at or above the restock target")
        Return
    EndIf
    $PB_LockpickBusy=True
    $PB_LockpickCancel=False
    $PB_LockpickAutoVisit=$automatic
    $PB_LockpickClock=TimerInit()
    Local $originX=Agent_GetAgentInfo(-2,"X"),$originY=Agent_GetAgentInfo(-2,"Y"),$walletFloor=Item_GetInventoryInfo("GoldCharacter"),$pending=0,$bought=0
    PB_LockpickMessage("Finding a Kaineng merchant for lockpicks")
    Local $merchant=PB_FindSupplyMerchant()
    If $merchant=0 Then
        PB_LockpickMessage("Cannot locate Natsuko or Ryukichi; move near a merchant and retry")
    Else
        Local $offer=PB_LockpickOffer($merchant)
        While PB_LockpickActive() And $offer[0]>0 And $offer[1]>0
            Local $count=GetNumberOfLockpicks(),$wallet=Item_GetInventoryInfo("GoldCharacter"),$storage=Item_GetInventoryInfo("GoldStorage"),$price=$offer[1]
            $PB_LockpickUnitPrice=$price
            Local $reason=PB_LockpickBudgetReason($count,$price,$wallet,$storage)
            If $reason<>"" Then
                PB_LockpickMessage($reason)
                ExitLoop
            EndIf
            If CountSlots()<1 Then
                PB_LockpickMessage("No free bag slot; restocking skipped")
                ExitLoop
            EndIf
            Local $totalBefore=$wallet+$storage,$wait=TimerInit()
            If $PB_LockpickUseStorage Then
                Item_WithdrawGold($price)
                $pending=$price
                Local $funded=False
                While PB_LockpickActive()
                    If Item_GetInventoryInfo("GoldCharacter")=$wallet+$price And Item_GetInventoryInfo("GoldStorage")=$storage-$price Then
                        $funded=True
                        ExitLoop
                    EndIf
                    If TimerDiff($wait)>2000 Then ExitLoop
                    Sleep(50)
                WEnd
                If Not $funded Then
                    PB_LockpickMessage("Exact storage funding not confirmed; no buy sent")
                    ExitLoop
                EndIf
            EndIf
            If Not PB_LockpickActive() Then ExitLoop
            Local $current=Merchant_GetMerchantItemPtr(22751)
            If $current=0 Then ExitLoop
            If Item_GetItemInfoByPtr($current,"ItemID")<>$offer[0] Or Item_GetItemInfoByPtr($current,"Value")*2<>$price Then
                PB_LockpickMessage("Merchant offer changed; no buy sent")
                ExitLoop
            EndIf
            If PB_LockpickBudgetReason($count,$price,$wallet,$storage)<>"" Then ExitLoop
            If Not Merchant_BuyItem(22751,1,False) Then
                PB_LockpickMessage("Merchant purchase command rejected")
                ExitLoop
            EndIf
            $wait=TimerInit()
            Local $confirmed=False
            While PB_LockpickActive()
                If GetNumberOfLockpicks()=$count+1 And Item_GetInventoryInfo("GoldCharacter")+Item_GetInventoryInfo("GoldStorage")=$totalBefore-$price Then
                    $confirmed=True
                    ExitLoop
                EndIf
                If TimerDiff($wait)>2500 Then ExitLoop
                Sleep(50)
            WEnd
            If Not $confirmed Then
                PB_LockpickMessage("Lockpick purchase unconfirmed; no retry. Inspect bags and gold.")
                ExitLoop
            EndIf
            $pending=0
            $bought+=1
            $PB_LockpickBought+=1
            $PB_LockpickSpent+=$price
            $PB_Lockpicks=GetNumberOfLockpicks()
            PB_LockpickMessage("LOCKPICK PURCHASE CONFIRMED: +1 | count=" & $PB_Lockpicks & " | cost=" & $price & " gold")
            If $PB_Lockpicks>=$PB_LockpickTarget Then
                PB_LockpickMessage("Restock complete: " & $PB_Lockpicks & " lockpicks; bought " & $bought)
                ExitLoop
            EndIf
        WEnd
    EndIf
    PB_LockpickRefund($pending,$walletFloor)
    PB_SupplyReturnToOrigin($originX,$originY)
    $PB_Lockpicks=GetNumberOfLockpicks()
    $PB_LockpickBusy=False
EndFunc
