; Plagueborn Chest Runner - Public Beta 0.8.6
; Route/survival adapted from BubbleTea's supplied project. No Pathfinder.
#RequireAdmin
#AutoIt3Wrapper_UseX64=n
#include "Library.au3"
#include "../../Utilities/ImGui/ImGui.au3"
Opt("GUICloseOnESC",False)
Global $PB_Transition=False
Global $PB_AttachRequest=False
Global $PB_Attached=False, $PB_Running=False, $PB_Exit=False, $PB_Start=False, $PB_Stop=False
Global $PB_DisableRender=False, $PB_RenderRequest=False, $PB_RenderApplied=False
Global $PB_Armor=False, $PB_HM=False, $PB_Identify=True, $PB_LoadBuild=True
Global $PB_ScanRequest=False, $PB_Status="Ready to attach", $PB_Character=""
Global $PB_Characters[1]=[""], $PB_Logs[0], $PB_Looted="|"
Global $PB_Runs=0, $PB_Chests=0, $PB_Fails=0, $PB_Picks=0, $PB_Golds=0
Global $PB_Lockpicks=0, $PB_Broken=0, $PB_RunClock=0, $PB_LastRun=0
Global $PB_UIBusy=False, $PB_Preview=StringInStr(@ScriptName,"Preview")>0, $PB_InitialCharacter=""
For $i=1 To $CmdLine[0]
    If $CmdLine[$i]="--preview" Then $PB_Preview=True
Next
Global $PB_WindowTitle=$PB_Preview ? "PLAGUEBORN | Offline Preview" : "PLAGUEBORN | Chest Runner"
#include "Identification.au3"
#include "Collection.au3"
#include "RunnerSupport.au3"
#include "CharacterSetup.au3"
#include "Connection.au3"
#include "GameWindow.au3"
#include "RuneStorage.au3"
#include "LockpickSupplies.au3"
#include "Enhancements.au3"
#include "TomeStorage.au3"
#include "Assets.au3"
#include "Ectoplasm.au3"
#include "CollectionOptions.au3"
#include "MerchantSales.au3"
#include "StorageConnection.au3"
#include "Interface.au3"
PB_InitPublicCollection()
PB_LoadSettings()
PB_LoadSaleLedger()
If Not $PB_Preview Then PB_RefreshCharacters()
_ImGui_EnableViewports()
Global $PB_Window=_ImGui_GUICreate($PB_WindowTitle,1200,820)
PB_Theme()
PB_LoadIcons()
OnAutoItExitRegister("PB_Cleanup")
AdlibRegister("PB_Render",30)
While Not $PB_Exit
    PB_Events()
    If $PB_Running Then
        If CountSlots()<3 Then
            PB_RecoverBagSpace()
        ElseIf GetNumberOfLockpicks()<1 And Not $PB_LockpickAuto Then
            PB_Halt("No lockpicks - restock, then resume")
        Else
            PB_Run()
        EndIf
    EndIf
    Sleep(50)
WEnd

Func PB_Active()
    PB_ApplyRendering()
    Return $PB_Running And Not $PB_Stop And Not $PB_Exit
EndFunc

Func PB_Events()
    PB_RefreshSupplies()
    PB_UpdateIdleTownReadiness()
    PB_ApplyRendering()
    If $PB_Stop Then
        $PB_Stop=False
        PB_Halt("Stopped")
    EndIf
    If $PB_AttachRequest Then
        $PB_AttachRequest=False
        PB_AttachCharacter()
    EndIf
    If $PB_Start Then
        $PB_Start=False
        If Not $PB_Attached Then
            PB_Stage("Attach a character before starting the run")
            Return
        EndIf
        If $PB_StoreRequest Or $PB_StoreTomesRequest Or $PB_EctoQuoteRequest Or $PB_EctoBuyRequest Or $PB_LockpickRequest Or $PB_IDRequest Or $PB_SellRequest Or $PB_SellReviewRequest Or $PB_SellAdopt>=0 Then
            PB_Stage("Finish the storage request before starting a run")
            Return
        EndIf
        If Not PB_VerifyConnection() Then Return
        $PB_FinishRun=False
        $PB_SessionClock=TimerInit()
        $PB_Running=True
        $PB_Status="Running"
        $PB_RenderRequest=True
        PB_SaveSettings()
        PB_Stage("Checking lockpicks and bag space")
    EndIf
    If $PB_SellReviewRequest Then
        $PB_SellReviewRequest=False
        If Not $PB_Running Then PB_ReviewSales()
    EndIf
    If $PB_SellAdopt>=0 Then
        Local $adoptRow=$PB_SellAdopt
        $PB_SellAdopt=-1
        PB_AdoptSaleItem($adoptRow)
    EndIf
    If $PB_SellRequest Then
        $PB_SellRequest=False
        If Not $PB_Running Then PB_SellTownLoot()
    EndIf
    If $PB_IDRequest Then
        $PB_IDRequest=False
        If Not $PB_Running Then PB_RestockIDKits(False)
    EndIf
    If $PB_LockpickRequest Then
        $PB_LockpickRequest=False
        If $PB_Running Then
            PB_LockpickMessage("Stop the runner in town before manual restocking")
        Else
            PB_RestockLockpicks(False)
        EndIf
    EndIf
    If $PB_EctoQuoteRequest Or $PB_EctoBuyRequest Then
        Local $buyEctos=$PB_EctoBuyRequest
        $PB_EctoQuoteRequest=False
        $PB_EctoBuyRequest=False
        If $PB_Running Then
            PB_EctoMessage("Stop the runner in town before using the manual ectoplasm controls")
        Else
            PB_EctoProcess($buyEctos)
        EndIf
    EndIf
    If $PB_ClearRunesRequest Then
        $PB_ClearRunesRequest=False
        For $r=0 To UBound($PB_Runes)-1
            $PB_Runes[$r][2]=0
            IniWrite($PB_CONFIG,"Runes",$PB_Runes[$r][1],0)
        Next
        PB_RefreshRuneArmor()
        PB_Log("All rune choices cleared")
    EndIf
    If $PB_StoreTomesRequest Then
        $PB_StoreTomesRequest=False
        If $PB_Running Then
            PB_TomeMessage("Stop the runner in town before manual tome storage")
        Else
            PB_StoreCarriedTomes(True,$PB_TomeScan)
        EndIf
    EndIf
    If $PB_StoreRequest Then
        Local $storeID=$PB_StoreRequest, $mods=$PB_StoreExpectedMods
        $PB_StoreRequest=0
        If $PB_Running Then
            PB_StorageMessage("Stop the runner in town before manual storage")
        Else
            PB_StoreRuneArmor($storeID,$mods)
        EndIf
    EndIf
    If $PB_ScanRequest Then
        $PB_ScanRequest=False
        If $PB_Attached Then
            PB_ScanBags(False)
            PB_RefreshRuneArmor()
            PB_Log("Scanned carried bags 1-4. Collection progress saved.")
        Else
            PB_Log("Attach a character first to scan carried inventory.")
        EndIf
    EndIf
EndFunc

Func PB_AttachCharacter()
    If $PB_Running Then Return False
    If $PB_Preview Then
        PB_Stage("Preview mode: game attachment is disabled")
        Return False
    EndIf
    If $PB_Character="" Then
        PB_Stage("Select a logged-in character")
        Return False
    EndIf
    If Not $PB_Attached Then
        PB_Stage("Attaching...")
        If Not Core_Initialize($PB_Character,False) Then
            PB_Stage("Attach failed - check game and script privileges")
            Return False
        EndIf
        $PB_Attached=True
        $PB_InitialCharacter=$PB_Character
        PB_Log("Opened selected game client")
    EndIf
    If Not PB_VerifyConnection() Then Return False
    $PB_Running=False
    $PB_Transition=False
    $PB_RenderRequest=True
    $PB_EctoStorageGold=Item_GetInventoryInfo("GoldStorage")
    PB_Stage("Connected - ready for inventory tests or Start Run")
    Return True
EndFunc

Func PB_ApplyRendering()
    If Not $PB_Attached Or $PB_Transition Then Return
    If $PB_RenderRequest Then
        $PB_RenderRequest=False
        If $PB_DisableRender And $PB_Running And Not $PB_Stop And Not $PB_Exit Then
            Ui_DisableRendering()
        Else
            Ui_EnableRendering()
        EndIf
        $PB_RenderApplied=Ui_GetRenderDisabled()
        If $PB_RenderApplied<>($PB_DisableRender And $PB_Running And Not $PB_Stop And Not $PB_Exit) Then PB_Log("Rendering state did not match request.")
    EndIf
    PB_UpdateGameWindow()
EndFunc

Func PB_Halt($why)
    PB_SessionPause()
    $PB_FinishRun=False
    $PB_Running=False
    $PB_Status=$why
    If $PB_Attached And Not $PB_Transition And ProcessExists($g_i_GWProcessId) Then
        Ui_EnableRendering()
        $PB_RenderApplied=Ui_GetRenderDisabled()
        If Map_GetInstanceInfo("Type")=1 Then Map_Move(Agent_GetAgentInfo(-2,"X"),Agent_GetAgentInfo(-2,"Y"),0)
    EndIf
    PB_RestoreGameWindow()
    PB_Log($why)
EndFunc

Func PB_Cleanup()
    PB_RestoreGameWindow()
    AdlibUnRegister("PB_Render")
    PB_SaveSettings()
    PB_SaveCollection()
    If $PB_Attached And ProcessExists($g_i_GWProcessId) Then Ui_EnableRendering()
EndFunc

Func PB_WriteSetting($section,$key,$value)
    If IniRead($PB_CONFIG,$section,$key,"") == String($value) Then Return
    IniWrite($PB_CONFIG,$section,$key,$value)
EndFunc

Func PB_SaveSettings()
    PB_WriteSetting("Merchant","Enabled",Number($PB_SellEnabled))
    PB_WriteSetting("Identification","UseStorage",Number($PB_IDUseStorage))
    PB_WriteSetting("Runner","PurpleShieldHunt",Number($PB_PurpleHunt))
    PB_WriteSetting("Window","X",$PB_WindowX)
    PB_WriteSetting("Window","Y",$PB_WindowY)
    PB_WriteSetting("Identification","Enabled",Number($PB_IDAuto))
    PB_WriteSetting("Identification","BelowUses",Number($PB_IDBelow))
    PB_WriteSetting("Identification","TargetUses",Number($PB_IDTarget))
    PB_WriteSetting("Identification","ReserveGold",Number($PB_IDReserve))
    PB_WriteSetting("Identification","MaxUnitGold",Number($PB_IDCap))
    PB_WriteSetting("Lockpicks","Enabled",Number($PB_LockpickAuto))
    PB_WriteSetting("Lockpicks","Below",Number($PB_LockpickBelow))
    PB_WriteSetting("Lockpicks","Target",Number($PB_LockpickTarget))
    PB_WriteSetting("Lockpicks","ReserveGold",Number($PB_LockpickReserve))
    PB_WriteSetting("Lockpicks","MaxUnitGold",Number($PB_LockpickMaxPrice))
    PB_WriteSetting("Lockpicks","UseStorage",Number($PB_LockpickUseStorage))
    PB_WriteSetting("Ectoplasm","Enabled",Number($PB_EctoEnabled))
    PB_WriteSetting("Ectoplasm","ThresholdPlatinum",$PB_EctoThreshold)
    PB_WriteSetting("Ectoplasm","ReservePlatinum",$PB_EctoReserve)
    PB_WriteSetting("Ectoplasm","MaxUnitGold",$PB_EctoMaxPrice)
    PB_WriteSetting("Ectoplasm","VisitLimit",$PB_EctoLimit)
    PB_WriteSetting("Runner","PickupRegularTomes",Number($PB_PickRegular))
    PB_WriteSetting("Runner","PickupEliteTomes",Number($PB_PickElite))
    PB_WriteSetting("Runner","TomeStackDepositV1",Number($PB_StoreTomes))
    PB_WriteSetting("Runner","AutoRuneStorage",Number($PB_AutoRuneStorage))
    PB_WriteSetting("Runner","HardMode",Number($PB_HM))
    PB_WriteSetting("Runner","PickupArmor",Number($PB_Armor))
    PB_WriteSetting("Runner","MinimizeGame",Number($PB_MinimizeGame))
    PB_WriteSetting("Runner","DisableRendering",Number($PB_DisableRender))
    PB_WriteSetting("Runner","IdentifyLoot",Number($PB_Identify))
    PB_WriteSetting("Runner","LoadBuild",Number($PB_LoadBuild))
EndFunc

Func PB_LoadSettings()
    $PB_SellEnabled=Number(IniRead($PB_CONFIG,"Merchant","Enabled",0))<>0
    $PB_IDUseStorage=Number(IniRead($PB_CONFIG,"Identification","UseStorage",0))<>0
    $PB_PurpleHunt=Number(IniRead($PB_CONFIG,"Runner","PurpleShieldHunt",0))<>0
    $PB_IDAuto=Number(IniRead($PB_CONFIG,"Identification","Enabled",0))<>0
    $PB_IDBelow=Number(IniRead($PB_CONFIG,"Identification","BelowUses",10))
    $PB_IDTarget=Number(IniRead($PB_CONFIG,"Identification","TargetUses",100))
    $PB_IDReserve=Number(IniRead($PB_CONFIG,"Identification","ReserveGold",10000))
    $PB_IDCap=Number(IniRead($PB_CONFIG,"Identification","MaxUnitGold",500))
    $PB_LockpickAuto=Number(IniRead($PB_CONFIG,"Lockpicks","Enabled",0))<>0
    $PB_LockpickBelow=Number(IniRead($PB_CONFIG,"Lockpicks","Below",10))
    $PB_LockpickTarget=Number(IniRead($PB_CONFIG,"Lockpicks","Target",50))
    $PB_LockpickReserve=Number(IniRead($PB_CONFIG,"Lockpicks","ReserveGold",10000))
    $PB_LockpickMaxPrice=Number(IniRead($PB_CONFIG,"Lockpicks","MaxUnitGold",1500))
    $PB_LockpickUseStorage=Number(IniRead($PB_CONFIG,"Lockpicks","UseStorage",0))<>0
    $PB_EctoEnabled=Number(IniRead($PB_CONFIG,"Ectoplasm","Enabled",0))<>0
    $PB_EctoThreshold=Number(IniRead($PB_CONFIG,"Ectoplasm","ThresholdPlatinum",900))
    $PB_EctoReserve=Number(IniRead($PB_CONFIG,"Ectoplasm","ReservePlatinum",800))
    $PB_EctoMaxPrice=Number(IniRead($PB_CONFIG,"Ectoplasm","MaxUnitGold",10000))
    $PB_EctoLimit=Number(IniRead($PB_CONFIG,"Ectoplasm","VisitLimit",5))
    $PB_PickRegular=Number(IniRead($PB_CONFIG,"Runner","PickupRegularTomes",1))<>0
    $PB_PickElite=Number(IniRead($PB_CONFIG,"Runner","PickupEliteTomes",1))<>0
    $PB_StoreTomes=Number(IniRead($PB_CONFIG,"Runner","TomeStackDepositV1",0))=1
    $PB_AutoRuneStorage=Number(IniRead($PB_CONFIG,"Runner","AutoRuneStorage",0))<>0
    $PB_HM=Number(IniRead($PB_CONFIG,"Runner","HardMode",0))<>0
    $PB_Armor=Number(IniRead($PB_CONFIG,"Runner","PickupArmor",0))<>0
    $PB_MinimizeGame=Number(IniRead($PB_CONFIG,"Runner","MinimizeGame",0))<>0
    $PB_DisableRender=Number(IniRead($PB_CONFIG,"Runner","DisableRendering",0))<>0
    $PB_Identify=Number(IniRead($PB_CONFIG,"Runner","IdentifyLoot",1))<>0
    $PB_LoadBuild=Number(IniRead($PB_CONFIG,"Runner","LoadBuild",1))<>0
EndFunc

Func PB_RefreshCharacters()
    Local $names=Scanner_GetLoggedCharNames(), $split=StringSplit($names,"|",2)
    ReDim $PB_Characters[0]
    For $i=0 To UBound($split)-1
        If StringStripWS($split[$i],3)="" Then ContinueLoop
        Local $n=UBound($PB_Characters)
        ReDim $PB_Characters[$n+1]
        $PB_Characters[$n]=StringStripWS($split[$i],3)
    Next
EndFunc

Func PB_Log($message)
    $message=PB_RedactNames($message)
    Local $n=UBound($PB_Logs)
    ReDim $PB_Logs[$n+1]
    $PB_Logs[$n]=@HOUR & ":" & @MIN & ":" & @SEC & "   " & $message
    If UBound($PB_Logs)>200 Then _ArrayDelete($PB_Logs,0)
    Local $log=FileOpen(@ScriptDir & "\Activity.log",1)
    If $log<>-1 Then
        FileWriteLine($log,$PB_Logs[UBound($PB_Logs)-1])
        FileClose($log)
    EndIf
EndFunc

Func PB_Stage($message)
    $PB_Status=PB_RedactNames($message)
    PB_Log($message)
EndFunc

Func Out($message)
    PB_Log($message)
EndFunc

Func PB_WaitMap($map,$type)
    $PB_Transition=True
    Local $t=TimerInit(), $stableSince=0, $previousID=0, $loadedSeen=False
    While PB_Active()
        If Not ProcessExists($g_i_GWProcessId) Then
            $PB_Attached=False
            PB_Halt("Guild Wars process exited during map transition")
            Return False
        EndIf
        If Map_MapIsLoaded() Then $loadedSeen=True
        Local $id=Agent_GetMyID()
        If Map_GetMapID()=$map And Map_GetInstanceInfo("Type")=$type And $loadedSeen And $id<>0 And $id=World_GetWorldInfo("MyID") And Agent_GetAgentPtr($id)<>0 Then
            If $id<>$previousID Or $stableSince=0 Then $stableSince=TimerInit()
            If TimerDiff($stableSince)>=1500 Then
                $PB_Transition=False
                PB_Log("Map ready: map=" & $map & ", player=" & $id & "; stable for 1.5 seconds")
                Return True
            EndIf
        Else
            $stableSince=0
        EndIf
        $previousID=$id
        If TimerDiff($t)>30000 Then
            PB_Halt("Map transition/readiness timed out")
            Return False
        EndIf
        Sleep(100)
    WEnd
    Return False
EndFunc

Func PB_TravelTown()
    If Not PB_Active() Then Return False
    PB_Stage("Returning to Kaineng; waiting for full map readiness")
    $PB_Transition=True
    Map_TravelTo(194,Map_GetCharacterInfo("Language"),Map_GetCharacterInfo("Region"),0,False)
    Return PB_WaitMap(194,0)
EndFunc

Func PB_Run()
    If $PB_FinishRun And Map_GetMapID()=194 And Map_GetInstanceInfo("Type")=0 Then
        PB_Halt("Finished - safely stopped in Kaineng")
        Return
    EndIf
    $PB_RunClock=TimerInit()
    If Map_GetMapID()<>194 Or Map_GetInstanceInfo("Type")<>0 Then
        PB_Log("Travelling to Kaineng Center")
        If Not PB_TravelTown() Then Return
    EndIf
    If Not PB_Active() Then Return
    If $PB_LockpickAuto And GetNumberOfLockpicks()<$PB_LockpickBelow Then PB_RestockLockpicks(True)
    If Not PB_Active() Then Return
    $PB_Lockpicks=GetNumberOfLockpicks()
    If $PB_Lockpicks<1 Then
        PB_Halt("No lockpicks - check restock status")
        Return
    EndIf
    If $PB_IDAuto Then PB_RestockIDKits(True)
    If Not PB_Active() Then Return
    PB_Stage("Setting " & ($PB_HM ? "Hard Mode" : "Normal Mode"))
    If Party_GetPartyContextInfo("IsHardMode")<>$PB_HM Then Ui_SetDifficulty($PB_HM ? 1 : 0)
    Local $modeTimer=TimerInit()
    While (Party_GetPartyContextInfo("IsHardMode")<>$PB_HM) And PB_Active()
        If TimerDiff($modeTimer)>4000 Then
            PB_Halt("Difficulty change failed - check party leader / Hard Mode unlock")
            Return
        EndIf
        Sleep(100)
    WEnd
    If $PB_LoadBuild Then
        PB_Stage("Loading character skillbar and attributes")
        If Not PB_SetupCharacter() Then
            If $PB_Exit Or $PB_Stop Then Return
            PB_Halt($PB_SetupFailure)
            Return
        EndIf
        Sleep(600)
    EndIf
    If Not PB_Active() Then Return
    PB_Stage("Walking to the Bukdek exit")
    ; Original Bukdek route supports Kaineng's three spawn positions.
    Local $x=Agent_GetAgentInfo(-2,"X"), $y=Agent_GetAgentInfo(-2,"Y")
    PB_Log("Kaineng position: " & Round($x) & ", " & Round($y))
    If ComputeDistance($x,$y,3189,-1545)<700 Then
        If Not PB_Walk(2999,-2334) Then Return
        If Not PB_Walk(2784,-3922) Then Return
    ElseIf ComputeDistance($x,$y,-855,-1548)<700 Then
        If Not PB_Walk(-777,-3342) Then Return
        If Not PB_Walk(1156,-3668) Then Return
        If Not PB_Walk(2383,-3907) Then Return
    ElseIf ComputeDistance($x,$y,2786,652)<700 Then
        If Not PB_Walk(2990,-231) Then Return
        If Not PB_Walk(3110,-1491) Then Return
        If Not PB_Walk(2999,-2334) Then Return
        If Not PB_Walk(2784,-3922) Then Return
    ElseIf ComputeDistance($x,$y,2681,-4305)<1000 Then
        ; Already near the exit after an interrupted run.
    Else
        ; Any valid town position can join the existing exit route.
        If Not PB_WalkToExitRoute() Then Return
    EndIf
    If Not PB_Active() Then Return
    If Not PB_Walk(2681,-4305) Then Return
    PB_Stage("Entering Bukdek Byway")
    $PB_Transition=True
    Map_InitMapIsLoaded()
    Map_Move(3310,-4815)
    If Not PB_WaitMap(240,1) Then Return
    PB_Log("Bukdek Byway - " & ($PB_HM ? "Hard Mode" : "Normal Mode"))
    Local $points[5][2]=[[-5908,18067],[-3488,16224],[7,16777],[2461,17069],[3512,15378]]
    For $i=0 To 4
        If Not PB_Active() Then Return
        If GetIsDead(-2) Then ExitLoop
        If $i<4 Then
            If Not PB_Walk($points[$i][0],$points[$i][1]) Then Return
        Else
            MoveChestRunning($points[$i][0],$points[$i][1],150)
        EndIf
    Next
    If Not PB_Active() Then Return
    If Not GetIsDead(-2) Then PB_OpenChest()
    If Not PB_Active() Then Return
    $PB_Runs+=1
    If GetIsDead(-2) Then $PB_Fails+=1
    $PB_LastRun=Int(TimerDiff($PB_RunClock)/1000)
    PB_Log("Run " & $PB_Runs & " complete - " & $PB_LastRun & "s")
    If Not PB_TravelTown() Then Return
    PB_Stage("Inspecting collected loot in Kaineng")
    PB_ScanBags($PB_Identify)
    If Not PB_Active() Then Return
    PB_RefreshRuneArmor()
    PB_AutoStoreRuneArmor()
    If Not PB_Active() Then Return
    If $PB_StoreTomes Then PB_StoreCarriedTomes(False)
    If Not PB_Active() Then Return
    If $PB_SellEnabled Then PB_SellTownLoot()
    If Not PB_Active() Then Return
    If $PB_EctoEnabled Then PB_EctoProcess(True)
    If Not PB_Active() Then Return
    PB_RefreshSupplies(True)
    If $PB_FinishRun Then PB_Halt("Finished current run and town cleanup")
EndFunc

Func PB_GroundIDs()
    Local $ids="|", $items=Item_GetItemArray()
    For $i=1 To $items[0]
        If Item_GetItemInfoByPtr($items[$i],"AgentID")<>0 Then $ids &= Item_GetItemInfoByPtr($items[$i],"ItemID") & "|"
    Next
    Return $ids
EndFunc

Func PB_BagContains($id)
    For $bag=1 To 4
        For $slot=1 To Item_GetBagInfo(Item_GetBagPtr($bag),"Slots")
            Local $item=Item_GetItemBySlot($bag,$slot)
            If $item<>0 And Item_GetItemInfoByPtr($item,"ItemID")=$id Then Return True
        Next
    Next
    Return False
EndFunc

Func PB_Pickable($item)
    Local $tomeType=PB_TomeType(Item_GetItemInfoByPtr($item,"ModelID"))
    If $tomeType=1 Then Return $PB_PickRegular
    If $tomeType=2 Then Return $PB_PickElite
    If PB_IsArmor($item) Or Item_IsRuneOrInsignia(Item_GetItemInfoByPtr($item,"ModelID")) Then Return $PB_Armor
    If PB_Kind($item)>=0 Then
        ; Collect unidentified candidates first; target stats become reliable after identification.
        Local $rarity=Item_GetItemInfoByPtr($item,"Rarity")
        If $rarity=2626 Then Return PB_PurpleShieldHuntNeeded() And PB_Kind($item)=0 And PB_IsPlagueborn($item)
        Return $rarity=2624
    EndIf
    Return False
EndFunc

Func PB_OpenChest()
    Local $chest=GetNearestChestToAgent(-2,5000,$GC_I_AGENT_TYPE_GADGET,1,"ChestFilter")
    If $chest=0 Then
        PB_Log("No chest detected within 5000 of route endpoint: " & Round(Agent_GetAgentInfo(-2,"X")) & ", " & Round(Agent_GetAgentInfo(-2,"Y")))
        Return
    EndIf
    Local $x=Agent_GetAgentInfo($chest,"X"), $y=Agent_GetAgentInfo($chest,"Y")
    If Not MoveChestRunning($x,$y,80) Or Not PB_Active() Or GetIsDead(-2) Then Return
    Local $before=PB_GroundIDs(), $picks=GetNumberOfLockpicks()
    Agent_GoSignpost($chest)
    Sleep(400)
    If Not PB_Active() Then Return
    Item_OpenChest()
    Local $timer=TimerInit(), $found=False, $items
    Do
        If Not PB_Active() Or GetIsDead(-2) Then Return
        Sleep(200)
        $items=Item_GetItemArray()
        For $i=1 To $items[0]
            Local $item=$items[$i], $id=Item_GetItemInfoByPtr($item,"ItemID"), $agent=Item_GetItemInfoByPtr($item,"AgentID")
            If $id=0 Or $agent=0 Or StringInStr($before,"|" & $id & "|") Then ContinueLoop
            If ComputeDistance(Agent_GetAgentInfo($agent,"X"),Agent_GetAgentInfo($agent,"Y"),$x,$y)>400 Then ContinueLoop
            $found=True
        Next
    Until $found Or TimerDiff($timer)>6000
    If Not $found Then
        PB_Log("Opening not confirmed: no new nearby drop")
        Return
    EndIf
    $PB_Chests+=1
    Local $remaining=GetNumberOfLockpicks()
    If $remaining<$picks Then $PB_Broken+=$picks-$remaining
    $PB_Lockpicks=$remaining
    For $i=1 To $items[0]
        If Not PB_Active() Or GetIsDead(-2) Then Return
        Local $item=$items[$i], $id=Item_GetItemInfoByPtr($item,"ItemID"), $agent=Item_GetItemInfoByPtr($item,"AgentID")
        If $id=0 Or $agent=0 Or StringInStr($before,"|" & $id & "|") Then ContinueLoop
        If ComputeDistance(Agent_GetAgentInfo($agent,"X"),Agent_GetAgentInfo($agent,"Y"),$x,$y)>400 Then ContinueLoop
        If Not PB_Pickable($item) Then ContinueLoop
        Local $gold=Item_GetItemInfoByPtr($item,"Rarity")=2624
        Local $model=Item_GetItemInfoByPtr($item,"ModelID"),$isTome=PB_TomeType($model)>0,$beforeTomes=0,$dropKind=PB_Kind($item)
        If $isTome Then $beforeTomes=PB_CarriedModelQty($model)
        Item_PickUpItem($agent)
        Local $wait=TimerInit()
        While PB_Active() And TimerDiff($wait)<8000
            If PB_BagContains($id) Then ExitLoop
            If $isTome And PB_CarriedModelQty($model)>$beforeTomes Then ExitLoop
            If GetIsDead(-2) Then Return
            Sleep(100)
        WEnd
        Local $tomeGain=0
        If $isTome Then $tomeGain=_Max(0,PB_CarriedModelQty($model)-$beforeTomes)
        If PB_BagContains($id) Or $tomeGain>0 Then
            If $isTome Then
                $PB_TomePending[$model-21786]+=$tomeGain
                PB_Log("Tome pickup confirmed: " & $tomeGain & " " & PB_TomeName($model))
            Else
                $PB_Looted &= $id & "|"
            EndIf
            PB_TrackLootByID($id)
            PB_RecordPickup($id,$model,$dropKind)
            $PB_Picks+=1
            If $gold Then $PB_Golds+=1
            PB_Log("Pickup confirmed: item " & $id)
        EndIf
    Next
EndFunc

; Optional callbacks referenced by the library's standalone entry points.
Func Extend_Write()
EndFunc
Func Extend_AssemblerWriteDetour()
EndFunc
Func StartBot()
    $PB_Start=True
EndFunc
Func _Exit()
    $PB_Exit=True
EndFunc

Func Extend_Assembler()
EndFunc

Func Extend_AssemblerData()
EndFunc

Func Extend_AddPattern()
    PB_AddStoragePattern()
EndFunc

Func Extend_Scanner()
    PB_ResolveStorageConnection()
EndFunc

Func Extend_InitializeResult()
EndFunc

Func PB_WalkToExitRoute()
    ; Join the closest existing town-route waypoint, then follow its exit lane.
    Local $points[7][3]=[[2990,-231,1],[3110,-1491,2],[2999,-2334,3],[2784,-3922,-1],[-777,-3342,5],[1156,-3668,6],[2383,-3907,3]]
    Local $x=Agent_GetAgentInfo(-2,"X"),$y=Agent_GetAgentInfo(-2,"Y"),$nearest=0,$distance=1.0e20
    For $i=0 To 6
        Local $d=ComputeDistance($x,$y,$points[$i][0],$points[$i][1])
        If $d<$distance Then
            $distance=$d
            $nearest=$i
        EndIf
    Next
    PB_Log("Joining Bukdek exit route from current position at waypoint " & $nearest)
    While $nearest>=0 And PB_Active()
        If Not PB_Walk($points[$nearest][0],$points[$nearest][1]) Then Return False
        $nearest=$points[$nearest][2]
    WEnd
    Return PB_Active()
EndFunc
