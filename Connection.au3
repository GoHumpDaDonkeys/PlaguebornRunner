#include-once
Global $PB_MovementVerified=False

Func PB_ConnectionFailure($why)
    $PB_Running=False
    PB_Stage($why)
    Return False
EndFunc

Func PB_VerifyConnection()
    PB_Stage("Verifying live game connection")
    If $g_h_GWProcess=0 Or Not ProcessExists($g_i_GWProcessId) Then Return PB_ConnectionFailure("Game process connection is unavailable")
    If Not PB_CanWriteGame() Then Return PB_ConnectionFailure("Cannot write to Guild Wars - restart the runner with administrator permission")
    Local $id=Agent_GetMyID(), $map=Map_GetMapID()
    If $id=0 Or $map=0 Or Agent_GetAgentPtr($id)=0 Then Return PB_ConnectionFailure("Cannot read the live player/map after attachment")
    Local $hook=Memory_GetValue("MainStart"), $expected=Memory_GetValue("MainProc")
    If $hook=-1 Or $hook=0 Or $expected=-1 Or $expected=0 Then Return PB_ConnectionFailure("Main command hook addresses are unavailable")
    Local $opcode=Memory_Read($hook,"byte"), $offset=Memory_Read($hook+1,"long")
    Local $actual=$hook+5+$offset
    PB_Log("Connection: admin=" & IsAdmin() & ", pid=" & $g_i_GWProcessId & ", map=" & $map & ", player=" & $id)
    PB_Log("Main hook: opcode=" & Hex($opcode,2) & ", expected=" & Ptr($expected) & ", active=" & Ptr($actual))
    If Not PB_HookMatches($opcode,$actual,$expected) Then Return PB_ConnectionFailure("Game command hook differs from this runner - restart the game client with no other script attached")
    If $g_p_QueueBase=0 Or $g_p_QueueBase=-1 Then Return PB_ConnectionFailure("Command queue base is unavailable")
    ; A no-distance movement command checks consumption without sending the player elsewhere.
    Local $slot=$g_p_QueueBase+256*$g_i_QueueCounter
    If Memory_Read($slot,"ptr")<>0 Then Return PB_ConnectionFailure("Command queue is occupied - close other scripts and restart the game client")
    Local $x=Agent_GetAgentInfo(-2,"X"), $y=Agent_GetAgentInfo(-2,"Y")
    Map_Move($x,$y,0)
    Local $t=TimerInit()
    While Memory_Read($slot,"ptr")<>0
        If $PB_Exit Or $PB_Stop Then Return False
        If TimerDiff($t)>2500 Then Return PB_ConnectionFailure("Game did not consume the test command - restart the Guild Wars client and retry")
        Sleep(50)
    WEnd
    PB_Log("Live command queue responded; route movement still requires displacement confirmation")
    Return True
EndFunc

Func PB_Walk($x,$y)
    If Not PB_Active() Then Return False
    Local $startX=Agent_GetAgentInfo(-2,"X"), $startY=Agent_GetAgentInfo(-2,"Y")
    If ComputeDistance($startX,$startY,$x,$y)<120 Then Return True
    Local $clock=TimerInit(), $retry=TimerInit(), $moved=False
    Map_Move($x,$y,0)
    While PB_Active()
        Local $currentX=Agent_GetAgentInfo(-2,"X"), $currentY=Agent_GetAgentInfo(-2,"Y")
        If ComputeDistance($startX,$startY,$currentX,$currentY)>25 Then
            $moved=True
            If Not $PB_MovementVerified Then
                $PB_MovementVerified=True
                PB_Log("Live movement confirmed: " & Round($startX) & "," & Round($startY) & " -> " & Round($currentX) & "," & Round($currentY))
            EndIf
        EndIf
        If ComputeDistance($currentX,$currentY,$x,$y)<120 Then Return True
        If Not $moved And TimerDiff($clock)>4000 Then
            PB_Halt("No movement detected after command - check Activity.log connection diagnostics")
            Return False
        EndIf
        If TimerDiff($clock)>20000 Then
            PB_Halt("Waypoint not reached; stopped at " & Round($currentX) & ", " & Round($currentY))
            Return False
        EndIf
        If TimerDiff($retry)>1500 Then
            Map_Move($x,$y,0)
            $retry=TimerInit()
        EndIf
        If GetIsDead(-2) Then Return False
        Sleep(50)
    WEnd
    Return False
EndFunc

Func PB_CanWriteGame()
    ; Write the existing rendering flag back unchanged and verify bytes written.
    If $g_b_DisableRendering=0 Then Return False
    Local $flag=DllStructCreate("dword")
    DllStructSetData($flag,1,Memory_Read($g_b_DisableRendering,"dword"))
    Local $result=DllCall($g_h_Kernel32,"bool","WriteProcessMemory","handle",$g_h_GWProcess,"ptr",$g_b_DisableRendering,"struct*",$flag,"ulong_ptr",4,"ulong_ptr*",0)
    If @error Or Not IsArray($result) Then Return False
    Return $result[0] And $result[5]=4
EndFunc

Func PB_HookMatches($opcode,$actual,$expected)
    If $expected=0 Or $expected=-1 Then Return False
    Return $opcode=0xE9 And $actual=$expected
EndFunc
