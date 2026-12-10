#Requires AutoHotkey v2.0
#Include "hotkeyplus.ahk"

; ==============================================================================
; HotkeyPlus Demo & Live Comparison Interface
; ==============================================================================

MyGui := Gui("+Resize +MinSize560x480", "HotkeyPlus vs Standard Hotkey - Feature Test & Comparison")
MyGui.SetFont("s10", "Segoe UI")

; Header and Description
titleTxt := MyGui.Add("Text", "w520 Center r1.2 c0055AA", "AutoHotkey v2 HotkeyPlus Control - Feature Test && Comparison")
titleTxt.SetFont("bold s11")
MyGui.Add("Text", "w520 0x10 y+10") ; Separator line

; ------------------------------------------------------------------------------
; SECTION 1: Standard Hotkey Control (msctls_hotkey32)
; ------------------------------------------------------------------------------
MyGui.Add("GroupBox", "w520 r4 Section", "1. Standard AHK v2 Hotkey Control (Restricted)")
MyGui.Add("Text", "xs+15 ys+25", "Standard Box:")
MyGui.Add("Hotkey", "x+10 yp-3 w200", "^!t")
MyGui.Add("Text", "xs+10 y+5 w500 c990000", "⚠ Known Issues:`nEscape, Pause, PrintScreen, Tab, Enter, Space, Backspace, Delete, AppsKey, and Win keys do not work!")

; ------------------------------------------------------------------------------
; SECTION 2: Enhanced HotkeyPlus Control
; ------------------------------------------------------------------------------
MyGui.Add("GroupBox", "xs w520 r4 Section y+20", "2. Enhanced HotkeyPlus Control (All Keys & Win Key Support)")
MyGui.Add("Text", "xs+15 ys+25", "HotkeyPlus Box:")

; Add HotkeyPlus control
hk := MyGui.AddHotkeyPlus("x+10 yp-3 w240 vSelectedHotkey", "^!Escape")
resetBtn := MyGui.Add("Button", "x+5 h25", "Reset")
resetBtn.OnEvent("Click", (*) => hk.Reset())

; Information text
statusTxt := MyGui.Add("Text", "xs+15 y+12 w490 c007700", "Current Value: " . hk.Value . " (" . hk.Text . ")")
statusTxt.SetFont("bold")
MyGui.Add("Text", "xs+15 y+5 c555555", "Tip: Click the box and press any key combo (Esc, Pause, PrintScreen, Win+Key, etc.).`nTo clear, click the [✕] button or right-click.")

; ------------------------------------------------------------------------------
; SECTION 3: Quick Preset Tests
; ------------------------------------------------------------------------------
MyGui.Add("GroupBox", "xs w520 r3 Section y+20", "3. Quick Preset Tests (Click to Assign to HotkeyPlus)")
btn1 := MyGui.Add("Button", "xs+15 ys+25 w110", "Set Escape")
btn2 := MyGui.Add("Button", "x+10 yp w110", "Set Pause")
btn3 := MyGui.Add("Button", "x+10 yp w110", "Set PrintScreen")
btn4 := MyGui.Add("Button", "x+10 yp w110", "Set Shift+Tab")

btn5 := MyGui.Add("Button", "xs+15 y+8 w110", "Set Win + Z")
btn6 := MyGui.Add("Button", "x+10 yp w110", "Set Ctrl+Enter")
btn7 := MyGui.Add("Button", "x+10 yp w110", "Set Alt+Space")
btn8 := MyGui.Add("Button", "x+10 yp w110", "Set Backspace")

btn1.OnEvent("Click", (*) => hk.Value := "Escape")
btn2.OnEvent("Click", (*) => hk.Value := "Pause")
btn3.OnEvent("Click", (*) => hk.Value := "PrintScreen")
btn4.OnEvent("Click", (*) => hk.Value := "+Tab")
btn5.OnEvent("Click", (*) => hk.Value := "#z")
btn6.OnEvent("Click", (*) => hk.Value := "^Enter")
btn7.OnEvent("Click", (*) => hk.Value := "!Space")
btn8.OnEvent("Click", (*) => hk.Value := "Backspace")

; ------------------------------------------------------------------------------
; SECTION 4: Live Hotkey Activation & System Test
; ------------------------------------------------------------------------------
MyGui.Add("GroupBox", "xs w520 r2 Section y+20", "4. Live Hotkey Activation & System Test")

activeHotkey := ""
activateBtn := MyGui.Add("Button", "xs+15 ys+25 w200 +Default", "Register Hotkey (Activate)")
testStatus := MyGui.Add("Text", "x+15 yp+4 w270 r2 c888888", "Hotkey is not registered yet.")

activateBtn.OnEvent("Click", (*) => ToggleActiveHotkey())

ToggleActiveHotkey() {
	global activeHotkey
	if (activeHotkey != "") {
		try Hotkey(activeHotkey, "Off")
		activeHotkey := ""
	}

	val := hk.Value
	if (val == "") {
		testStatus.Text := "Hotkey is empty! Please select a hotkey first."
		testStatus.Opt("cCC0000")
		testStatus.SetFont("norm")
		return
	}

	try {
		Hotkey(val, OnHotkeyPressed, "On")
		activeHotkey := val
		testStatus.Text := "Active! Press " . hk.Text . " on your keyboard."
		testStatus.Opt("c008800")
		testStatus.SetFont("bold")
	} catch as err {
		testStatus.Text := "Error: Could not register hotkey (" . err.Message . ")"
		testStatus.Opt("cCC0000")
		testStatus.SetFont("norm")
	}
}

OnHotkeyPressed(thisHotkey) {
	ToolTip("Congratulations! Hotkey triggered: " . thisHotkey . "`n(" . hk.Text . ")")
	SetTimer(() => ToolTip(), -2500)
}

; Listen to HotkeyPlus Change Event
hk.OnEvent("Change", (ctrl, newVal) => (
	statusTxt.Text := "Current Value: " . newVal . " (" . ctrl.Text . ")"
))

MyGui.OnEvent("Close", (*) => CleanUpAndExit())

CleanUpAndExit() {
	global activeHotkey
	if (activeHotkey != "") {
		try Hotkey(activeHotkey, "Off")
	}
	ExitApp()
}

MyGui.Show()