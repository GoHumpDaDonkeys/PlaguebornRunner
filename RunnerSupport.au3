#include-once
; Movement/survival adapted from BubbleTea's supplied chest runner.
Global Const $RANGE_COMPASS = 5000
Global Const $ITEM_ID_Lockpicks = 22751
Global Const $iau=1, $sf=2, $shroud=3, $glyph=4, $sanctuary=5, $hos=6, $dwarven=7, $escape=8
Global Const $SkillBarTemplate = "OwZjgwf84Q0k6MHQSfceIQ3lNQA"
Global $skillCost[9]
Global $aChestID[24] = [65,66,67,68,69,70,71,72,73,74,4576,4577,4578,4579,4580,4581,4582,6061,6062,6063,6064,6065,7053,8141]
Func ComputeDistance($aX1, $aY1, $aX2, $aY2)
	Return Sqrt(($aX1 - $aX2) ^ 2 + ($aY1 - $aY2) ^ 2)
EndFunc   ;==>ComputeDistance

Func GetDistance($aAgent1 = -1, $aAgent2 = -2)
	If IsDllStruct($aAgent1) = 0 Then $aAgent1 = Agent_GetAgentPtr($aAgent1)
	If IsDllStruct($aAgent2) = 0 Then $aAgent2 = Agent_GetAgentPtr($aAgent2)
	Return Sqrt((Agent_GetAgentInfo($aAgent1, "X") - Agent_GetAgentInfo($aAgent2, "X")) ^ 2 + (Agent_GetAgentInfo($aAgent1, "Y") - Agent_GetAgentInfo($aAgent2, "Y")) ^ 2)
EndFunc   ;==>GetDistance

Func Resign()
	Chat_SendChat('resign', '/')
EndFunc   ;==>Resign

Func GetisDead($aAgent = -2)
	Return Agent_GetAgentInfo($aAgent, "IsDead")
EndFunc	;==>GetisDead

Func GetEnergy($aAgent = -2)
	Return Agent_GetAgentInfo($aAgent, "CurrentEnergy")
EndFunc	;==>GetEnergy

Func MoveTo($aX, $aY, $aRandom = 50)
	Local $lBlocked = 0
	Local $lMe
	Local $lMapLoading = Map_GetInstanceInfo("Type"), $lMapLoadingOld
	Local $lDestX = $aX + Random(-$aRandom, $aRandom)
	Local $lDestY = $aY + Random(-$aRandom, $aRandom)

	Local $pbMoveTimer = TimerInit()
	Map_Move($lDestX, $lDestY, 0)

	Do

	    If Not PB_Active() Then Return False
		Sleep(100)

		If GetisDead(-2) Then ExitLoop

		$lMapLoadingOld = $lMapLoading
		$lMapLoading = Map_GetInstanceInfo("Type")
		If $lMapLoading <> $lMapLoadingOld Then ExitLoop
        If TimerDiff($pbMoveTimer) > 25000 Then Return False

		If Agent_GetAgentInfo(-2, "MoveX") == 0 And Agent_GetAgentInfo(-2, "MoveY") == 0 Then
			$lBlocked += 1
			$lDestX = $aX + Random(-$aRandom, $aRandom)
			$lDestY = $aY + Random(-$aRandom, $aRandom)
			Map_Move($lDestX, $lDestY, 0)
		EndIf
	Until ComputeDistance(Agent_GetAgentInfo(-2, "X"), Agent_GetAgentInfo(-2, "Y"), $lDestX, $lDestY) < 25 Or $lBlocked > 14
EndFunc   ;==>MoveTo

Func MoveChestRunning($lDestX, $lDestY, $lRandom = 150)
	If Not PB_Active() Or GetIsDead(-2) Then Return

	Local $target
	Local $distance
	Local $lAngle = 0
	Local $block = 0
	Local $lHosCount = 0
	Local $stuckTimer = TimerInit()
	Local $movementTimer = TimerInit()

	If IsRecharged($dwarven) Then UseSkillEx($dwarven, -2)
	If Not PB_Active() Or GetIsDead(-2) Then Return
	If IsRecharged($escape) Then UseSkillEx($escape, -2)
	If Not PB_Active() Or GetIsDead(-2) Then Return

	If IsRecharged($iau) Then
		If Not PB_Active() Or GetIsDead(-2) Then Return
		UseSkillEx($iau, -2)
		sleep(500)
	EndIf

	Map_Move($lDestX, $lDestY, $lRandom)

	Do

	    If Not PB_Active() Then Return False
		If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
		Other_RndSleep(100)
		If TimerDiff($movementTimer) > 30000 Then ExitLoop
		If IsRecharged($dwarven) Then UseSkillEx($dwarven, -2)
		If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
		If IsRecharged($escape) Then UseSkillEx($escape, -2)
		If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
		
		If IsRecharged($iau) Then
			If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
			UseSkillEx($iau, -2)
			sleep(500)
		EndIf

		$target = GetNearestEnemyToAgent(-2,1500,$GC_I_AGENT_TYPE_LIVING,1,"EnemyFilter")

		If GetDistance(-2, $target) < 1500 And GetEnergy(-2)>20 And IsRecharged($glyph) And IsRecharged($sf) And GetEffectTimeRemainingEx(-2,826) < 4000 Then
			If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
			UseSkillEx($glyph, -2)
			If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
			UseSkillEx($sf, -2)
		EndIf

		If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
		If Agent_GetAgentInfo(-2, "HP") < 0.9 And GetEnergy(-2) > 10 And IsRecharged($shroud) Then UseSkillEx($shroud, -2)

		If GetDistance(-2, $target) < 1500 And GetEnergy(-2)>20 And IsRecharged($glyph) And IsRecharged($sf) And GetEffectTimeRemainingEx(-2,826) < 4000 Then
			If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
			UseSkillEx($glyph, -2)
			If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
			UseSkillEx($sf, -2)
		EndIf

		If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
		If Agent_GetAgentInfo(-2, "HP") < 0.7 And GetEnergy(-2) > 10 And IsRecharged($sanctuary) Then UseSkillEx($sanctuary, -2)
		If Not PB_Active() Or GetIsDead(-2) Then ExitLoop

		If GetDistance(-2, $target) < 1500 And GetEnergy(-2)>20 And IsRecharged($glyph) And IsRecharged($sf) And GetEffectTimeRemainingEx(-2,826) < 4000 Then
			If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
			UseSkillEx($glyph, -2)
			If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
			UseSkillEx($sf, -2)
		EndIf

		If Agent_GetAgentInfo(-2, "HP") < 0.5 And GetDistance(-2, $target) < 500 And GetEnergy(-2) > 5 And IsRecharged($hos) Then UseSkillEx($hos, $target)
		If Not PB_Active() Or GetIsDead(-2) Then ExitLoop

		If GetDistance(-2, $target) < 1500 And GetEnergy(-2)>20 And IsRecharged($glyph) And IsRecharged($sf) And GetEffectTimeRemainingEx(-2,826) < 4000 Then
			If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
			UseSkillEx($glyph, -2)
			If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
			UseSkillEx($sf, -2)
		EndIf

		$distance = ComputeDistance(Agent_GetAgentInfo(-2, "X"), Agent_GetAgentInfo(-2, "Y"), $lDestX, $lDestY)

		If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
		If Agent_GetAgentInfo(-2, "MoveX") == 0 And Agent_GetAgentInfo(-2, "MoveY") == 0 And $distance > $lRandom * 1.5 Then
			If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
			If $lHosCount > 6 Then
				Resign()
				Local $pbDeathTimer = TimerInit()
                Do	; suicide
					Sleep(100)
				Until GetIsDead(-2) Or TimerDiff($pbDeathTimer) > 10000
				Return False
			EndIf
			If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
			$block += 1
			If $block < 5 Then
				If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
				Map_Move($lDestX, $lDestY, $lRandom)
			ElseIf $block < 10 Then
				If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
				$lAngle += 40
				Map_Move(Agent_GetAgentInfo(-2, "X") + 300 * Sin($lAngle), Agent_GetAgentInfo(-2, "Y") + 300 * Cos($lAngle))
			ElseIf IsRecharged($hos) Then
				If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
				$target = GetNearestEnemyToAgent(-2,1320,$GC_I_AGENT_TYPE_LIVING,1,"EnemyFilter")
				If $lHosCount==0 And GetDistance($target, -2) < 1000 Then
					If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
					UseSkillEx($hos, $target)
				Else
					If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
					UseSkillEx($hos, -2)
				EndIf
				$block = 0
				$lHosCount += 1
			EndIf
		Else
			If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
			If $block > 0 Then
				If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
				If TimerDiff($stuckTimer) > 3000 Then	; use a timer to avoid spamming /stuck
					Chat_SendChat("stuck", "/")
					$stuckTimer = TimerInit()
				EndIf
				If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
				$block = 0
				$lHosCount = 0
			EndIf
	
			If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
			$target = GetNearestEnemyToAgent(-2,1320,$GC_I_AGENT_TYPE_LIVING,1,"EnemyFilter")
			If GetDistance($target, -2) > 1100 Then ; target is far, we probably got stuck.
				If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
				If TimerDiff($stuckTimer) > 3000 Then ; dont spam
					If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
					Chat_SendChat("stuck", "/")
					$stuckTimer = TimerInit()
					Other_RndSleep(200)
					If GetDistance($target, -2) > 1100 Then ; we werent stuck, but target broke aggro. select a new one.
						$target = GetNearestEnemyToAgent(-2,1320,$GC_I_AGENT_TYPE_LIVING,1,"EnemyFilter")
						If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
						Agent_ChangeTarget($target)
						If Not PB_Active() Or GetIsDead(-2) Then ExitLoop
						Other_RndSleep(150)
					EndIf
				EndIf
			EndIf
		EndIf

	Until ComputeDistance(Agent_GetAgentInfo(-2, "X"), Agent_GetAgentInfo(-2, "Y"), $lDestX, $lDestY) < 250 or GetIsDead(-2)
	Return True
EndFunc	;==>MoveChestRunning

Func GetEffectTimeRemainingEx($aAgent = -2, $aSkillID = 0, $aInfo = "TimeRemaining")
    Return Agent_GetAgentEffectInfo($aAgent, $aSkillID, $aInfo)
EndFunc   ;==>GetEffectTimeRemainingEx

Func EnemyFilter($aAgentPtr)

	If Agent_GetAgentInfo($aAgentPtr, 'Allegiance') <> 3 Then Return False
    If Agent_GetAgentInfo($aAgentPtr, 'HP') <= 0 Then Return False
	If Agent_GetAgentInfo($aAgentPtr, 'IsDead') > 0 Then Return False

    Return True
EndFunc	;==>EnemyFilter

Func ChestFilter($aAgentPtr)
	If Agent_GetAgentInfo($aAgentPtr, 'Type') <> 512 Then Return False
	Local $lgadgetID = Agent_GetAgentInfo($aAgentPtr, 'GadgetID')
	For $i = 0 to UBound($aChestID) - 1
		If $lgadgetID = $aChestID[$i] Then Return True
	Next
	Return False
EndFunc	;==>ChestFilter

Func GetNearestEnemyToAgent($aAgentID = -2, $aRange = 1320, $aType = $GC_I_AGENT_TYPE_LIVING, $aReturnMode = 1, $aCustomFilter = "EnemyFilter")
	Return GetAgents($aAgentID, $aRange, $aType, $aReturnMode, $aCustomFilter)
EndFunc	;==>GetNearestEnemyToAgent

Func GetNearestChestToAgent($aAgentID = -2, $aRange = $RANGE_COMPASS, $aType = $GC_I_AGENT_TYPE_GADGET, $aReturnMode = 1, $aCustomFilter = "ChestFilter")
	Return GetAgents($aAgentID, $aRange, $aType, $aReturnMode, $aCustomFilter)	
EndFunc	;==>GetNearestChestToAgent

Func IsRecharged($aSkill)
	Return Skill_GetSkillbarInfo($aSkill, "IsRecharged")
EndFunc   ;==>IsRecharged

Func UseSkillEx($aSkill, $aTgt = -2, $aTimeout = 3000)
	If Not PB_Active() Or GetIsDead(-2) Then Return
	If Not IsRecharged($aSkill) Then Return
	Local $aSkillID = Skill_GetSkillbarInfo($aSkill, "SkillID")
	Local $aEnergyCost = Skill_GetSkillInfo($aSkillID, "EnergyCost")
	If GetEnergy(-2) < $aEnergyCost Then Return
	Local $aAftercast = Skill_GetSkillInfo($aSkillID, "Aftercast")
	Local $lDeadlock = TimerInit()
	Skill_UseSkill($aSkill, $aTgt)
	Do
	    If Not PB_Active() Then Return False
		Sleep(50)
		If GetIsDead(-2) = 1 Then Return
	Until (Not IsRecharged($aSkill)) Or (TimerDiff($lDeadlock) > $aTimeout)
	Sleep($aAftercast * 1000)
EndFunc   ;==>UseSkillEx

Func GetNumberOfLockpicks()
	Local $AAMOUNTLockpicks = 0
	Local $ItemModelID
	Local $LockpickQuantity

	For $i = 1 To 4
		For $j = 1 To Item_GetBagInfo(Item_GetBagPtr($i), 'Slots')
			Local $lItemPtr = Item_GetItemBySlot($i, $j)
			If Item_GetItemInfoByPtr($lItemPtr, "ItemID") = 0 then ContinueLoop
			$ItemModelID = Item_GetItemInfoByPtr($lItemPtr, "ModelID")
			If $ItemModelID = $ITEM_ID_Lockpicks Then
				$LockpickQuantity = Item_GetItemInfoByPtr($lItemPtr, "Quantity")
				Sleep(16)
				$AAMOUNTLockpicks += $LockpickQuantity
			EndIf
		Next
	Next

	Return $AAMOUNTLockpicks
EndFunc	   ; Counts Lockpicks in your Inventory

Func CountSlots()
	Local $bag
	Local $temp = 0
	For $i = 1 To 4
		$bag = Item_GetBagPtr($i)
		$temp += Item_GetBagInfo($bag,"EmptySlots")
	Next
	Return $temp
EndFunc ; Counts open slots in your Inventory

Func GetItemAgentExists($aItemAgentID)
	Return (Agent_GetAgentPtr($aItemAgentID) > 0 And $aItemAgentID < Item_GetMaxItems())
EndFunc   ;==>GetItemAgentExists
