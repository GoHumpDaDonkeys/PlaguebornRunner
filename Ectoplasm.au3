#include-once
Global $PB_EctoEnabled=False,$PB_EctoThreshold=900,$PB_EctoReserve=800,$PB_EctoMaxPrice=10000,$PB_EctoLimit=5
Global $PB_EctoQuoteRequest=False,$PB_EctoBuyRequest=False,$PB_EctoBusy=False,$PB_EctoCancel=False
Global $PB_EctoPrice=0,$PB_EctoBought=0,$PB_EctoSpent=0,$PB_EctoStored=0,$PB_EctoClock=0,$PB_EctoTraderModel=0
Global $PB_EctoStatus="Disabled. Configure limits, then enable when ready.",$PB_EctoStorageGold=0

Func PB_EctoMessage($message)
    $PB_EctoStatus=$message
    PB_Log("Ecto: " & $message)
EndFunc

Func PB_EctoActive()
    Return PB_StorageActive() And Map_GetMapID()=194 And Not $PB_EctoCancel And TimerDiff($PB_EctoClock)<60000
EndFunc

Func PB_EctoBudgetReason($storage,$wallet,$price,$visitCount=0)
    If Not $PB_EctoEnabled Then Return "Automatic ectoplasm buying is disabled"
    If $PB_EctoThreshold<1 Or $PB_EctoThreshold>1000 Or $PB_EctoReserve<0 Or $PB_EctoReserve>$PB_EctoThreshold Then Return "Choose a valid threshold and reserve (reserve cannot exceed threshold)"
    If $PB_EctoLimit<1 Or $PB_EctoLimit>100 Then Return "Purchase limit must be 1-100 ectos per visit"
    If $visitCount>=$PB_EctoLimit Then Return "Purchase limit reached for this visit"
    If $visitCount=0 And $storage<=$PB_EctoThreshold*1000 Then Return "Storage platinum is not above the configured threshold"
    If $price<=0 Or $PB_EctoMaxPrice<=0 Or $price>$PB_EctoMaxPrice Then Return "Quote is missing or above the maximum price"
    If $storage-$price<$PB_EctoReserve*1000 Then Return "Buying would cross the storage reserve"
    If $wallet+$price>100000 Then Return "Character wallet lacks room for the exact withdrawal"
    Return ""
EndFunc

Func PB_FindEctoTrader()
    Local $agents=Agent_GetAgentArray($GC_I_AGENT_TYPE_LIVING),$clock=TimerInit()
    For $i=1 To $agents[0]
        If Not PB_EctoActive() Then Return 0
        If Not Agent_GetAgentInfo($agents[$i],"IsNPC") Then ContinueLoop
        If $PB_EctoTraderModel<>0 And Agent_GetAgentInfo($agents[$i],"ModelID")=$PB_EctoTraderModel Then Return $agents[$i]
        If StringInStr(Agent_GetAgentInfo($agents[$i],"Name"),"Jiazhen Li") Then
            $PB_EctoTraderModel=Agent_GetAgentInfo($agents[$i],"ModelID")
            Return $agents[$i]
        EndIf
        If TimerDiff($clock)>10000 Then ExitLoop
    Next
    Return 0
EndFunc

Func PB_EctoQuote($trader)
    Local $quote[3]=[0,0,0] ; item ID, quote ID, unit gold price
    If Not PB_EctoActive() Or $trader=0 Then Return $quote
    Agent_GoNPC($trader)
    Local $wait=TimerInit(),$itemID=0
    While PB_EctoActive()
        Local $items=Item_GetItemArray()
        For $i=1 To $items[0]
            Local $item=$items[$i]
            If Item_GetItemInfoByPtr($item,"ModelID")<>930 Then ContinueLoop
            If Item_GetItemInfoByPtr($item,"Bag")<>0 Or Item_GetItemInfoByPtr($item,"AgentID")<>0 Then ContinueLoop
            $itemID=Item_GetItemInfoByPtr($item,"ItemID")
            ExitLoop
        Next
        If $itemID<>0 And GetDistance(-2,$trader)<350 Then ExitLoop
        If TimerDiff($wait)>25000 Then
            PB_EctoMessage("Trader did not open. Move near Jiazhen Li and retry.")
            Return $quote
        EndIf
        Sleep(100)
    WEnd
    If Not PB_EctoActive() Or $itemID=0 Then Return $quote
    Merchant_ClearTraderQuote()
    Local $previous=Merchant_GetTraderQuoteID()
    DllStructSetData($g_d_RequestQuote,2,$itemID)
    Core_Enqueue($g_p_RequestQuote,8)
    $wait=TimerInit()
    While PB_EctoActive()
        If Merchant_GetTraderQuoteID()<>$previous And Merchant_GetTraderCostID()=$itemID And Merchant_GetTraderCostValue()>0 Then
            $quote[0]=$itemID
            $quote[1]=Merchant_GetTraderQuoteID()
            $quote[2]=Merchant_GetTraderCostValue()
            $PB_EctoPrice=$quote[2]
            PB_EctoMessage("Live ectoplasm quote: " & $quote[2] & " gold each")
            Return $quote
        EndIf
        If TimerDiff($wait)>2500 Then ExitLoop
        Sleep(50)
    WEnd
    PB_EctoMessage("No fresh matching ectoplasm quote received")
    Return $quote
EndFunc

Func PB_EctoQuoteStillValid(ByRef $quote)
    Return $quote[0]>0 And $quote[2]>0 And Merchant_GetTraderQuoteID()=$quote[1] And Merchant_GetTraderCostID()=$quote[0] And Merchant_GetTraderCostValue()=$quote[2]
EndFunc

Func PB_FindCarriedEcto()
    For $bag=1 To 4
        For $slot=1 To Item_GetBagInfo(Item_GetBagPtr($bag),"Slots")
            Local $item=Item_GetItemBySlot($bag,$slot)
            If $item<>0 And Item_GetItemInfoByPtr($item,"ModelID")=930 Then Return Item_GetItemInfoByPtr($item,"ItemID")
        Next
    Next
    Return 0
EndFunc

Func PB_EctoReturnFunds($walletFloor)
    If Not PB_StorageActive() Then Return
    Local $excess=Item_GetInventoryInfo("GoldCharacter")-$walletFloor
    If $excess>0 Then
        Local $beforeStorage=Item_GetInventoryInfo("GoldStorage")
        Item_DepositGold($excess)
        Local $wait=TimerInit(),$returned=False
        While PB_StorageActive()
            If Item_GetInventoryInfo("GoldCharacter")=$walletFloor And Item_GetInventoryInfo("GoldStorage")=$beforeStorage+$excess Then
                $returned=True
                ExitLoop
            EndIf
            If TimerDiff($wait)>2000 Then ExitLoop
            Sleep(50)
        WEnd
        If $returned Then
            PB_EctoMessage("Unspent withdrawal returned to storage: " & $excess & " gold")
        Else
            PB_EctoMessage("Unspent withdrawal return was not confirmed; inspect character wallet")
        EndIf
    EndIf
EndFunc

Func PB_EctoReturnToOrigin($x,$y)
    If Not PB_StorageActive() Then Return
    If ComputeDistance(Agent_GetAgentInfo(-2,"X"),Agent_GetAgentInfo(-2,"Y"),$x,$y)<120 Then Return
    Map_Move($x,$y,0)
    Local $wait=TimerInit()
    While PB_StorageActive()
        If ComputeDistance(Agent_GetAgentInfo(-2,"X"),Agent_GetAgentInfo(-2,"Y"),$x,$y)<120 Then Return
        If TimerDiff($wait)>25000 Then
            If $PB_Running Then PB_Halt("Trader visit finished; return to a Kaineng spawn/exit position before resuming")
            Return
        EndIf
        Sleep(100)
    WEnd
EndFunc

Func PB_EctoProcess($buy=False)
    If $PB_EctoBusy Then Return
    If Not PB_StorageActive() Or Map_GetMapID()<>194 Then
        PB_EctoMessage("Ectoplasm service requires a fully loaded Kaineng Center")
        Return
    EndIf
    $PB_EctoStorageGold=Item_GetInventoryInfo("GoldStorage")
    If $buy Then
        If Not $PB_EctoEnabled Then
            PB_EctoMessage("Enable ectoplasm buying before starting a purchase visit")
            Return
        EndIf
        If $PB_EctoStorageGold<=$PB_EctoThreshold*1000 Then
            PB_EctoMessage("Storage platinum is not above the configured threshold")
            Return
        EndIf
    EndIf
    $PB_EctoBusy=True
    $PB_EctoCancel=False
    $PB_EctoClock=TimerInit()
    Local $originX=Agent_GetAgentInfo(-2,"X"),$originY=Agent_GetAgentInfo(-2,"Y")
    Local $walletFloor=Item_GetInventoryInfo("GoldCharacter"),$count=0
    If Not PB_OpenStorageSafe() Then
        $PB_EctoBusy=False
        PB_EctoMessage("Storage connection not validated; visit cancelled")
        Return
    EndIf
    Local $trader=PB_FindEctoTrader()
    If $trader=0 Then
        PB_EctoMessage("Cannot locate Jiazhen Li. Move near the rare material trader and check quote again.")
    Else
        While PB_EctoActive()
            Local $quote=PB_EctoQuote($trader)
            If $quote[2]=0 Or Not $buy Or Not PB_EctoActive() Then ExitLoop
            Local $storage=Item_GetInventoryInfo("GoldStorage"),$wallet=Item_GetInventoryInfo("GoldCharacter")
            Local $reason=PB_EctoBudgetReason($storage,$wallet,$quote[2],$count)
            If $reason<>"" Then
                PB_EctoMessage($reason)
                ExitLoop
            EndIf
            If CountSlots()<1 Then
                PB_EctoMessage("No free carried slot; purchase skipped")
                ExitLoop
            EndIf
            Local $plan=PB_TomeDestination(930)
            If $plan[0]=0 Then
                PB_EctoMessage("No accessible storage capacity for ectoplasm; purchase skipped")
                ExitLoop
            EndIf
            Local $beforeQty=PB_CarriedModelQty(930),$beforeTotal=$storage+$wallet,$cost=$quote[2]
            Item_WithdrawGold($cost)
            Local $wait=TimerInit(),$funded=False
            While PB_EctoActive()
                If Item_GetInventoryInfo("GoldCharacter")=$wallet+$cost And Item_GetInventoryInfo("GoldStorage")=$storage-$cost Then
                    $funded=True
                    ExitLoop
                EndIf
                If TimerDiff($wait)>2000 Then ExitLoop
                Sleep(50)
            WEnd
            If Not $funded Then
                PB_EctoMessage("Exact gold withdrawal was not confirmed; no purchase sent")
                ExitLoop
            EndIf
            If Not PB_EctoActive() Or Not $PB_EctoEnabled Or Not PB_EctoQuoteStillValid($quote) Then
                PB_EctoMessage("Quote changed or buying cancelled; no purchase sent")
                ExitLoop
            EndIf
            Core_Enqueue($g_p_TraderBuy,4)
            $wait=TimerInit()
            Local $confirmed=False
            While PB_EctoActive()
                If PB_CarriedModelQty(930)=$beforeQty+1 And Item_GetInventoryInfo("GoldCharacter")+Item_GetInventoryInfo("GoldStorage")=$beforeTotal-$cost Then
                    $confirmed=True
                    ExitLoop
                EndIf
                If TimerDiff($wait)>2500 Then ExitLoop
                Sleep(50)
            WEnd
            If Not $confirmed Then
                PB_EctoMessage("Purchase not confirmed; no retry. Inspect wallet and items.")
                ExitLoop
            EndIf
            $count+=1
            $PB_EctoBought+=1
            $PB_EctoSpent+=$cost
            PB_EctoMessage("ECTO PURCHASE CONFIRMED: 1 glob for " & $cost & " gold")
            If PB_StoreEctos(PB_FindCarriedEcto(),1)<>1 Then
                PB_EctoMessage("Purchased ectoplasm storage not confirmed; no further purchases")
                ExitLoop
            EndIf
            If $count>=$PB_EctoLimit Then
                PB_EctoMessage("Purchase limit reached for this visit")
                ExitLoop
            EndIf
        WEnd
    EndIf
    PB_EctoReturnFunds($walletFloor)
    PB_EctoReturnToOrigin($originX,$originY)
    $PB_EctoStorageGold=Item_GetInventoryInfo("GoldStorage")
    $PB_EctoBusy=False
EndFunc

Func PB_StoreEctos($id,$limit=0)
    Local $moved=0
    If Not PB_StorageActive() Then
        PB_EctoMessage("Ectoplasm storage requires an attached, stopped or running character in town")
        Return 0
    EndIf
    Local $source=PB_FindCarriedItem($id)
    If $source=0 Then Return 0
    Local $model=Item_GetItemInfoByPtr($source,"ModelID"),$sourceQty=Item_GetItemInfoByPtr($source,"Quantity")
    If ($model<>930) Or $sourceQty<=0 Then Return 0
    If $limit<=0 Or $limit>$sourceQty Then $limit=$sourceQty
    If Not PB_OpenStorageSafe() Then Return $moved
    Local $openClock=TimerInit(),$plan
    Do
        If Not PB_StorageActive() Then Return $moved
        Sleep(100)
        $plan=PB_TomeDestination($model)
        If $plan[0]<>0 Then ExitLoop
    Until TimerDiff($openClock)>2500
    While $moved<$limit And PB_StorageActive()
        $source=PB_FindCarriedItem($id)
        If $source=0 Then ExitLoop
        If Item_GetItemInfoByPtr($source,"ModelID")<>$model Then ExitLoop
        $plan=PB_TomeDestination($model)
        If $plan[0]=0 Then
            PB_EctoMessage("Storage full/unavailable; remaining " & "Glob of Ectoplasm" & " retained in bags")
            Return $moved
        EndIf
        Local $target=Item_GetItemBySlot($plan[0],$plan[1]),$beforeTarget=0
        If $target<>0 And Item_GetItemInfoByPtr($target,"ItemID")<>0 Then
            If Item_GetItemInfoByPtr($target,"ModelID")<>$model Then Return $moved
            $beforeTarget=Item_GetItemInfoByPtr($target,"Quantity")
        EndIf
        Local $amount=_Min(_Min($limit-$moved,250-$beforeTarget),Item_GetItemInfoByPtr($source,"Quantity"))
        If $amount<=0 Then Return $moved
        Local $beforeCarried=PB_CarriedModelQty($model)
        PB_EctoMessage("Storing " & $amount & " " & "Glob of Ectoplasm" & ($beforeTarget ? " into matching stack" : " into empty slot"))
        Item_MoveItem_($source,$plan[0],$plan[1],$amount)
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
            PB_EctoMessage("Ectoplasm transfer not confirmed; stopped without retrying. Inspect carried/storage quantities.")
            Return $moved
        EndIf
        $moved+=$amount
        $PB_EctoStored+=$amount
        PB_EctoMessage("ECTO STORAGE CONFIRMED: " & $amount & " " & "Glob of Ectoplasm" & " | tab=" & $plan[0]-$GC_I_INVENTORY_STORAGE1+1 & ", slot=" & $plan[1] & ", stack=" & $beforeTarget+$amount)
    WEnd
    Return $moved
EndFunc
