#include-once
; Fixed template decoded from OwZjgwf84Q0k6MHQSfceIQ3lNQA.
; Use small verified commands instead of the library's long blocking loader.
Global $PB_SetupClock=0, $PB_SetupFailure=""
Global $PB_ExpectedSkills[8]=[2356,826,1031,2002,1948,1032,2423,1037]

Func PB_SetupAlive()
    If Not PB_Active() Then Return False
    If TimerDiff($PB_SetupClock)>30000 Then
        $PB_SetupFailure="Character setup exceeded 30 seconds"
        Return False
    EndIf
    Return True
EndFunc

Func PB_SetupCharacter()
    $PB_SetupClock=TimerInit()
    $PB_SetupFailure=""
    If Not PB_SetupAlive() Then Return False
    If Map_GetInstanceInfo("Type")<>0 Then
        $PB_SetupFailure="Character setup requires an outpost"
        Return False
    EndIf
    PB_Stage("Waiting for player data after zoning")
    If Not PB_WaitPlayerReady() Then Return False
    Local $id=Agent_GetMyID()
    Local $primary=Party_GetPartyProfessionInfo($id,"Primary"), $secondary=Party_GetPartyProfessionInfo($id,"Secondary")
    PB_Log("Setup: player=" & $id & ", primary=" & $primary & ", secondary=" & $secondary)
    If $primary<>7 Then
        $PB_SetupFailure="This running build requires an Assassin primary profession"
        Return False
    EndIf
    If $secondary<>6 Then
        PB_Stage("Setting secondary profession: Elementalist")
        Attribute_ChangeSecondProfession(6)
        Local $wait=TimerInit()
        While Party_GetPartyProfessionInfo($id,"Secondary")<>6
            If Not PB_SetupAlive() Then Return False
            If TimerDiff($wait)>2500 Then
                $PB_SetupFailure="Secondary profession did not change to Elementalist; check that it is unlocked"
                Return False
            EndIf
            Sleep(50)
        WEnd
    EndIf
    If Not PB_SetupAlive() Then Return False
    If Attribute_GetPartyAttributeInfo(8,0,"")=0 Then
        $PB_SetupFailure="Cannot read character attribute data"
        Return False
    EndIf
    Local $desired[45]
    $desired[8]=12
    $desired[31]=12
    $desired[35]=3
    ; Free points first; use base values so equipment bonuses do not affect the target.
    For $attr=0 To 44
        While Attribute_GetPartyAttributeInfo($attr,0,"BaseLevel")>$desired[$attr]
            If Not PB_SetupAlive() Then Return False
            If Not PB_SetAttributeStep($attr,False) Then Return False
        WEnd
    Next
    For $attr=0 To 44
        While Attribute_GetPartyAttributeInfo($attr,0,"BaseLevel")<$desired[$attr]
            If Not PB_SetupAlive() Then Return False
            If Not PB_SetAttributeStep($attr,True) Then Return False
        WEnd
    Next
    If Not PB_SetupAlive() Then Return False
    If Not PB_SkillsMatch() Then
        PB_Stage("Loading the eight running skills")
        Skill_LoadSkillBar(2356,826,1031,2002,1948,1032,2423,1037)
        Local $wait=TimerInit()
        While Not PB_SkillsMatch()
            If Not PB_SetupAlive() Then Return False
            If TimerDiff($wait)>4000 Then
                $PB_SetupFailure="Running skillbar did not load; check unlocked skills"
                Return False
            EndIf
            Sleep(50)
        WEnd
    Else
        PB_Log("Running skillbar already correct; no reload sent")
    EndIf
    PB_Log("Character setup verified")
    Return True
EndFunc

Func PB_SetAttributeStep($attr,$increase)
    If Not PB_SetupAlive() Then Return False
    Local $before=Attribute_GetPartyAttributeInfo($attr,0,"BaseLevel")
    PB_Stage(($increase ? "Increasing " : "Reducing ") & Attribute_GetAttributeName($attr) & " from " & $before)
    Local $sent=False
    If $increase Then
        $sent=Attribute_IncreaseAttribute($attr,1)
    Else
        $sent=Attribute_DecreaseAttribute($attr,1)
    EndIf
    If Not $sent Then
        $PB_SetupFailure="Attribute command rejected: " & Attribute_GetAttributeName($attr)
        Return False
    EndIf
    Local $wait=TimerInit()
    While Attribute_GetPartyAttributeInfo($attr,0,"BaseLevel")=$before
        If Not PB_SetupAlive() Then Return False
        If TimerDiff($wait)>2000 Then
            $PB_SetupFailure="No response changing " & Attribute_GetAttributeName($attr) & " from " & $before
            Return False
        EndIf
        Sleep(50)
    WEnd
    Local $after=Attribute_GetPartyAttributeInfo($attr,0,"BaseLevel")
    If ($increase And $after<>$before+1) Or (Not $increase And $after<>$before-1) Then
        $PB_SetupFailure="Unexpected attribute result for " & Attribute_GetAttributeName($attr)
        Return False
    EndIf
    Return True
EndFunc

Func PB_SkillsMatch()
    For $slot=1 To 8
        If Skill_GetSkillbarInfo($slot,"SkillID")<>$PB_ExpectedSkills[$slot-1] Then Return False
    Next
    Return True
EndFunc

Func PB_WaitPlayerReady($timeout=6000)
    Local $clock=TimerInit(), $stable=0, $previous=0
    While PB_SetupAlive()
        Local $id=Agent_GetMyID(), $worldID=World_GetWorldInfo("MyID")
        If $id<>0 And $id=$worldID Then
            If $id=$previous Then
                $stable+=1
            Else
                $stable=1
            EndIf
            If $stable>=2 Then Return True
        Else
            $stable=0
        EndIf
        $previous=$id
        If TimerDiff($clock)>$timeout Then
            $PB_SetupFailure="Player data not ready after zoning: agent=" & $id & ", world=" & $worldID
            Return False
        EndIf
        Sleep(100)
    WEnd
    Return False
EndFunc
