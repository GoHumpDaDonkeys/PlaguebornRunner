#include-once
Global $PB_Filter=0, $PB_OnlyMissing=False, $PB_OnlyKeep=False
Global $PB_NewKind=0, $PB_NewReq=9, $PB_NewAttr=1, $PB_NewMod1=1, $PB_NewMod2=3
Global $PB_Search="", $PB_RuneSearch="", $PB_Tab=0
Global Const $PB_Gold=0xFF76CAE8, $PB_Jade=0xFF9EDB72, $PB_Muted=0xFFA4A298
Global Const $PB_Dim=0xFF292D26, $PB_Red=0xFF8C8DE8

Func PB_Theme()
    _ImGui_StyleColorsDark()
    _ImGui_SetStyleColor($ImGuiCol_WindowBg,0xFF111610)
    _ImGui_SetStyleColor($ImGuiCol_ChildBg,0xFF1A2118)
    _ImGui_SetStyleColor($ImGuiCol_PopupBg,0xFF202A1D)
    _ImGui_SetStyleColor($ImGuiCol_Text,0xFFE8EBE1)
    _ImGui_SetStyleColor($ImGuiCol_TextDisabled,$PB_Muted)
    _ImGui_SetStyleColor($ImGuiCol_Border,0xFF3B4932)
    _ImGui_SetStyleColor($ImGuiCol_FrameBg,0xFF2A3224)
    _ImGui_SetStyleColor($ImGuiCol_FrameBgHovered,0xFF3B4932)
    _ImGui_SetStyleColor($ImGuiCol_FrameBgActive,0xFF4C5D3B)
    _ImGui_SetStyleColor($ImGuiCol_Button,0xFF35482A)
    _ImGui_SetStyleColor($ImGuiCol_ButtonHovered,0xFF536A38)
    _ImGui_SetStyleColor($ImGuiCol_ButtonActive,0xFF657F43)
    _ImGui_SetStyleColor($ImGuiCol_CheckMark,$PB_Jade)
    _ImGui_SetStyleColor($ImGuiCol_Header,0xFF3E5030)
    _ImGui_SetStyleColor($ImGuiCol_HeaderHovered,0xFF50663B)
    _ImGui_SetStyleColor($ImGuiCol_Tab,0xFF242D20)
    _ImGui_SetStyleColor($ImGuiCol_TabActive,0xFF465F32)
    _ImGui_SetStyleColor($ImGuiCol_TabHovered,0xFF5B7540)
    _ImGui_SetStyleColor($ImGuiCol_TitleBgActive,0xFF202B1B)
    _ImGui_SetStyleColor($ImGuiCol_Separator,0xFF465638)
    _ImGui_SetStyleColor($ImGuiCol_PlotHistogram,$PB_Jade)
EndFunc

Func PB_Render()
    If $PB_UIBusy Or $PB_Exit Then Return
    $PB_UIBusy=True
    Static $lastEnd=0
    Local $begin=TimerInit(), $gap=0
    If $lastEnd Then $gap=TimerDiff($lastEnd)
    If Not _ImGui_PeekMsg() Then
        $PB_Exit=True
        $PB_Stop=True
        $PB_RenderRequest=True
        $PB_UIBusy=False
        Return
    EndIf
    _ImGui_BeginFrame()
    _ImGui_SetNextWindowPos(_Max(0,_Min(@DesktopWidth-160,$PB_WindowX)),_Max(0,_Min(@DesktopHeight-100,$PB_WindowY)),$ImGuiCond_Once)
    _ImGui_SetNextWindowSize(1200,820,$ImGuiCond_Always)
    If Not _ImGui_Begin($PB_WindowTitle,True,BitOR($ImGuiWindowFlags_NoResize,$ImGuiWindowFlags_NoCollapse)) Then
        $PB_Exit=True
        _ImGui_End()
        _ImGui_EndFrame()
        $PB_UIBusy=False
        Return
    EndIf
    Local $windowPosition=_ImGui_GetWindowPos()
    $PB_WindowX=Int($windowPosition[0])
    $PB_WindowY=Int($windowPosition[1])
    _ImGui_SetWindowFontScale(1.08)
    _ImGui_PushStyleVar($ImGuiStyleVar_FrameRounding,5)
    _ImGui_PushStyleVar($ImGuiStyleVar_ChildRounding,9)
    _ImGui_PushStyleVarPos($ImGuiStyleVar_FramePadding,10,7)
    PB_BrandBanner()
    PB_Header()
    If _ImGui_BeginTabBar("PB_Tabs") Then
        If _ImGui_BeginTabItem("  RUNNER  ") Then
            PB_Dashboard()
            _ImGui_EndTabItem()
        EndIf
        If _ImGui_BeginTabItem("  COLLECTION  ") Then
            PB_CollectionUI()
            _ImGui_EndTabItem()
        EndIf
        If _ImGui_BeginTabItem("  RUNES & ARMOR  ") Then
            PB_RunesUI()
            _ImGui_EndTabItem()
        EndIf
        If _ImGui_BeginTabItem("  TOMES & STORAGE  ") Then
            PB_TomesUI()
            _ImGui_EndTabItem()
        EndIf
        If _ImGui_BeginTabItem("  ECTOPLASM  ") Then
            PB_EctoUI()
            _ImGui_EndTabItem()
        EndIf
        If _ImGui_BeginTabItem("  ACTIVITY  ") Then
            _ImGui_BeginChild("Activity",-1,535,True)
            For $i=UBound($PB_Logs)-1 To 0 Step -1
                _ImGui_TextWrapped(PB_DisplayText($PB_Logs[$i]))
            Next
            _ImGui_EndChild()
            _ImGui_EndTabItem()
        EndIf
        _ImGui_EndTabBar()
    EndIf
    _ImGui_Separator()
    _ImGui_TextDisabled(PB_DisplayText("PUBLIC BETA 0.8.6  |  Collection progress saves locally"))
    _ImGui_PopStyleVar(3)
    _ImGui_End()
    _ImGui_EndFrame(0xFF111610)
    Local $draw=TimerDiff($begin)
    If $gap>300 Or $draw>300 Then FileWriteLine(@ScriptDir & "\GUI-timing.log",@HOUR & ":" & @MIN & ":" & @SEC & " gap_ms=" & Round($gap) & " draw_ms=" & Round($draw) & " attached=" & $PB_Attached & " running=" & $PB_Running & " transition=" & $PB_Transition)
    $lastEnd=TimerInit()
    $PB_UIBusy=False
EndFunc

Func PB_Header()
    _ImGui_Columns(3,"Header",False)
    _ImGui_TextDisabled(PB_DisplayText("CHARACTER"))
    Local $name=PB_CurrentClientLabel()
    _ImGui_SetNextItemWidth(-1)
    If _ImGui_BeginCombo("##character",$name) Then
        For $i=0 To UBound($PB_Characters)-1
            If _ImGui_Selectable(PB_ClientLabel($i),$PB_Character=$PB_Characters[$i]) And Not $PB_Attached Then $PB_Character=$PB_Characters[$i]
        Next
        _ImGui_EndCombo()
    EndIf
    _ImGui_NextColumn()
    _ImGui_TextDisabled(PB_DisplayText("EXPEDITION"))
    _ImGui_TextColored(PB_DisplayText($PB_HM ? "HARD MODE / GOLD HUNT" : "NORMAL MODE / Q8 HUNT"),$PB_Gold)
    _ImGui_NextColumn()
    _ImGui_TextDisabled(PB_DisplayText("CONTROL"))
    If $PB_SellBusy Then
        If _ImGui_Button("CANCEL MERCHANT CLEANUP",240,32) Then
            $PB_SellCancel=True
            $PB_LockpickCancel=True
        EndIf
    ElseIf $PB_LockpickBusy Then
        If _ImGui_Button("CANCEL RESTOCK",220,32) Then
            $PB_LockpickCancel=True
            $PB_LockpickAuto=False
            PB_SaveSettings()
        EndIf
    ElseIf $PB_EctoBusy Then
        If _ImGui_Button("CANCEL ECTO VISIT",220,32) Then
            $PB_EctoCancel=True
            $PB_EctoEnabled=False
            PB_SaveSettings()
        EndIf
    ElseIf $PB_Running Then
        If _ImGui_Button("STOP RUNNER",220,32) Then
            $PB_Stop=True
            $PB_RenderRequest=True
        EndIf
    Else
        If Not $PB_Attached Then
            If _ImGui_Button("ATTACH CLIENT",220,32) Then $PB_AttachRequest=True
        Else
            If _ImGui_Button("START RUN",220,32) Then $PB_Start=True
        EndIf
    EndIf
    _ImGui_SameLine()
    If _ImGui_Button("Scan bags",110,32) Then $PB_ScanRequest=True
    _ImGui_Columns(1)
    Local $headerStatus=$PB_Status
    If $PB_Celebration<>"" Then
        If TimerDiff($PB_CelebrationClock)<12000 Then $headerStatus=$PB_Celebration
    EndIf
    _ImGui_TextColored(PB_DisplayText($headerStatus),$PB_Running ? $PB_Jade : $PB_Gold)
    If $PB_Running Then
        _ImGui_SameLine(720)
        If _ImGui_Button($PB_FinishRun ? "FINISH QUEUED - CLICK TO CANCEL" : "FINISH CURRENT RUN",340,26) Then $PB_FinishRun=Not $PB_FinishRun
    EndIf
    _ImGui_Separator()
EndFunc

Func PB_Stat($title,$value,$sub)
    _ImGui_BeginChild("stat" & $title,-1,102,True)
    _ImGui_TextDisabled(PB_DisplayText($title))
    _ImGui_SetWindowFontScale(1.7)
    _ImGui_TextColored(PB_DisplayText($value),$PB_Gold)
    _ImGui_SetWindowFontScale(1.08)
    _ImGui_TextDisabled(PB_DisplayText($sub))
    _ImGui_EndChild()
EndFunc

Func PB_BrandBanner()
    _ImGui_BeginChild("BrandBanner",-1,94,False)
    PB_Icon(0,80)
    _ImGui_SameLine()
    _ImGui_BeginGroup()
    _ImGui_SetWindowFontScale(2.15)
    _ImGui_TextColored(PB_DisplayText("P L A G U E B O R N"),$PB_Gold)
    _ImGui_SetWindowFontScale(1.08)
    _ImGui_TextColored(PB_DisplayText("CHEST RUNNER   /   THE KAINENG COLLECTION"),$PB_Jade)
    _ImGui_TextDisabled(PB_DisplayText("BUKDEK BYWAY   |   CURATED LOOT & PERFECT ROLLS"))
    _ImGui_EndGroup()
    ; Right side intentionally reserved for the future team identity.
    _ImGui_EndChild()
    _ImGui_Separator()
EndFunc

Func PB_DashboardCards()
    _ImGui_BeginChild("Dashboard",-1,535,False)
    _ImGui_Columns(2,"RunnerTop",False)
    _ImGui_BeginChild("RunSettingsCard",-1,195,True)
    PB_Icon(2,48)
    _ImGui_SameLine()
    _ImGui_TextColored(PB_DisplayText("RUN SETTINGS"),$PB_Gold)
    Local $mode=$PB_HM
    _ImGui_CheckBox("Hard Mode / gold hunt",$mode)
    If $mode<>$PB_HM And Not $PB_Running Then
        $PB_HM=$mode
        PB_SaveSettings()
    EndIf
    _ImGui_TextDisabled(PB_DisplayText($PB_Running ? "Stop to change difficulty." : "Unchecked: Normal Mode / Q8 hunt"))
    If _ImGui_CheckBox("Load running skillbar",$PB_LoadBuild) Then PB_SaveSettings()
    If _ImGui_CheckBox("Disable game rendering",$PB_DisableRender) Then
        $PB_RenderRequest=True
        PB_SaveSettings()
    EndIf
    If _ImGui_CheckBox("Minimize game when rendering is off",$PB_MinimizeGame) Then
        $PB_RenderRequest=True
        PB_SaveSettings()
    EndIf
    _ImGui_EndChild()
    _ImGui_NextColumn()
    _ImGui_BeginChild("LootPreferencesCard",-1,195,True)
    PB_Icon(5,48)
    _ImGui_SameLine()
    _ImGui_TextColored(PB_DisplayText("LOOT PREFERENCES"),$PB_Gold)
    If _ImGui_CheckBox("Armor & loose runes",$PB_Armor) Then PB_SaveSettings()
    If _ImGui_CheckBox("Regular tomes",$PB_PickRegular) Then PB_SaveSettings()
    _ImGui_SameLine(260)
    If _ImGui_CheckBox("Elite tomes",$PB_PickElite) Then PB_SaveSettings()
    If _ImGui_CheckBox("Identify carried gold & collected loot",$PB_Identify) Then PB_SaveSettings()
    _ImGui_TextDisabled(PB_DisplayText($PB_StoreTomes ? "Tome storage: matching stacks" : "Tome storage: manual"))
    _ImGui_EndChild()
    _ImGui_Columns(1)
    _ImGui_Dummy(0,8)
    _ImGui_Columns(2,"RunnerBottom",False)
    PB_LockpickCard()
    _ImGui_NextColumn()
    _ImGui_BeginChild("RunStatisticsCard",-1,305,True)
    PB_Icon(7,54)
    _ImGui_SameLine()
    _ImGui_TextColored(PB_DisplayText("EXPEDITION RECORD"),$PB_Gold)
    _ImGui_Columns(2,"RunNumbers",False)
    _ImGui_TextColored(PB_DisplayText("RUNS  /  " & $PB_Runs),$PB_Jade)
    _ImGui_Text(PB_DisplayText("Chests opened: " & $PB_Chests))
    _ImGui_Text(PB_DisplayText("Gold drops: " & $PB_Golds))
    _ImGui_NextColumn()
    _ImGui_TextColored(PB_DisplayText("LAST RUN  /  " & $PB_LastRun & "s"),$PB_Jade)
    _ImGui_Text(PB_DisplayText("Lockpicks broken: " & $PB_Broken))
    _ImGui_Text(PB_DisplayText("Deaths: " & $PB_Fails))
    _ImGui_Columns(1)
    _ImGui_Dummy(0,10)
    _ImGui_TextColored(PB_DisplayText("LATEST ACTIVITY"),$PB_Gold)
    If UBound($PB_Logs) Then
        _ImGui_TextWrapped(PB_DisplayText($PB_Logs[UBound($PB_Logs)-1]))
    Else
        _ImGui_TextWrapped(PB_DisplayText("Attach your character, review your preferences, then start your expedition."))
    EndIf
    Local $elapsed=PB_ElapsedSeconds()
    _ImGui_Text(PB_DisplayText("Active time: " & PB_ElapsedText()))
    _ImGui_Text(PB_DisplayText("Runs/hour: " & ($elapsed>0 ? Round($PB_Runs*3600/$elapsed,1) : 0)))
    _ImGui_Text(PB_DisplayText("Chest discovery: " & ($PB_Runs>0 ? Round($PB_Chests*100/$PB_Runs,1) : 0) & " percent"))
    _ImGui_Text(PB_DisplayText("Lockpick retention: " & ($PB_Chests>0 ? Round(_Max(0,$PB_Chests-$PB_Broken)*100/$PB_Chests,1) : 0) & " percent"))
    _ImGui_TextDisabled(PB_DisplayText($PB_RenderApplied ? "GAME RENDERING OFF" : "GAME RENDERING ON"))
    _ImGui_EndChild()
    _ImGui_Columns(1)
    _ImGui_EndChild()
EndFunc

Func PB_LockpickCard()
    _ImGui_BeginChild("LockpickSuppliesCard",-1,305,True)
    PB_Icon(19,54)
    _ImGui_SameLine()
    _ImGui_BeginGroup()
    _ImGui_TextColored(PB_DisplayText("LOCKPICK SUPPLIES"),$PB_Gold)
    _ImGui_Text(PB_DisplayText($PB_Lockpicks & " carried  /  " & $PB_LockpickBought & " purchased"))
    _ImGui_EndGroup()
    If _ImGui_CheckBox("Auto-buy in Kaineng",$PB_LockpickAuto) Then PB_SaveSettings()
    _ImGui_SameLine(265)
    If _ImGui_CheckBox("Fund from storage",$PB_LockpickUseStorage) Then PB_SaveSettings()
    _ImGui_Columns(4,"SupplyLimits",False)
    _ImGui_TextDisabled(PB_DisplayText("BUY BELOW"))
    _ImGui_SetNextItemWidth(-1)
    If _ImGui_InputInt("##PickBelow",$PB_LockpickBelow) Then PB_SaveSettings()
    _ImGui_NextColumn()
    _ImGui_TextDisabled(PB_DisplayText("RESTOCK TO"))
    _ImGui_SetNextItemWidth(-1)
    If _ImGui_InputInt("##PickTarget",$PB_LockpickTarget) Then PB_SaveSettings()
    _ImGui_NextColumn()
    _ImGui_TextDisabled(PB_DisplayText("GOLD RESERVE"))
    _ImGui_SetNextItemWidth(-1)
    If _ImGui_InputInt("##PickReserve",$PB_LockpickReserve) Then PB_SaveSettings()
    _ImGui_NextColumn()
    _ImGui_TextDisabled(PB_DisplayText("UNIT PRICE CAP"))
    _ImGui_SetNextItemWidth(-1)
    If _ImGui_InputInt("##PickCap",$PB_LockpickMaxPrice) Then PB_SaveSettings()
    _ImGui_Columns(1)
    _ImGui_TextDisabled(PB_DisplayText($PB_LockpickUseStorage ? "Reserve protects storage gold." : "Reserve protects character gold."))
    _ImGui_Text(PB_DisplayText("Estimated refill: " & _Max(0,$PB_LockpickTarget-$PB_Lockpicks)*$PB_LockpickUnitPrice & " gold"))
    If _ImGui_Button("Restock to target",210,28) Then
        If $PB_Running Then
            $PB_LockpickStatus="Stop the runner in Kaineng before manual restocking."
        Else
            $PB_LockpickRequest=True
        EndIf
    EndIf
    _ImGui_TextWrapped(PB_DisplayText($PB_LockpickStatus))
    _ImGui_EndChild()
EndFunc

Func PB_CollectionUI()
    _ImGui_BeginChild("CollectionPage",-1,535,False)
    _ImGui_TextColored(PB_DisplayText("THE PLAGUEBORN ARMORY"),$PB_Gold)
    _ImGui_SameLine()
    _ImGui_CheckBox("Show kept targets only",$PB_DraftOnly)
    _ImGui_SameLine()
    If _ImGui_Button("Restore Q9 draft",175,26) And Not $PB_Running And Not $PB_SellBusy Then PB_DraftApply()
    _ImGui_SameLine()
    _ImGui_TextDisabled(PB_DisplayText($PB_DraftMessage))
    Local $tabs[9]=["Shields","Staves","Swords","Axes","Maul / Hammer","Bows","Daggers","Scepters","Focus items"]
    If _ImGui_BeginTabBar("WeaponSections") Then
        For $kind=0 To 8
            If _ImGui_BeginTabItem($tabs[$kind]) Then
                PB_CollectionSection($kind)
                _ImGui_EndTabItem()
            EndIf
        Next
        _ImGui_EndTabBar()
    EndIf
    If _ImGui_CollapsingHeader("COLLECTION PRESETS") Then PB_PresetsUI()
    If _ImGui_CollapsingHeader("ADD A CUSTOM TARGET") Then
    _ImGui_BeginChild("TargetBuilder",-1,135,True)
    _ImGui_TextColored(PB_DisplayText("BUILD A TARGET COMBINATION"),$PB_Jade)
    _ImGui_Columns(5,"builder",False)
    _ImGui_SetNextItemWidth(-1)
    PB_Combo("Weapon",$PB_NewKind,$PB_Types)
    _ImGui_NextColumn()
    _ImGui_SetNextItemWidth(-1)
    _ImGui_InputInt("Requirement",$PB_NewReq)
    $PB_NewReq=_Max(0,_Min(13,$PB_NewReq))
    _ImGui_NextColumn()
    _ImGui_SetNextItemWidth(-1)
    PB_Combo2("Attribute",$PB_NewAttr,$PB_Attrs)
    _ImGui_NextColumn()
    _ImGui_SetNextItemWidth(-1)
    PB_Combo2("First stat",$PB_NewMod1,$PB_Mods)
    _ImGui_NextColumn()
    _ImGui_SetNextItemWidth(-1)
    PB_Combo2("Second stat",$PB_NewMod2,$PB_Mods)
    _ImGui_Columns(1)
    If _ImGui_Button("ADD COLLECTION TARGET",235,28) Then
        If PB_AddTarget($PB_NewKind,$PB_NewReq,$PB_NewAttr,$PB_NewMod1,$PB_NewMod2) Then PB_SaveCollection()
    EndIf
    _ImGui_SameLine()
    _ImGui_TextDisabled(PB_DisplayText("Keep preferences and owned progress are independent."))
    _ImGui_EndChild()
    EndIf
    _ImGui_EndChild()
EndFunc

Func PB_CollectionSection($kind)
    _ImGui_Columns(2,"ArmorySection" & $kind,False)
    _ImGui_SetColumnWidth(0,175)
    _ImGui_BeginChild("WeaponPortrait" & $kind,-1,410,False)
    Local $icons[9]=[0,2,1,20,21,3,22,23,24]
    _ImGui_Dummy(0,8)
    PB_Icon($icons[$kind],142)
    _ImGui_TextColored(PB_DisplayText(StringUpper($PB_Types[$kind])),$PB_Gold)
    Local $total=0,$owned=0
    For $i=0 To UBound($PB_Targets)-1
        If $PB_Targets[$i][0]<>$kind Or ($PB_DraftOnly And Not $PB_Targets[$i][5]) Then ContinueLoop
        $total+=1
        If $PB_Targets[$i][6] Then $owned+=1
    Next
    _ImGui_Text(PB_DisplayText($owned & " / " & $total & " owned"))
    _ImGui_ProgressBar($total ? $owned/$total : 0,-1,8,"")
    _ImGui_TextWrapped(PB_DisplayText("Keep selects a roll. Max also requires maximum base stats. Owned tracks progress."))
    _ImGui_EndChild()
    _ImGui_NextColumn()
    _ImGui_BeginChild("WeaponTargets" & $kind,-1,410,False)
    _ImGui_Columns(2,"ArmoryCards" & $kind,False)
    Local $visible=0
    For $i=0 To UBound($PB_Targets)-1
        If $PB_Targets[$i][0]<>$kind Or ($PB_DraftOnly And Not $PB_Targets[$i][5]) Then ContinueLoop
        $visible+=1
        _ImGui_BeginChild("target" & $i,-1,155,True)
        _ImGui_TextColored(PB_DisplayText($PB_Targets[$i][6] ? "COLLECTED" : "STILL HUNTING"),$PB_Targets[$i][6] ? $PB_Jade : $PB_Muted)
        _ImGui_TextColored(PB_DisplayText(PB_TargetTitle($i)),$PB_Gold)
        _ImGui_TextWrapped(PB_DisplayText(PB_TargetStats($i)))
        Local $keep=$PB_Targets[$i][5]<>0, $have=$PB_Targets[$i][6]<>0
        If _ImGui_CheckBox("Keep##" & $i,$keep) Then
            $PB_Targets[$i][5]=Number($keep)
            PB_SaveCollection()
        EndIf
        _ImGui_SameLine()
        If _ImGui_CheckBox("Owned##" & $i,$have) Then
            $PB_Targets[$i][6]=Number($have)
            PB_SaveCollection()
        EndIf
        _ImGui_SameLine()
        Local $max=$PB_Targets[$i][7]<>0
        If _ImGui_CheckBox("Max##" & $i,$max) Then
            $PB_Targets[$i][7]=Number($max)
            PB_SaveCollection()
        EndIf
        _ImGui_EndChild()
        _ImGui_NextColumn()
    Next
    _ImGui_Columns(1)
    If $visible=0 Then _ImGui_TextDisabled(PB_DisplayText("No targets visible. Turn off the kept-only filter to see all choices."))
    _ImGui_EndChild()
    _ImGui_Columns(1)
EndFunc

Func PB_RunesUI()
    _ImGui_BeginChild("RunesAndArmorPage",-1,535,False)
    _ImGui_BeginChild("RuneCollectionPanel",-1,315,True)
    _ImGui_TextColored(PB_DisplayText("RUNE COLLECTION"),$PB_Gold)
    _ImGui_SameLine(310)
    _ImGui_SetNextItemWidth(285)
    _ImGui_InputText("Find rune",$PB_RuneSearch)
    _ImGui_SameLine(810)
    If _ImGui_Button("Clear all rune choices",215,26) Then $PB_ClearRunesRequest=True
    Local $professions[11]=["General","Warrior","Ranger","Monk","Necromancer","Mesmer","Elementalist","Assassin","Ritualist","Paragon","Dervish"]
    Local $colors[11]=[0xFF76CAE8,0xFF78A5D4,0xFF7EB580,0xFFDBB58A,0xFF81B17C,0xFFBB8EBA,0xFF7779DF,0xFFB58EAC,0xFFBDBA7C,0xFF99CFDD,0xFFBEA47B]
    Local $ranks[3]=["Minor","Major","Superior"]
    If _ImGui_BeginTabBar("ProfessionTabs") Then
        For $prof=0 To 10
            If _ImGui_BeginTabItem($professions[$prof] & "##prof" & $prof) Then
                _ImGui_Columns(2,"ProfessionLayout" & $prof,False)
                _ImGui_SetColumnWidth(0,170)
                _ImGui_BeginChild("LargeProfessionArt" & $prof,-1,220,False)
                PB_Icon($prof=0 ? 6 : 7+$prof,128)
                _ImGui_SetWindowFontScale(1.18)
                _ImGui_TextColored(PB_DisplayText(StringUpper($professions[$prof])),$colors[$prof])
                _ImGui_SetWindowFontScale(1.08)
                Local $selectedCount=0
                For $r=0 To UBound($PB_Runes)-1
                    If PB_RuneBelongs($PB_Runes[$r][0],$professions[$prof]) And $PB_Runes[$r][2] Then $selectedCount+=1
                Next
                _ImGui_TextDisabled(PB_DisplayText($selectedCount & " rune choices selected"))
                _ImGui_EndChild()
                _ImGui_NextColumn()
                _ImGui_BeginChild("ProfessionRuneChoices" & $prof,-1,220,False)
                Local $columns=$prof=0 ? 2 : 3
                _ImGui_Columns($columns,"RuneRankColumns" & $prof,False)
                Local $rankTop=_ImGui_GetCursorPosY()
                For $rank=0 To $columns-1
                    _ImGui_SetCursorPosY($rankTop)
                    If $prof=0 Then
                        _ImGui_TextColored(PB_DisplayText($rank=0 ? "SHARED RUNES" : "VIGOR"),$colors[$prof])
                    Else
                        _ImGui_TextColored(PB_DisplayText(StringUpper($ranks[$rank])),$colors[$prof])
                    EndIf
                    _ImGui_Dummy(0,4)
                    For $i=0 To UBound($PB_Runes)-1
                        If Not PB_RuneBelongs($PB_Runes[$i][0],$professions[$prof]) Then ContinueLoop
                        If $PB_RuneSearch<>"" And Not StringInStr($PB_Runes[$i][0],$PB_RuneSearch) Then ContinueLoop
                        Local $display=StringTrimLeft($PB_Runes[$i][0],StringLen($professions[$prof])+1)
                        If $prof=0 Then
                            Local $isVigor=StringInStr($display,"Vigor")>0
                            If ($rank=0 And $isVigor) Or ($rank=1 And Not $isVigor) Then ContinueLoop
                        Else
                            If StringLeft($display,StringLen($ranks[$rank])+1)<>$ranks[$rank] & " " Then ContinueLoop
                            $display=StringTrimLeft($display,StringLen($ranks[$rank])+1)
                        EndIf
                        Local $keep=$PB_Runes[$i][2]<>0
                        If _ImGui_CheckBox($display & "##rune" & $i,$keep) Then
                            $PB_Runes[$i][2]=Number($keep)
                            IniWrite($PB_CONFIG,"Runes",$PB_Runes[$i][1],Number($keep))
                        EndIf
                    Next
                    _ImGui_NextColumn()
                Next
                _ImGui_Columns(1)
                _ImGui_EndChild()
                _ImGui_Columns(1)
                _ImGui_EndTabItem()
            EndIf
        Next
        _ImGui_EndTabBar()
    EndIf
    _ImGui_EndChild()
    _ImGui_Dummy(0,7)
    PB_RuneVaultUI()
    _ImGui_EndChild()
EndFunc

Func PB_RuneBelongs($name,$profession)
    Return StringLeft($name,StringLen($profession)+1)=$profession & " "
EndFunc

Func PB_RuneVaultUI()
    _ImGui_BeginChild("RuneVaultPanel",-1,185,True)
    PB_Icon(7,32)
    _ImGui_SameLine()
    _ImGui_TextColored(PB_DisplayText("RUNE VAULT"),$PB_Gold)
    _ImGui_SameLine(310)
    If _ImGui_CheckBox("Pick up armor & loose runes",$PB_Armor) Then PB_SaveSettings()
    _ImGui_SameLine(680)
    If _ImGui_CheckBox("Store newly looted rune armor in town",$PB_AutoRuneStorage) Then PB_SaveSettings()
    _ImGui_TextDisabled(PB_DisplayText("Selected rune armor is stored intact. Choose what to keep in the collection above."))
    If _ImGui_Button("Scan carried armor",180,28) Then $PB_ScanRequest=True
    _ImGui_SameLine()
    If UBound($PB_RuneArmor)>0 Then
        Local $selected=_Min(_Max(0,$PB_RuneArmorSelected),UBound($PB_RuneArmor)-1)
        $PB_RuneArmorSelected=$selected
        _ImGui_SetNextItemWidth(530)
        If _ImGui_BeginCombo("##RuneArmor",$PB_RuneArmor[$selected][3] & " / bag " & $PB_RuneArmor[$selected][1] & ", slot " & $PB_RuneArmor[$selected][2]) Then
            For $r=0 To UBound($PB_RuneArmor)-1
                If _ImGui_Selectable($PB_RuneArmor[$r][3] & " / bag " & $PB_RuneArmor[$r][1] & ", slot " & $PB_RuneArmor[$r][2],$r=$selected) Then $PB_RuneArmorSelected=$r
            Next
            _ImGui_EndCombo()
        EndIf
        _ImGui_SameLine()
        If _ImGui_Button("Store selected armor",190,28) Then
            If $PB_Running Then
                $PB_StorageStatus="Stop the runner in town before manual storage."
            ElseIf $PB_Transition Then
                $PB_StorageStatus="Wait for town loading to finish, then click Store again."
            Else
                $PB_StoreRequest=$PB_RuneArmor[$PB_RuneArmorSelected][0]
                $PB_StoreExpectedMods=$PB_RuneArmor[$PB_RuneArmorSelected][4]
                $PB_StorageStatus="Storage request queued for item " & $PB_StoreRequest
            EndIf
        EndIf
    Else
        _ImGui_TextDisabled(PB_DisplayText("No matching identified armor scanned."))
    EndIf
    _ImGui_TextWrapped(PB_DisplayText($PB_StorageStatus))
    _ImGui_TextColored(PB_DisplayText("Armor stored: " & $PB_StoredArmor & "   /   Rune items detected: " & $PB_RuneHits),$PB_Jade)
    _ImGui_EndChild()
EndFunc

Func PB_Combo($label, ByRef $value, ByRef $names)
    If _ImGui_BeginCombo($label,$names[$value]) Then
        For $i=0 To UBound($names)-1
            If _ImGui_Selectable($names[$i],$i=$value) Then $value=$i
        Next
        _ImGui_EndCombo()
    EndIf
EndFunc

Func PB_Combo2($label, ByRef $value, ByRef $names)
    If _ImGui_BeginCombo($label,$names[$value][0]) Then
        For $i=0 To UBound($names)-1
            If _ImGui_Selectable($names[$i][0],$i=$value) Then $value=$i
        Next
        _ImGui_EndCombo()
    EndIf
EndFunc

Func PB_WeaponIcon($kind)
    Local $icon=-1
    Switch $kind
        Case 0
            $icon=0
        Case 1
            $icon=2
        Case 2
            $icon=1
        Case 5
            $icon=3
    EndSwitch
    If $icon>=0 Then
        If $PB_Icons[$icon]<>0 Then
            PB_Icon($icon,42)
            Return
        EndIf
    EndIf
    ; Original vector badges drawn by ImGui: no external textures or game assets required.
    Local $pos=_ImGui_GetCursorScreenPos(), $x=$pos[0], $y=$pos[1]
    _ImDraw_SetDrawList(_ImGui_GetWindowDrawList())
    _ImDraw_AddRectFilled($x,$y,34,34,0xFF33452A,7)
    If $kind=0 Then
        _ImDraw_AddQuadFilled($x+9,$y+7,$x+25,$y+7,$x+23,$y+23,$x+17,$y+29,$PB_Gold)
        _ImDraw_AddLine($x+17,$y+10,$x+17,$y+23,0xFF33452A,2)
    ElseIf $kind=1 Or $kind=7 Or $kind=8 Then
        _ImDraw_AddLine($x+11,$y+27,$x+22,$y+9,$PB_Gold,3)
        _ImDraw_AddCircle($x+23,$y+8,5,$PB_Jade,12,2)
    Else
        _ImDraw_AddLine($x+10,$y+27,$x+25,$y+7,$PB_Gold,4)
        _ImDraw_AddLine($x+9,$y+18,$x+20,$y+26,$PB_Jade,3)
    EndIf
    _ImGui_Dummy(34,34)
EndFunc

Func PB_ProfessionBadge($label,$color)
    Local $pos=_ImGui_GetCursorScreenPos(), $x=$pos[0], $y=$pos[1]
    _ImDraw_SetDrawList(_ImGui_GetWindowDrawList())
    _ImDraw_AddCircleFilled($x+16,$y+16,15,0xFF303A29,24)
    _ImDraw_AddCircle($x+16,$y+16,14,$color,24,2)
    _ImDraw_AddText($label,0,15,$x+8,$y+7,$color)
    _ImGui_Dummy(34,34)
EndFunc

Func PB_TomesUI()
    _ImGui_BeginChild("TomeStorage",-1,535,False)
    _ImGui_TextColored(PB_DisplayText("TOME COLLECTION & STORAGE"),$PB_Gold)
    _ImGui_TextDisabled(PB_DisplayText("Exact profession and tome type matching. Existing stacks first."))
    _ImGui_Columns(2,"tomecards",False)
    _ImGui_BeginChild("RegularTomeCard",-1,180,True)
    PB_Icon(4,64)
    _ImGui_TextColored(PB_DisplayText("REGULAR PROFESSION TOMES"),$PB_Jade)
    If _ImGui_CheckBox("Pick up regular tomes",$PB_PickRegular) Then PB_SaveSettings()
    _ImGui_TextWrapped(PB_DisplayText("Collect normal profession tomes from chest drops."))
    _ImGui_EndChild()
    _ImGui_NextColumn()
    _ImGui_BeginChild("EliteTomeCard",-1,180,True)
    PB_Icon(5,64)
    _ImGui_TextColored(PB_DisplayText("ELITE PROFESSION TOMES"),$PB_Gold)
    If _ImGui_CheckBox("Pick up elite tomes",$PB_PickElite) Then PB_SaveSettings()
    _ImGui_TextWrapped(PB_DisplayText("Collect elite profession tomes from chest drops."))
    _ImGui_EndChild()
    _ImGui_Columns(1)
    _ImGui_Dummy(0,8)
    _ImGui_BeginChild("StackingOptions",-1,245,True)
    PB_Icon(7,48)
    _ImGui_SameLine()
    _ImGui_TextColored(PB_DisplayText("XUNLAI / MATCHING STACKS"),$PB_Gold)
    If _ImGui_CheckBox("Deposit newly collected tomes on return to town",$PB_StoreTomes) Then PB_SaveSettings()
    _ImGui_TextWrapped(PB_DisplayText("Manual deposit includes all carried tomes. Full or missing stacks stay in your bags."))
    If Not $PB_Running And Not $PB_TomeBusy And Not $PB_StoreTomesRequest Then
        If _ImGui_Button("Open and scan only",210,28) Then
            $PB_TomeScan=True
            $PB_StoreTomesRequest=True
        EndIf
        _ImGui_SameLine()
        If _ImGui_Button("Deposit carried tomes",225,28) Then
            $PB_TomeScan=False
            $PB_StoreTomesRequest=True
        EndIf
    EndIf
    _ImGui_TextWrapped(PB_DisplayText($PB_TomeStatus))
    _ImGui_EndChild()
    _ImGui_EndChild()
EndFunc

Func PB_EctoUI()
    _ImGui_BeginChild("EctoplasmPanel",-1,535,False)
    _ImGui_Columns(2,"ectocards",False)
    _ImGui_BeginChild("EctoArtwork",-1,210,True)
    PB_Icon(18,88)
    _ImGui_TextColored(PB_DisplayText("GLOB OF ECTOPLASM"),$PB_Gold)
    If _ImGui_CheckBox("Enable automatic ectoplasm buying",$PB_EctoEnabled) Then PB_SaveSettings()
    _ImGui_TextWrapped(PB_DisplayText("Converts storage platinum into ectoplasm through Kaineng's rare material trader."))
    _ImGui_EndChild()
    _ImGui_NextColumn()
    _ImGui_BeginChild("EctoOverview",-1,210,True)
    _ImGui_TextColored(PB_DisplayText("YOUR ECTOPLASM VAULT"),$PB_Jade)
    _ImGui_Separator()
    _ImGui_Text(PB_DisplayText("Storage balance (last checked): " & Round($PB_EctoStorageGold/1000,1) & " platinum"))
    _ImGui_Text(PB_DisplayText("Last live quote: " & ($PB_EctoPrice>0 ? $PB_EctoPrice & " gold" : "Not checked")))
    _ImGui_Text(PB_DisplayText("Confirmed purchased: " & $PB_EctoBought))
    _ImGui_Text(PB_DisplayText("Confirmed stored: " & $PB_EctoStored))
    _ImGui_Text(PB_DisplayText("Gold spent: " & $PB_EctoSpent))
    _ImGui_TextDisabled(PB_DisplayText("Purchases are checked one at a time."))
    _ImGui_EndChild()
    _ImGui_Columns(1)
    _ImGui_Dummy(0,8)
    _ImGui_BeginChild("EctoLimits",-1,275,True)
    _ImGui_TextColored(PB_DisplayText("BUYING LIMITS"),$PB_Gold)
    _ImGui_Columns(4,"ectolimits",False)
    _ImGui_TextDisabled(PB_DisplayText("STORAGE TRIGGER (PLATINUM)"))
    _ImGui_SetNextItemWidth(-1)
    If _ImGui_InputInt("##EctoThreshold",$PB_EctoThreshold) Then PB_SaveSettings()
    _ImGui_NextColumn()
    _ImGui_TextDisabled(PB_DisplayText("STORAGE RESERVE (PLATINUM)"))
    _ImGui_SetNextItemWidth(-1)
    If _ImGui_InputInt("##EctoReserve",$PB_EctoReserve) Then PB_SaveSettings()
    _ImGui_NextColumn()
    _ImGui_TextDisabled(PB_DisplayText("MAX PRICE (GOLD / ECTO)"))
    _ImGui_SetNextItemWidth(-1)
    If _ImGui_InputInt("##EctoMaxPrice",$PB_EctoMaxPrice) Then PB_SaveSettings()
    _ImGui_NextColumn()
    _ImGui_TextDisabled(PB_DisplayText("PURCHASE LIMIT PER VISIT"))
    _ImGui_SetNextItemWidth(-1)
    If _ImGui_InputInt("##EctoLimit",$PB_EctoLimit) Then PB_SaveSettings()
    _ImGui_Columns(1)
    _ImGui_TextWrapped(PB_DisplayText("Buying starts only above the threshold, preserves your reserve and original wallet balance, and stops at the price or visit limit. Purchased ectos fill matching storage stacks first."))
    If Not $PB_EctoBusy Then
        If _ImGui_Button("Check live quote",210,30) Then
            $PB_EctoQuoteRequest=True
            $PB_EctoStatus="Quote check requested. No purchase will be made."
        EndIf
        _ImGui_SameLine()
        If _ImGui_Button("Buy within these limits",250,30) Then
            $PB_EctoBuyRequest=True
            $PB_EctoStatus="Purchase visit requested; threshold and all limits still apply."
        EndIf
    Else
        If _ImGui_Button("Stop ectoplasm buying",250,30) Then
            $PB_EctoCancel=True
            $PB_EctoEnabled=False
            PB_SaveSettings()
        EndIf
    EndIf
    _ImGui_TextDisabled(PB_DisplayText("Manual controls require a stopped runner in Kaineng. Check quote first."))
    _ImGui_TextWrapped(PB_DisplayText($PB_EctoStatus))
    _ImGui_EndChild()
    _ImGui_EndChild()
EndFunc

; Native text functions interpret percent signs as formatting directives.
Func PB_DisplayText($text)
    Return StringReplace($text,"%","%%")
EndFunc

Func PB_Dashboard()
    If _ImGui_BeginTabBar("RunnerSections") Then
        If _ImGui_BeginTabItem("OVERVIEW") Then
            PB_DashboardCards()
            _ImGui_EndTabItem()
        EndIf
        If _ImGui_BeginTabItem("RECENT FINDS") Then
            PB_RecentFindsUI()
            _ImGui_EndTabItem()
        EndIf
        If _ImGui_BeginTabItem("SUPPLIES") Then
            PB_SuppliesUI()
            _ImGui_EndTabItem()
        EndIf
        If _ImGui_BeginTabItem("STORAGE RECORD") Then
            PB_StorageRecordUI()
            _ImGui_EndTabItem()
        EndIf
        If _ImGui_BeginTabItem("MERCHANT CLEANUP") Then
            PB_MerchantSalesUI()
            _ImGui_EndTabItem()
        EndIf
        _ImGui_EndTabBar()
    EndIf
EndFunc

Func PB_RecentFindsUI()
    _ImGui_BeginChild("RecentFindsPage",-1,500,False)
    _ImGui_TextColored(PB_DisplayText("RECENT FINDS  /  THIS SESSION"),$PB_Gold)
    _ImGui_TextDisabled(PB_DisplayText("Confirmed pickups. Weapon stats update after identification in town."))
    If UBound($PB_Finds)=0 Then _ImGui_TextWrapped(PB_DisplayText("Your next discoveries will appear here. Up to twelve recent drops are shown."))
    _ImGui_Columns(2,"RecentFindCards",False)
    Local $icons[11]=[0,2,1,20,21,3,22,23,24,4,5]
    For $f=UBound($PB_Finds)-1 To 0 Step -1
        _ImGui_BeginChild("FindCard" & $f,-1,185,True)
        Local $kind=$PB_Finds[$f][1],$icon=6
        If $kind>=0 And $kind<11 Then $icon=$icons[$kind]
        PB_Icon($icon,58)
        _ImGui_SameLine()
        _ImGui_BeginGroup()
        _ImGui_TextColored(PB_DisplayText($PB_Finds[$f][2]),$PB_Finds[$f][4] ? $PB_Jade : $PB_Gold)
        _ImGui_TextDisabled(PB_DisplayText($PB_Finds[$f][5]))
        _ImGui_TextColored(PB_DisplayText($PB_Finds[$f][4] ? "MATCHES YOUR KEEP CHOICES" : "RETAINED FOR REVIEW"),$PB_Finds[$f][4] ? $PB_Jade : $PB_Muted)
        _ImGui_EndGroup()
        _ImGui_TextWrapped(PB_DisplayText($PB_Finds[$f][3]))
        _ImGui_EndChild()
        _ImGui_NextColumn()
    Next
    _ImGui_Columns(1)
    _ImGui_EndChild()
EndFunc

Func PB_SuppliesUI()
    _ImGui_BeginChild("SupplyPage",-1,500,False)
    _ImGui_Columns(2,"SupplyPageCards",False)
    _ImGui_BeginChild("SupplyReadiness",-1,215,True)
    PB_Icon(7,54)
    _ImGui_TextColored(PB_DisplayText("EXPEDITION SUPPLIES"),$PB_Gold)
    _ImGui_Text(PB_DisplayText("Free bag slots: " & ($PB_FreeSlots<0 ? "Attach to check" : $PB_FreeSlots)))
    _ImGui_Text(PB_DisplayText("Lockpicks: " & $PB_Lockpicks))
    _ImGui_Text(PB_DisplayText("Identification uses: " & ($PB_IDUses>=1000000 ? "Infinite kit" : $PB_IDUses)))
    _ImGui_Text(PB_DisplayText("Character gold: " & $PB_Wallet & " / storage gold: " & $PB_StorageGold))
    _ImGui_EndChild()
    _ImGui_NextColumn()
    _ImGui_BeginChild("SupplyReadinessStatus",-1,215,True)
    _ImGui_TextColored(PB_DisplayText("RUNNER STATUS"),$PB_Jade)
    _ImGui_TextWrapped(PB_DisplayText($PB_Status))
    If $PB_FinishRun Then _ImGui_TextWrapped(PB_DisplayText("Finishing this expedition, returning to town and completing cleanup before stopping."))
    If $PB_FreeSlots>=0 And $PB_FreeSlots<3 Then _ImGui_TextColored(PB_DisplayText("Bag space low - runner needs three free slots."),$PB_Red)
    If $PB_Lockpicks<1 Then _ImGui_TextWrapped(PB_DisplayText("No lockpicks. Enable automatic restocking or restock manually."))
    If $PB_IDUses<1 And $PB_Identify Then _ImGui_TextWrapped(PB_DisplayText("No identification uses detected. Loot can remain unidentified until you restock."))
    _ImGui_EndChild()
    _ImGui_Columns(1)
    _ImGui_Dummy(0,8)
    _ImGui_BeginChild("IdentificationSupplyCard",-1,285,True)
    PB_Icon(6,48)
    _ImGui_SameLine()
    _ImGui_TextColored(PB_DisplayText("IDENTIFICATION KIT SUPPLIES"),$PB_Gold)
    If _ImGui_CheckBox("Automatically buy superior identification kits in Kaineng",$PB_IDAuto) Then PB_SaveSettings()
    If _ImGui_CheckBox("Fund ID kits from storage",$PB_IDUseStorage) Then PB_SaveSettings()
    _ImGui_Columns(4,"IdentificationLimits",False)
    _ImGui_TextDisabled(PB_DisplayText("BUY BELOW USES"))
    _ImGui_SetNextItemWidth(-1)
    If _ImGui_InputInt("##IDBelow",$PB_IDBelow) Then PB_SaveSettings()
    _ImGui_NextColumn()
    _ImGui_TextDisabled(PB_DisplayText("RESTOCK TO USES"))
    _ImGui_SetNextItemWidth(-1)
    If _ImGui_InputInt("##IDTarget",$PB_IDTarget) Then PB_SaveSettings()
    _ImGui_NextColumn()
    _ImGui_TextDisabled(PB_DisplayText($PB_IDUseStorage ? "STORAGE GOLD RESERVE" : "CHARACTER GOLD RESERVE"))
    _ImGui_SetNextItemWidth(-1)
    If _ImGui_InputInt("##IDReserve",$PB_IDReserve) Then PB_SaveSettings()
    _ImGui_NextColumn()
    _ImGui_TextDisabled(PB_DisplayText("MAX GOLD PER KIT"))
    _ImGui_SetNextItemWidth(-1)
    If _ImGui_InputInt("##IDCap",$PB_IDCap) Then PB_SaveSettings()
    _ImGui_Columns(1)
    _ImGui_TextDisabled(PB_DisplayText("Whole superior kits, at most two per visit. Storage funding preserves your original wallet."))
    If _ImGui_Button("Restock identification kits",280,28) Then
        If $PB_Running Then
            $PB_IDStatus="Stop in Kaineng before manual kit restocking."
        Else
            $PB_IDRequest=True
        EndIf
    EndIf
    _ImGui_TextWrapped(PB_DisplayText($PB_IDStatus))
    _ImGui_EndChild()
    _ImGui_EndChild()
EndFunc

Func PB_StorageRecordUI()
    _ImGui_BeginChild("StorageRecordPage",-1,500,False)
    PB_Icon(7,60)
    _ImGui_SameLine()
    _ImGui_TextColored(PB_DisplayText("CONFIRMED STORED  /  THIS SESSION"),$PB_Gold)
    _ImGui_Columns(3,"StorageTotals",False)
    _ImGui_Text(PB_DisplayText("Rune armor: " & $PB_StoredArmor))
    _ImGui_NextColumn()
    _ImGui_Text(PB_DisplayText("Regular tomes: " & $PB_RegularStored))
    _ImGui_Text(PB_DisplayText("Elite tomes: " & $PB_EliteStored))
    _ImGui_NextColumn()
    _ImGui_Text(PB_DisplayText("Ectoplasm: " & $PB_EctoStored))
    _ImGui_Columns(1)
    _ImGui_Dummy(0,10)
    _ImGui_TextColored(PB_DisplayText("RUNE ARMOR BY PROFESSION"),$PB_Jade)
    Local $prof[11]=["General / shared","Warrior","Ranger","Monk","Necromancer","Mesmer","Elementalist","Assassin","Ritualist","Paragon","Dervish"]
    _ImGui_Columns(3,"ProfessionStoredCards",False)
    For $p=0 To 10
        _ImGui_BeginChild("StoredProf" & $p,-1,88,True)
        PB_Icon($p=0 ? 6 : 7+$p,44)
        _ImGui_SameLine()
        _ImGui_Text(PB_DisplayText($prof[$p] & " / " & $PB_ProfStored[$p]))
        _ImGui_EndChild()
        _ImGui_NextColumn()
    Next
    _ImGui_Columns(1)
    _ImGui_TextDisabled(PB_DisplayText("These are confirmed transfers this session, not a scan of your entire storage."))
    _ImGui_EndChild()
EndFunc

Func PB_PresetsUI()
    _ImGui_TextColored(PB_DisplayText("COLLECTION PRESETS"),$PB_Gold)
    If _ImGui_CheckBox("Enable special purple shield hunt",$PB_PurpleHunt) Then PB_SaveSettings()
    _ImGui_TextWrapped(PB_DisplayText("Enable Keep on the purple Q9 -2 wE / +9 vs Demons target to hunt it. Other purple weapons are skipped; armor uses its own pickup option."))
    If _ImGui_Button("Q8 hunting",150,28) Then PB_ApplyPreset(0)
    _ImGui_SameLine()
    If _ImGui_Button("Perfect Q9",150,28) Then PB_ApplyPreset(1)
    _ImGui_SetNextItemWidth(260)
    _ImGui_InputText("Preset name",$PB_PresetName)
    _ImGui_SameLine()
    If _ImGui_Button("Save choices",150,28) Then PB_SavePreset()
    _ImGui_SameLine()
    If _ImGui_Button("Load choices",150,28) Then PB_ApplyPreset(2)
    Static $sections, $comboOpen=False
    If _ImGui_BeginCombo("Saved presets",$PB_PresetName) Then
        If Not $comboOpen Then $sections=IniReadSectionNames($PB_CONFIG)
        $comboOpen=True
        If IsArray($sections) Then
            For $p=1 To $sections[0]
                If StringLeft($sections[$p],7)<>"Preset_" Then ContinueLoop
                Local $name=StringTrimLeft($sections[$p],7)
                If _ImGui_Selectable($name,$name=$PB_PresetName) Then $PB_PresetName=$name
            Next
        EndIf
        _ImGui_EndCombo()
    Else
        $comboOpen=False
    EndIf
    _ImGui_TextWrapped(PB_DisplayText($PB_PresetStatus))
EndFunc

Func PB_MerchantSalesUI()
    _ImGui_BeginChild("MerchantCleanupPage",-1,500,False)
    PB_Icon(7,58)
    _ImGui_SameLine()
    _ImGui_TextColored(PB_DisplayText("MERCHANT CLEANUP / RUNNER LOOT ONLY"),$PB_Gold)
    If _ImGui_CheckBox("Sell identified runner loot after each run",$PB_SellEnabled) Then PB_SaveSettings()
    _ImGui_TextWrapped(PB_DisplayText("Selected weapons and runes, unidentified items, customized/equipped gear and supplies stay protected. Only verified runner loot in bags 1-4 is eligible."))
    _ImGui_TextColored(PB_DisplayText("Confirmed sold: " & $PB_SoldItems & " / gold earned: " & $PB_SaleGold),$PB_Jade)
    If _ImGui_Button("Review carried gear",230,30) Then
        If Not $PB_Running Then
            $PB_SellReviewRequest=True
        Else
            $PB_SellStatus="Stop in town to review the backlog."
        EndIf
    EndIf
    _ImGui_SameLine()
    If _ImGui_Button("Sell eligible runner loot",270,30) Then
        If Not $PB_Running Then
            $PB_SellRequest=True
        Else
            $PB_SellStatus="Stop in town before manual merchant cleanup."
        EndIf
    EndIf
    _ImGui_TextWrapped(PB_DisplayText($PB_SellStatus))
    _ImGui_Dummy(0,8)
    _ImGui_BeginChild("BacklogReviewCard",-1,245,True)
    _ImGui_TextColored(PB_DisplayText("EXISTING BACKLOG REVIEW"),$PB_Gold)
    _ImGui_TextWrapped(PB_DisplayText("Items from earlier versions have no verified loot record. Select one you recognize as runner loot, then mark it below. This makes it eligible for the next merchant cleanup if it has no Keep match."))
    If UBound($PB_SaleReview)>0 Then
        $PB_SaleChoice=_Min(_Max(0,$PB_SaleChoice),UBound($PB_SaleReview)-1)
        Local $row=$PB_SaleChoice
        _ImGui_SetNextItemWidth(-1)
        If _ImGui_BeginCombo("##SaleGear",$PB_SaleReview[$row][4] & " / bag " & $PB_SaleReview[$row][0] & " slot " & $PB_SaleReview[$row][1]) Then
            For $g=0 To UBound($PB_SaleReview)-1
                If _ImGui_Selectable($PB_SaleReview[$g][4] & " / bag " & $PB_SaleReview[$g][0] & " slot " & $PB_SaleReview[$g][1],$g=$row) Then $PB_SaleChoice=$g
            Next
            _ImGui_EndCombo()
        EndIf
        _ImGui_TextWrapped(PB_DisplayText($PB_SaleReview[$PB_SaleChoice][5]))
        If _ImGui_Button("Mark selected item as runner loot",350,30) Then
            If Not $PB_Running Then $PB_SellAdopt=$PB_SaleChoice
        EndIf
    Else
        _ImGui_TextDisabled(PB_DisplayText("Stop in Kaineng and click Review carried gear."))
    EndIf
    _ImGui_EndChild()
    _ImGui_EndChild()
EndFunc
