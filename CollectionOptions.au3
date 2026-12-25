#include-once
Global $PB_PurpleHunt=False
Func PB_AddPublicTargets()
    Local $changed=False
    For $a=1 To 2
        If PB_AddTarget(0,9,$a,1,25,2626) Then
            $PB_Targets[UBound($PB_Targets)-1][5]=0
            $changed=True
        EndIf
    Next
    For $m=26 To 28
        If PB_AddTarget(8,9,0,$m,0) Then
            $PB_Targets[UBound($PB_Targets)-1][5]=0
            $changed=True
        EndIf
    Next
    If $changed Then PB_SaveCollection()
EndFunc
Func PB_ClientLabel($index)
    If $PB_Preview Then Return "Offline preview"
    If $index<0 Or $index>=UBound($PB_Characters) Then Return "Select a character..."
    Return $PB_Characters[$index]
EndFunc
Func PB_CurrentClientLabel()
    If $PB_Preview Then Return "Offline preview"
    For $n=0 To UBound($PB_Characters)-1
        If $PB_Characters[$n]=$PB_Character And $PB_Character<>"" Then Return PB_ClientLabel($n)
    Next
    Return "Select a logged-in character..."
EndFunc
Func PB_RedactNames($text)
    If $PB_Character<>"" Then $text=StringReplace($text,$PB_Character,"[client]",0,0)
    For $n=0 To UBound($PB_Characters)-1
        If $PB_Characters[$n]<>"" Then $text=StringReplace($text,$PB_Characters[$n],"[client]",0,0)
    Next
    Return $text
EndFunc
Func PB_PurpleShieldHuntNeeded()
    If Not $PB_PurpleHunt Then Return False
    Local $enabled=False
    For $t=0 To UBound($PB_Targets)-1
        If $PB_Targets[$t][0]<>0 Or $PB_Targets[$t][8]<>2626 Or $PB_Targets[$t][1]<>9 Or $PB_Targets[$t][3]<>1 Or $PB_Targets[$t][4]<>25 Then ContinueLoop
        ; Either shield attribute completes this special hunt.
        If $PB_Targets[$t][6] Then Return False
        If $PB_Targets[$t][5] Then $enabled=True
    Next
    Return $enabled
EndFunc

Func PB_InitPublicCollection()
    Local $fresh=Not FileExists($PB_COLLECTION)
    PB_InitCollection()
    PB_AddPerfectPresets()
    PB_AddPublicTargets()
    If $fresh Then
        For $t=0 To UBound($PB_Targets)-1
            $PB_Targets[$t][5]=0
        Next
        PB_SaveCollection()
    EndIf
    If $fresh Then PB_DraftApply()
EndFunc

Global $PB_DraftOnly=True, $PB_DraftMessage=""
Func PB_DraftSelect($kind,$mod,$second=0)
    PB_AddTarget($kind,9,0,$mod,$second)
    For $n=0 To UBound($PB_Targets)-1
        If $PB_Targets[$n][0]<>$kind Or $PB_Targets[$n][1]<>9 Or $PB_Targets[$n][2]<>0 Or $PB_Targets[$n][8]<>0 Then ContinueLoop
        If $PB_Targets[$n][3]<>$mod Or $PB_Targets[$n][4]<>$second Then ContinueLoop
        $PB_Targets[$n][5]=1
        $PB_Targets[$n][7]=0
        Return
    Next
EndFunc

Func PB_DraftApply()
    Local $backup=$PB_COLLECTION & ".before-q9.bak"
    If Not FileExists($backup) And Not FileCopy($PB_COLLECTION,$backup,0) Then
        $PB_DraftMessage="Backup failed. Choices unchanged."
        Return
    EndIf
    Local $prior=$PB_Targets
    For $n=0 To UBound($PB_Targets)-1
        $PB_Targets[$n][5]=0
    Next
    PB_DraftSelect(0,30)
    For $k=2 To 6
        Local $skin=($k=5 ? 31 : 0)
        PB_DraftSelect($k,9,$skin)
        PB_DraftSelect($k,10,$skin)
        If $k=6 Then ContinueLoop
        PB_DraftSelect($k,11,$skin)
        PB_DraftSelect($k,29,$skin)
    Next
    For $k=7 To 8
        PB_DraftSelect($k,12)
        PB_DraftSelect($k,8)
    Next
    If Not PB_SaveCollection() Then
        $PB_Targets=$prior
        $PB_DraftMessage="Save failed. Choices unchanged."
        Return
    EndIf
    $PB_DraftOnly=True
    $PB_DraftMessage="Q9 draft applied"
    If Not IniWrite($PB_CONFIG,"CollectionDraft","Revision",1) Then $PB_DraftMessage="Revision save failed. Draft will reload on restart."
EndFunc
