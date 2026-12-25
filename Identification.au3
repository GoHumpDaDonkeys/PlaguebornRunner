#include-once
Func PB_ShouldIdentify($identified,$rarity,$kind,$armor,$tracked,$plagueborn,$armorEnabled=True)
    If $identified Then Return False
    If $armor And $armorEnabled Then Return True
    ; Carried gold gear is eligible regardless of the pickup ledger.
    If $rarity=2624 And ($kind>=0 Or $armor) Then Return True
    If $rarity=2626 And $kind=0 And $plagueborn Then Return True
    Return $tracked
EndFunc
Func PB_IdentifyCarriedItem($bag,$slot,$expectedID)
    If $PB_Stop Or $PB_Exit Then Return False
    Local $item=Item_GetItemBySlot($bag,$slot)
    If $item=0 Then Return False
    If Item_GetItemInfoByPtr($item,"ItemID")<>$expectedID Then
        PB_Log("IDENTIFY SKIPPED: bag slot changed; no command sent")
        Return False
    EndIf
    If Item_GetItemInfoByPtr($item,"IsIdentified") Then Return True
    Local $uses=PB_ReadIDUses()
    PB_Log("IDENTIFY REQUEST: item=" & $expectedID & " | bag=" & $bag & " slot=" & $slot & " | kit uses=" & $uses)
    If $uses<1 Then
        PB_Log("IDENTIFY FAILED: no identification kit uses available")
        Return False
    EndIf
    Local $trackedForSale=PB_SaleTracked($item,$bag,$slot)
    ; Pass the freshly verified ID; the library resolves its own current pointer.
    Local $sent=Item_IdentifyItem($expectedID)
    $item=Item_GetItemBySlot($bag,$slot)
    If $item<>0 Then
        If Item_GetItemInfoByPtr($item,"ItemID")=$expectedID And Item_GetItemInfoByPtr($item,"IsIdentified") Then
            If $trackedForSale Then PB_TrackLootByID($expectedID)
            PB_Log("IDENTIFY CONFIRMED: item=" & $expectedID)
            Return True
        EndIf
    EndIf
    PB_Log("IDENTIFY FAILED: item=" & $expectedID & " | library result=" & Number($sent) & "; no automatic retry")
    Return False
EndFunc
