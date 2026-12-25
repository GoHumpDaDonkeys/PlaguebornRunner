#include-once
Global Const $PB_CONFIG = @ScriptDir & "\Config\Settings.ini"
Global Const $PB_COLLECTION = @ScriptDir & "\Config\Collection.ini"
; Target columns: kind, requirement, attribute, first mod, second mod, keep, owned, max-only.
Global $PB_Targets[0][9]
Global $PB_Runes[0][3]
Global $PB_Attrs[31][2] = [["Any",-1],["Strength",17],["Tactics",21],["Fast Casting",0],["Illusion Magic",1],["Domination Magic",2],["Inspiration Magic",3],["Blood Magic",4],["Death Magic",5],["Soul Reaping",6],["Curses",7],["Air Magic",8],["Earth Magic",9],["Fire Magic",10],["Water Magic",11],["Healing Prayers",13],["Smiting Prayers",14],["Divine Favor",16],["Communing",32],["Channeling Magic",34],["Protection Prayers",15],["Restoration Magic",33],["Spawning Power",36],["Energy Storage",12],["Swordsmanship",20],["Axe Mastery",18],["Hammer Mastery",19],["Marksmanship",25],["Dagger Mastery",29],["Expertise",23],["Beast Mastery",22]]
Global $PB_Mods[32][2] = [["Any", ""],["-2 wE", "02008820"],["-2 wStance", "0200A820"],["+10 vs Demons", "0A084821"],["+10 vs Undead", "0A004821"],["+30 HP", "001E4823"],["+45 wE", "002D6823"],["-5 (20%)", "05147820"],["20/20 matching", "STAFF2020"],["15^50", "0F327822"],["+5 energy", "0500D822"],["15/-1 health (inherent candidate)", "DUALVAMP"],["10/10 universal", "CASTER1010"],["15% while enchanted", "0F006822"],["15% while in stance", "0F00A822"],["+45 while in stance", "002D8823"],["-3 while hexed", "03009820"],["+10 vs Fire", "0A051821"],["+10 vs Cold", "0A031821"],["+10 vs Slashing", "0A021821"],["+10 vs Piercing", "0A011821"],["+10 vs Lightning", "0A041821"],["+10 vs Earth", "0A0B1821"],["+10 vs Blunt", "0A001821"],["+60 while hexed", "003C7823"],["+9 vs Demons", "09084821"],["19/19 matching", "FOCUS1919"],["20 HCT / 19 HSR matching", "FOCUS2019"],["19 HCT / 20 HSR matching", "FOCUS1920"],["15/-1 energy (dual zealous candidate)", "DUALZEALOUS"],["Two max shield mods","SHIELDPAIR"],["Hornbow only","HORNBOW"]]
Global $PB_Types[9] = ["Shield","Staff","Sword","Axe","Hammer","Bow","Daggers","Wand","Focus"]
Global $PB_NameKeys[0], $PB_NameValues[0]
Global $PB_Seen = "|", $PB_Recent = "", $PB_RuneHits = 0, $PB_RuleMatches = 0

Func PB_InitCollection()
    DirCreate(@ScriptDir & "\Config")
    If Not FileExists($PB_COLLECTION) Then
        For $a = 1 To 2
            PB_AddTarget(0,9,$a,1,3)
            PB_AddTarget(0,9,$a,1,4)
            PB_AddTarget(0,9,$a,5,3)
            PB_AddTarget(0,8,$a,0,0)
        Next
        For $a = 4 To 22
            PB_AddTarget(1,9,$a,8,0)
        Next
        PB_AddTarget(2,8,0,0,0)
        PB_AddTarget(2,9,0,9,0)
        PB_SaveCollection()
    Else
        Local $sections = IniReadSectionNames($PB_COLLECTION)
        If IsArray($sections) Then
            For $i=1 To $sections[0]
                If StringLeft($sections[$i],7) <> "Target_" Then ContinueLoop
                Local $n=UBound($PB_Targets)
                ReDim $PB_Targets[$n+1][9]
                Local $keys[9]=["Type","Requirement","Attribute","Mod1","Mod2","Keep","Owned","MaxOnly","Rarity"]
                For $j=0 To 8
                    $PB_Targets[$n][$j]=Number(IniRead($PB_COLLECTION,$sections[$i],$keys[$j],0))
                Next
                If $PB_Targets[$n][0]<0 Or $PB_Targets[$n][0]>8 Or $PB_Targets[$n][2]<0 Or $PB_Targets[$n][2]>=UBound($PB_Attrs) Or $PB_Targets[$n][3]<0 Or $PB_Targets[$n][3]>=UBound($PB_Mods) Or $PB_Targets[$n][4]<0 Or $PB_Targets[$n][4]>=UBound($PB_Mods) Then ReDim $PB_Targets[$n][9]
            Next
        EndIf
    EndIf
    Local $sections=IniReadSectionNames(@ScriptDir & "\Config\RuneCatalog.ini")
    If IsArray($sections) Then
        For $i=1 To $sections[0]
            Local $n=UBound($PB_Runes)
            ReDim $PB_Runes[$n+1][3]
            $PB_Runes[$n][0]=IniRead(@ScriptDir & "\Config\RuneCatalog.ini",$sections[$i],"Name",$sections[$i])
            $PB_Runes[$n][1]=IniRead(@ScriptDir & "\Config\RuneCatalog.ini",$sections[$i],"Pattern","")
            $PB_Runes[$n][2]=Number(IniRead($PB_CONFIG,"Runes",$PB_Runes[$n][1],0))
        Next
    EndIf
EndFunc

Func PB_AddTarget($kind,$req,$attr,$mod1,$mod2,$rarity=0)
    For $i=0 To UBound($PB_Targets)-1
        If $PB_Targets[$i][0]=$kind And $PB_Targets[$i][1]=$req And $PB_Targets[$i][2]=$attr And $PB_Targets[$i][3]=$mod1 And $PB_Targets[$i][4]=$mod2 And $PB_Targets[$i][8]=$rarity Then Return False
    Next
    Local $n=UBound($PB_Targets)
    ReDim $PB_Targets[$n+1][9]
    $PB_Targets[$n][0]=$kind
    $PB_Targets[$n][1]=$req
    $PB_Targets[$n][2]=$attr
    $PB_Targets[$n][3]=$mod1
    $PB_Targets[$n][4]=$mod2
    $PB_Targets[$n][5]=1
    $PB_Targets[$n][6]=0
    $PB_Targets[$n][7]=1
    $PB_Targets[$n][8]=$rarity
    Return True
EndFunc

Func PB_SaveCollection()
    ; Write new file then replace: a partial write must not erase collection progress.
    Local $tmp=$PB_COLLECTION & ".tmp"
    If UBound($PB_Targets)=0 Then Return False
    Local $data=""
    Local $keys[9]=["Type","Requirement","Attribute","Mod1","Mod2","Keep","Owned","MaxOnly","Rarity"]
    For $i=0 To UBound($PB_Targets)-1
        $data &= "[Target_" & $i & "]" & @CRLF
        For $j=0 To 8
             $data &= $keys[$j] & "=" & $PB_Targets[$i][$j] & @CRLF
        Next
    Next
    ; Numeric fields and ASCII keys, one write per snapshot.
    Local $handle=FileOpen($tmp,2+512)
    If $handle=-1 Then Return False
    Local $ok=FileWrite($handle,$data)
    FileClose($handle)
    If Not $ok Or FileGetSize($tmp)<>StringLen($data) Then Return False
    Return FileMove($tmp,$PB_COLLECTION,1)
EndFunc

Func PB_HasRecord($mods,$pattern)
    If $pattern="" Then Return True
    $mods=StringUpper(StringReplace($mods,"0x",""))
    For $i=1 To StringLen($mods) Step 8
        If StringMid($mods,$i,8)=StringUpper($pattern) Then Return True
    Next
    Return False
EndFunc

Func PB_ModMatch($mods,$index,$attr,$kind=-1)
    If $index=30 Then
        If $kind<>0 Then Return False
        Local $hits=0
        For $m=1 To 24
            If $m>=8 And $m<=14 Then ContinueLoop
            If PB_HasRecord($mods,$PB_Mods[$m][1]) Then $hits+=1
            If $hits>=2 Then Return True
        Next
        Return False
    EndIf
    If $index=31 Then Return $kind=5
    If $index=8 Then
        Local $hct=PB_HasRecord($mods,Hex($attr,2) & "141822")
        Local $hsr=PB_HasRecord($mods,Hex($attr,2) & "149823")
        If $kind=7 Or $kind=8 Then Return $hct And $hsr
        Return $hct And ($hsr Or PB_HasRecord($mods,"00142828"))
    EndIf
    If $index=11 Then
        ; Reject other unconditional-damage penalties paired with a vamp upgrade.
        Return PB_HasRecord($mods,"0F003822") And PB_HasRecord($mods,"0100E820") And Not PB_HasRecord($mods,"0500B820") And Not PB_HasRecord($mods,"0A001820") And Not PB_HasRecord($mods,"0100C820")
    EndIf
    If $index>=26 And $index<=28 Then
        If $kind<>8 Then Return False
        Local $hct=19,$hsr=19
        If $index=27 Then $hct=20
        If $index=28 Then $hsr=20
        Return PB_HasRecord($mods,Hex($attr,2) & Hex($hct,2) & "1822") And PB_HasRecord($mods,Hex($attr,2) & Hex($hsr,2) & "9823")
    EndIf
    If $index=29 Then Return PB_HasRecord($mods,"0F003822") And PB_HasRecord($mods,"0100C820") And Not PB_HasRecord($mods,"0100E820") And Not PB_HasRecord($mods,"0500B820") And Not PB_HasRecord($mods,"0A001820")
    If $index=12 Then
        If PB_HasRecord($mods,"000A0822") And PB_HasRecord($mods,"000AA823") Then Return True
        Return PB_HasRecord($mods,Hex($attr,2) & "0A1822") And PB_HasRecord($mods,Hex($attr,2) & "0A9823")
    EndIf
    Return PB_HasRecord($mods,$PB_Mods[$index][1])
EndFunc

Func PB_Kind($item)
    Local $t=Item_GetItemInfoByPtr($item,"ItemType")
    Switch $t
        Case 24
            Return 0
        Case 26
            Return 1
        Case 27
            Return 2
        Case 2
            Return 3
        Case 15
            Return 4
        Case 5
            Return 5
        Case 32
            Return 6
        Case 22
            Return 7
        Case 12
            Return 8
    EndSwitch
    Return -1
EndFunc

Func PB_IsArmor($item)
    Switch Item_GetItemInfoByPtr($item,"ItemType")
        Case 0,7,10,16,17,35
            Return True
    EndSwitch
    Return False
EndFunc

Func PB_IsPlagueborn($item)
    Local $name=StringLower(PB_ItemName($item))
    If StringInStr($name,"plagueborn") Then Return True
    ; The supplied runner's verified skin IDs for swords and shield variants.
    Switch Item_GetItemInfoByPtr($item,"ModelID")
        Case 796,959,960
            Return True
    EndSwitch
    Return False
EndFunc

Func PB_Matches($item,$i)
    If Not Item_GetItemInfoByPtr($item,"IsIdentified") Then Return False
    If $PB_Targets[$i][8]<>0 And Item_GetItemInfoByPtr($item,"Rarity")<>$PB_Targets[$i][8] Then Return False
    Local $kind=PB_Kind($item), $req=Item_GetItemReq($item), $attr=Item_GetItemAttribute($item)
    If $kind<>$PB_Targets[$i][0] Or $req<>$PB_Targets[$i][1] Then Return False
    If $PB_Attrs[$PB_Targets[$i][2]][1]<>-1 And $attr<>$PB_Attrs[$PB_Targets[$i][2]][1] Then Return False
    If $PB_Targets[$i][7] Then
        Local $maxes[9]=[16,22,22,28,35,28,17,22,12]
        If Item_GetItemMaxDmg($item)<>$maxes[$kind] Then Return False
    EndIf
    If Not PB_IsPlagueborn($item) Then Return False
    If $PB_Targets[$i][3]=31 Or $PB_Targets[$i][4]=31 Then
        If Not StringInStr(PB_ItemName($item),"Hornbow") Then Return False
    EndIf
    Local $mods=Item_GetModStruct($item)
    If ($PB_Targets[$i][3]=11 Or $PB_Targets[$i][4]=11 Or $PB_Targets[$i][3]=29 Or $PB_Targets[$i][4]=29) And Item_GetItemInfoByPtr($item,"IsInscribable") Then Return False
    Return PB_ModMatch($mods,$PB_Targets[$i][3],$attr,$kind) And PB_ModMatch($mods,$PB_Targets[$i][4],$attr,$kind)
EndFunc

Func PB_RuneSummary($item)
    Local $text="", $mods=Item_GetModStruct($item)
    For $r=0 To UBound($PB_Runes)-1
        If $PB_Runes[$r][2] And PB_HasRecord($mods,$PB_Runes[$r][1]) Then
            If $text<>"" Then $text &= ", "
            $text &= $PB_Runes[$r][0]
        EndIf
    Next
    Return $text
EndFunc

Func PB_ScanBags($identify=False)
    If Not $PB_Attached Then Return
    ReDim $PB_NameKeys[0]
    ReDim $PB_NameValues[0]
    Local $changed=False, $scanTimer=TimerInit(),$scanned=0,$idConfirmed=0
    For $bag=1 To 4
        Local $bp=Item_GetBagPtr($bag)
        If $bp=0 Then ContinueLoop
        For $slot=1 To Item_GetBagInfo($bp,"Slots")
            If $PB_Stop Or $PB_Exit Then Return
            If TimerDiff($scanTimer)>45000 Then
                If $changed Then PB_SaveCollection()
                PB_Log("Inventory scan paused after 45 seconds; use Scan bags to retry")
                If $identify And $PB_Running Then PB_Halt("Inventory scan incomplete - use Scan bags in town before resuming")
                Return
            EndIf
            Local $item=Item_GetItemBySlot($bag,$slot)
            If $item=0 Then ContinueLoop
            Local $id=Item_GetItemInfoByPtr($item,"ItemID")
            If $id=0 Then ContinueLoop
            $scanned+=1
            Local $tracked=StringInStr($PB_Looted,"|" & $id & "|")>0
            Local $kind=PB_Kind($item),$rarity=Item_GetItemInfoByPtr($item,"Rarity")
            Local $specialPurple=False
            If $rarity=2626 And $kind=0 Then $specialPurple=PB_IsPlagueborn($item)
            If $identify And PB_ShouldIdentify(Item_GetItemInfoByPtr($item,"IsIdentified"),$rarity,$kind,PB_IsArmor($item),$tracked,$specialPurple,$PB_Armor) Then
                If Not PB_IdentifyCarriedItem($bag,$slot,$id) Then
                    If $changed Then PB_SaveCollection()
                    If $PB_Running Then PB_Halt("Identification not confirmed - inspect kit and Activity log, then resume")
                    Return
                EndIf
                $idConfirmed+=1
                ; The packet/wait may refresh item data: never reuse the old pointer.
                $item=Item_GetItemBySlot($bag,$slot)
                If $item=0 Then ContinueLoop
                If Item_GetItemInfoByPtr($item,"ItemID")<>$id Then ContinueLoop
            EndIf
            If Not Item_GetItemInfoByPtr($item,"IsIdentified") Then ContinueLoop
            For $i=0 To UBound($PB_Targets)-1
                If PB_Matches($item,$i) Then
                    If Not $PB_Targets[$i][6] Then
                        $PB_Targets[$i][6]=1
                        $changed=True
                        PB_NewCollectionPiece(PB_TargetTitle($i))
                        PB_Log("Collection found: " & PB_TargetTitle($i))
                    EndIf
                EndIf
            Next
            PB_RecordIdentifiedFind($item)
            If Not StringInStr($PB_Seen,"|" & $id & "|") Then
                If StringInStr($PB_Looted,"|" & $id & "|") And PB_Kind($item)>=0 Then
                    Local $keeper=False
                    For $rule=0 To UBound($PB_Targets)-1
                        If $PB_Targets[$rule][5] And PB_Matches($item,$rule) Then $keeper=True
                    Next
                    If $keeper Then $PB_RuleMatches+=1
                    PB_Log(($keeper ? "KEEP target: " : "No selected target (retained for review): ") & PB_ItemName($item))
                EndIf
                Local $runes=PB_RuneSummary($item)
                If $runes<>"" Then
                    $PB_RuneHits+=1
                    PB_Log("Rune keeper: " & $runes & " (bag " & $bag & ", slot " & $slot & ")")
                EndIf
                $PB_Seen &= $id & "|"
            EndIf
        Next
    Next
    If $changed Then PB_SaveCollection()
    PB_Log("INVENTORY SCAN: items=" & $scanned & " | identification enabled=" & Number($identify) & " | confirmed=" & $idConfirmed)
    If $identify And $scanned=0 And $PB_Running Then PB_Halt("Carried inventory not ready - stop in town and scan again")
EndFunc

Func PB_TargetTitle($i)
    Local $label=$PB_Types[$PB_Targets[$i][0]]
    If $PB_Targets[$i][4]=31 Then $label="Hornbow"
    If $PB_Targets[$i][0]=4 Then $label="Maul / Hammer"
    If $PB_Targets[$i][0]=7 Then $label="Scepter"
    Return "Q" & $PB_Targets[$i][1] & " Plagueborn " & $label
EndFunc

Func PB_TargetStats($i)
    Local $s=$PB_Attrs[$PB_Targets[$i][2]][0] & "  /  " & $PB_Mods[$PB_Targets[$i][3]][0]
    If $PB_Targets[$i][4] Then $s &= "  /  " & $PB_Mods[$PB_Targets[$i][4]][0]
    If $PB_Targets[$i][8] Then $s &= ($PB_Targets[$i][8]=2626 ? " / PURPLE ONLY" : " / GOLD ONLY")
    Return $s
EndFunc

; Resolve an item name once per scan, rather than once for every target.
Func PB_ItemName($item)
    Local $key=String($item) & ":" & Item_GetItemInfoByPtr($item,"ItemID")
    For $i=0 To UBound($PB_NameKeys)-1
        If $PB_NameKeys[$i]=$key Then Return $PB_NameValues[$i]
    Next
    Local $name=Item_GetItemInfoByPtr($item,"Name"), $n=UBound($PB_NameKeys)
    ReDim $PB_NameKeys[$n+1]
    ReDim $PB_NameValues[$n+1]
    $PB_NameKeys[$n]=$key
    $PB_NameValues[$n]=$name
    Return $name
EndFunc

Func PB_AddPerfectPreset($kind,$attr,$first,$second=0)
    If Not PB_AddTarget($kind,9,$attr,$first,$second) Then Return False
    $PB_Targets[UBound($PB_Targets)-1][5]=0
    Return True
EndFunc

Func PB_AddPerfectPresets()
    Local $changed=False,$kinds[5]=[2,3,4,5,6],$attributes[5]=[24,25,26,27,28]
    For $i=0 To 4
        For $mod=9 To 14
            If $mod=12 Then ContinueLoop
            If PB_AddPerfectPreset($kinds[$i],$attributes[$i],$mod) Then $changed=True
        Next
    Next
    For $kind=7 To 8
        If PB_AddPerfectPreset($kind,0,12) Then $changed=True
        For $attr=4 To 22
            If PB_AddPerfectPreset($kind,$attr,8) Then $changed=True
        Next
    Next
    For $attr=1 To 2
        If PB_AddPerfectPreset(0,$attr,1,5) Then $changed=True
        If PB_AddPerfectPreset(0,$attr,2,15) Then $changed=True
        If PB_AddPerfectPreset(0,$attr,16,24) Then $changed=True
        For $mod=17 To 23
            If PB_AddPerfectPreset(0,$attr,1,$mod) Then $changed=True
            If PB_AddPerfectPreset(0,$attr,5,$mod) Then $changed=True
        Next
    Next
    If $changed Then PB_SaveCollection()
EndFunc
