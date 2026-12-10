#Requires AutoHotkey v2.0
/*
==============================================================================
CommonDialog.ahk
Windows Standard Common Dialog Wrappers for AutoHotkey v2
==============================================================================
Description: Clean, robust, 32-bit & 64-bit compatible AutoHotkey v2 wrappers
for Windows Common Dialogs:
	- FontDialog      (ChooseFontW)
	- ColorDialog     (ChooseColorW)
	- IconDialog      (PickIconDlg)
	- PrintDialog     (PrintDlgW)
	- PageSetupDialog (PageSetupDlgW)
==============================================================================
Author:      Mesut Akcan
Version:     1.0.0 (2026.09.14)
Repository:  https://github.com/mesutakcan/CommonDialog-ahk
==============================================================================
*/

; Windows standard ChooseFontW dialog wrapper
class FontDialog {
	static LastError := 0 ; CommDlgExtendedError code from the last failed Choose() call

	; Opens the font picker dialog.
	; Parameters (all ByRef except hwndOwner and effects):
	; hwndOwner: owner window handle (0 = no owner)
	; fontName: [in/out] face name
	; fontSize: [in/out] point size
	; bold: [in/out] bool
	; italic: [in/out] bool
	; underline: [in/out] bool
	; strikeout: [in/out] bool
	; color: [in/out] RGB hex string, e.g. "FF0000" (also accepts "0xFF0000" or "#FF0000")
	; charSet: [in/out] lfCharSet byte (e.g. 162 = Turkish, 1 = Default)
	; effects: show color/underline/strikeout options in the dialog
	; Returns true if OK was clicked, false if cancelled or failed.

	static Choose(hwndOwner, &fontName, &fontSize, &bold, &italic, &underline, &strikeout, &color, &charSet := 1, effects := true) {
		FontDialog.LastError := 0
		static LOGFONT_SIZE := 92
		static CF_SIZE_32 := 64
		static CF_SIZE_64 := 104
		CF_SIZE := A_PtrSize = 8 ? CF_SIZE_64 : CF_SIZE_32

		LF := Buffer(LOGFONT_SIZE, 0) ; LOGFONTW struct
		CF := Buffer(CF_SIZE, 0)      ; CHOOSEFONTW struct

		; Pre-fill LOGFONT so the dialog opens with the current font
		if (fontSize > 0)
			NumPut("Int", -Round(fontSize * A_ScreenDPI / 72), LF, 0) ; lfHeight
		NumPut("Int", bold ? 700 : 400, LF, 16) ; lfWeight
		NumPut("UChar", italic ? 1 : 0, LF, 20) ; lfItalic
		NumPut("UChar", underline ? 1 : 0, LF, 21) ; lfUnderline
		NumPut("UChar", strikeout ? 1 : 0, LF, 22) ; lfStrikeOut
		NumPut("UChar", charSet, LF, 23) ; lfCharSet
		if (fontName != "")
			StrPut(fontName, LF.Ptr + 28, 32, "UTF-16") ; lfFaceName (max 32 WCHAR)

		NumPut("UInt", CF_SIZE, CF, 0) ; lStructSize
		NumPut("Ptr", hwndOwner, CF, A_PtrSize) ; hwndOwner
		NumPut("Ptr", LF.Ptr, CF, A_PtrSize * 3) ; lpLogFont
		; CF_SCREENFONTS | CF_INITTOLOGFONTSTRUCT | CF_EFFECTS
		flags := 0x41 | (effects ? 0x100 : 0)
		NumPut("UInt", flags, CF, A_PtrSize * 4 + 4) ; Flags

		; Parse color flexibly: accept "FF0000", "#FF0000", "0xFF0000", or integer
		initColorBGR := 0
		if (color != "") {
			cleanColor := RegExReplace(String(color), "i)^(#|0x)", "")
			if (cleanColor != "") {
				try {
					initColorBGR := ColorDialog._SwapRB(Integer("0x" cleanColor))
				}
			}
		}
		NumPut("UInt", initColorBGR, CF, A_PtrSize * 4 + 8) ; rgbColors (COLORREF)

		if !DllCall("comdlg32\ChooseFontW", "Ptr", CF.Ptr) {
			FontDialog.LastError := DllCall("comdlg32\CommDlgExtendedError", "UInt")
			return false
		}

		; iPointSize (tenths of a point) gives the most reliable size
		iPointSize := NumGet(CF, A_PtrSize * 4, "Int")
		if (iPointSize > 0)
			fontSize := Max(6, Min(200, Round(iPointSize / 10)))
		else {
			h := NumGet(LF, 0, "Int")
			fontSize := Max(6, Min(200, Abs(Round(h * 72 / A_ScreenDPI))))
		}

		fontName := StrGet(LF.Ptr + 28, 32, "UTF-16")
		bold := (NumGet(LF, 16, "Int") >= 700)
		italic := (NumGet(LF, 20, "UChar") != 0)
		underline := (NumGet(LF, 21, "UChar") != 0)
		strikeout := (NumGet(LF, 22, "UChar") != 0)
		charSet := NumGet(LF, 23, "UChar")

		colorBGR := NumGet(CF, A_PtrSize * 4 + 8, "UInt")
		colorRGB := ColorDialog._SwapRB(colorBGR)
		color := Format("{:06X}", colorRGB)

		return true
	}
}

; Windows standard ChooseColorW dialog wrapper
class ColorDialog {
	static LastError := 0 ; CommDlgExtendedError code from the last failed Choose() call

	; Opens the color picker dialog.
	; Parameters:
	; initColor: initial RGB color (integer 0xRRGGBB, or string "RRGGBB", "#RRGGBB", "0xRRGGBB")
	; hwndOwner: owner window handle (0 = no owner)
	; custColors: [in/out] array of up to 16 custom RGB colors (persisted by caller)
	; fullOpen: true = show full panel with custom color area
	; Returns selected RGB color (0xRRGGBB), or -1 if cancelled.

	static Choose(initColor := 0, hwndOwner := 0, &custColors := "", fullOpen := true) {
		ColorDialog.LastError := 0
		static p := A_PtrSize
		flags := fullOpen ? 0x3 : 0x1 ; CC_RGBINIT | CC_FULLOPEN

		; Parse initColor if string passed
		if (Type(initColor) = "String") {
			cleanInit := RegExReplace(initColor, "i)^(#|0x)", "")
			initColor := (cleanInit != "") ? Integer("0x" cleanInit) : 0
		}

		if (!IsObject(custColors))
			custColors := []

		; Prepare 16 custom colors buffer without mutating the caller's array prematurely
		CUSTOM := Buffer(16 * 4, 0)
		loop 16 {
			val := (A_Index <= custColors.Length) ? custColors[A_Index] : 0
			if (Type(val) = "String") {
				cleanVal := RegExReplace(val, "i)^(#|0x)", "")
				val := (cleanVal != "") ? Integer("0x" cleanVal) : 0
			}
			NumPut("UInt", ColorDialog._SwapRB(val), CUSTOM, (A_Index - 1) * 4)
		}

		CC := Buffer((p = 4) ? 36 : 72, 0)
		NumPut("UInt", CC.Size, CC, 0) ; lStructSize
		NumPut("UPtr", hwndOwner, CC, p) ; hwndOwner
		NumPut("UInt", ColorDialog._SwapRB(initColor), CC, 3 * p) ; rgbResult
		NumPut("UPtr", CUSTOM.Ptr, CC, 4 * p) ; lpCustColors
		NumPut("UInt", flags, CC, 5 * p) ; Flags

		if !DllCall("comdlg32\ChooseColorW", "UPtr", CC.Ptr, "UInt") {
			ColorDialog.LastError := DllCall("comdlg32\CommDlgExtendedError", "UInt")
			return -1
		}

		custColors := []
		loop 16
			custColors.Push(ColorDialog._SwapRB(NumGet(CUSTOM, (A_Index - 1) * 4, "UInt")))

		return ColorDialog._SwapRB(NumGet(CC, 3 * p, "UInt"))
	}

	; Swap R and B channels: RGB <-> BGR (Windows COLORREF uses BGR)
	static _SwapRB(c) {
		return ((c & 0xFF) << 16) | (c & 0xFF00) | ((c >> 16) & 0xFF)
	}
}

; Windows standard icon picker dialog wrapper (Shell32 PickIconDlg)
class IconDialog {
	; Opens the icon picker dialog.
	; Parameters (both ByRef):
	; iconFile: [in/out] path to a file containing icons (e.g. shell32.dll, an .exe, or .ico)
	; iconIndex: [in/out] 1-based icon index within iconFile
	; hwndOwner: owner window handle (0 = no owner)
	; Returns true if OK was clicked (iconFile/iconIndex updated to the selection),
	; false if cancelled or the call failed.

	static Choose(&iconFile, &iconIndex, hwndOwner := 0) {
		static PATH_CCH := 1025

		buf := Buffer(PATH_CCH * 2, 0)
		if (iconFile != "")
			StrPut(iconFile, buf, "UTF-16")

		; PickIconDlg uses a 0-based index in/out
		zeroIndex := (iconIndex > 0) ? iconIndex - 1 : 0
		idxBuf := Buffer(4, 0)
		NumPut("Int", zeroIndex, idxBuf, 0)

		result := DllCall("Shell32.dll\PickIconDlg"
			, "Ptr", hwndOwner
			, "Ptr", buf.Ptr
			, "UInt", PATH_CCH
			, "Ptr", idxBuf.Ptr)

		if (!result)
			return false

		iconFile := StrGet(buf, "UTF-16")
		iconIndex := NumGet(idxBuf, 0, "Int") + 1
		return true
	}
}

; Windows standard Print dialog wrapper (comdlg32 PrintDlgW)
class PrintDialog {
	static LastError := 0 ; CommDlgExtendedError code from the last failed Choose() call

	; Opens the print dialog.
	; Parameters:
	; hwndOwner: owner window handle (0 = no owner)
	; fromPage/toPage: [in/out] page range (used when the user selects "Pages")
	; minPage/maxPage: [in] allowed range shown/enforced by the dialog
	; copies: [in/out] number of copies
	; collate: [in/out] bool, "Collate" checkbox
	; Returns an object {hDC, hDevMode, hDevNames, fromPage, toPage, copies,
	; collate, printSelection} on OK, or false if cancelled.
	; The caller owns hDC/hDevMode/hDevNames and must free them once done
	; (DeleteDC for hDC; GlobalFree for hDevMode/hDevNames).

	static Choose(hwndOwner := 0, fromPage := 1, toPage := 1, minPage := 1, maxPage := 9999, copies := 1, collate := true) {
		PrintDialog.LastError := 0
		p := A_PtrSize
		PD_SIZE := p = 8 ? 120 : 68 ; PRINTDLGW size on x64 / x86

		; PD_RETURNDC (0x100) | (collate ? PD_COLLATE (0x10) : 0)
		flags := 0x100 | (collate ? 0x10 : 0)

		PD := Buffer(PD_SIZE, 0)
		NumPut("UInt", PD_SIZE, PD, 0)             ; lStructSize
		NumPut("UPtr", hwndOwner, PD, p)           ; hwndOwner
		NumPut("UInt", flags, PD, 5 * p)           ; Flags
		NumPut("UShort", fromPage, PD, 5 * p + 4)  ; nFromPage
		NumPut("UShort", toPage, PD, 5 * p + 6)    ; nToPage
		NumPut("UShort", minPage, PD, 5 * p + 8)   ; nMinPage
		NumPut("UShort", maxPage, PD, 5 * p + 10)  ; nMaxPage
		NumPut("UShort", copies, PD, 5 * p + 12)   ; nCopies

		if !DllCall("comdlg32\PrintDlgW", "Ptr", PD.Ptr) {
			PrintDialog.LastError := DllCall("comdlg32\CommDlgExtendedError", "UInt")
			return false
		}

		outFlags := NumGet(PD, 5 * p, "UInt")

		result := {}
		result.hDevMode := NumGet(PD, 2 * p, "UPtr")
		result.hDevNames := NumGet(PD, 3 * p, "UPtr")
		result.hDC := NumGet(PD, 4 * p, "UPtr")
		result.fromPage := NumGet(PD, 5 * p + 4, "UShort")
		result.toPage := NumGet(PD, 5 * p + 6, "UShort")
		result.copies := NumGet(PD, 5 * p + 12, "UShort")
		result.collate := (outFlags & 0x10) != 0  ; PD_COLLATE
		result.printSelection := (outFlags & 0x1) != 0   ; PD_SELECTION
		return result
	}
}

; Windows standard Page Setup dialog wrapper (comdlg32 PageSetupDlgW)
class PageSetupDialog {
	static LastError := 0 ; CommDlgExtendedError code from the last failed Choose() call

	; Opens the page setup dialog.
	; Parameters:
	; hwndOwner: owner window handle (0 = no owner)
	; margins: [in] object {left, top, right, bottom} in selected unit
	;   (e.g. unit="mm": hundredths of a mm -> 2000 = 20mm;
	;         unit="in": thousandths of an inch -> 1000 = 1 inch).
	;   Pass "" to let the dialog use its defaults.
	; unit: "mm" (hundredths of mm, default), "in" (thousandths of inch), or "default" (system locale)
	; Returns an object {paperWidth, paperHeight, marginLeft, marginTop,
	; marginRight, marginBottom, unit, hDevMode, hDevNames} on OK, or false if cancelled.
	; The caller owns hDevMode/hDevNames and must GlobalFree them once done.

	static Choose(hwndOwner := 0, margins := "", unit := "mm") {
		PageSetupDialog.LastError := 0
		p := A_PtrSize
		PSD_SIZE := p = 8 ? 128 : 84 ; PAGESETUPDLGW size on x64 / x86

		; PSD_INTHOUSANDTHSOFINCHES (0x4)
		; PSD_INHUNDREDTHSOFMILLIMETERS (0x8)
		; PSD_MARGINS (0x2)
		flags := 0
		normUnit := StrLower(unit)
		if (normUnit = "mm" || normUnit = "millimeter")
			flags |= 0x8 ; PSD_INHUNDREDTHSOFMILLIMETERS
		else if (normUnit = "in" || normUnit = "inch")
			flags |= 0x4 ; PSD_INTHOUSANDTHSOFINCHES
		; else "default" -> leave unit selection to Windows (system locale)

		hasCustomMargins := IsObject(margins)
		if hasCustomMargins
			flags |= 0x2 ; PSD_MARGINS

		flagsOffset := 4 * p
		paperOffset := flagsOffset + 4
		minMarginOffset := paperOffset + 8
		marginOffset := minMarginOffset + 16

		PSD := Buffer(PSD_SIZE, 0)
		NumPut("UInt", PSD_SIZE, PSD, 0)        ; lStructSize
		NumPut("UPtr", hwndOwner, PSD, p)       ; hwndOwner
		NumPut("UInt", flags, PSD, flagsOffset) ; Flags

		if hasCustomMargins {
			NumPut("Int", margins.left, PSD, marginOffset)
			NumPut("Int", margins.top, PSD, marginOffset + 4)
			NumPut("Int", margins.right, PSD, marginOffset + 8)
			NumPut("Int", margins.bottom, PSD, marginOffset + 12)
		}

		if !DllCall("comdlg32\PageSetupDlgW", "Ptr", PSD.Ptr) {
			PageSetupDialog.LastError := DllCall("comdlg32\CommDlgExtendedError", "UInt")
			return false
		}

		outFlags := NumGet(PSD, flagsOffset, "UInt")

		result := {}
		result.unit := (outFlags & 0x4) ? "thousandths_inch" : "hundredths_mm"
		result.hDevMode := NumGet(PSD, 2 * p, "UPtr")
		result.hDevNames := NumGet(PSD, 3 * p, "UPtr")
		result.paperWidth := NumGet(PSD, paperOffset, "Int")
		result.paperHeight := NumGet(PSD, paperOffset + 4, "Int")
		result.marginLeft := NumGet(PSD, marginOffset, "Int")
		result.marginTop := NumGet(PSD, marginOffset + 4, "Int")
		result.marginRight := NumGet(PSD, marginOffset + 8, "Int")
		result.marginBottom := NumGet(PSD, marginOffset + 12, "Int")
		return result
	}
}
