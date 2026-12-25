#include-once
Global $PB_IconFiles[25]=["plagueborn_shield.png","plagueborn_sword.png","plagueborn_staff.png","plagueborn_bow.png","tome_regular.png","tome_elite.png","rune.png","storage.png","profession_warrior.png","profession_ranger.png","profession_monk.png","profession_necromancer.png","profession_mesmer.png","profession_elementalist.png","profession_assassin.png","profession_ritualist.png","profession_paragon.png","profession_dervish.png","ectoplasm.png","lockpicks.png","plagueborn_axe.png","plagueborn_hammer.png","plagueborn_daggers.png","plagueborn_wand.png","plagueborn_focus.png"]
Global $PB_Icons[25]
Func PB_LoadIcons()
    For $i=0 To UBound($PB_Icons)-1
        Local $path=@ScriptDir & "\Assets\" & $PB_IconFiles[$i]
        If FileExists($path) Then $PB_Icons[$i]=_ImGui_ImageFromFile($path)
    Next
EndFunc
Func PB_Icon($index,$size=44)
    If $index<0 Or $index>=UBound($PB_Icons) Then Return
    Local $start=_ImGui_GetCursorPos(),$texture=$PB_Icons[$index]
    If $texture Then
        Local $dimensions=_ImGui_ImageGetSize($texture)
        If IsArray($dimensions) And $dimensions[0]>0 And $dimensions[1]>0 Then
            Local $inner=$size*0.86,$scale=_Min($inner/$dimensions[0],$inner/$dimensions[1])
            Local $w=$dimensions[0]*$scale,$h=$dimensions[1]*$scale
            _ImGui_SetCursorPos($start[0]+($size-$w)/2,$start[1]+($size-$h)/2)
            _ImGui_Image($texture,$w,$h,0,0,1,1)
        EndIf
    EndIf
    _ImGui_SetCursorPos($start[0],$start[1])
    _ImGui_Dummy($size,$size)
EndFunc
