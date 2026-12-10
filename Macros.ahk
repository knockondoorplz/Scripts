#Requires AutoHotkey v2.0
#SingleInstance Force

;==============================================================================
; CONTROL CENTER HOTKEYS
;==============================================================================

; --- WHITELIST CONFIGURATION ---
global Whitelist := [
    "AddLastCreatedtoStartup.ahk",
    "Add-LastInstalledToPath.ahk",
    "AnywhereCommands.ahk",
    "AnywherePowershell.ahk",
    "AutoDiff.ahk",
    "ChatGPTWindow.ahk",
    "CurrentWindowNewPowershell.ahk",
    "CurrentWindowPowershellAuto.ahk",
    "DiffSelect.ahk",
    "DisplayToDo.ahk",
    "EmergencyOps.ahk",
    "GitDiff.ahk",
    "Inspector.ahk",
    "Macros.ahk",           ; Keep control center alive
    "MyCommands.ahk",
    "MusicDownloader",
    "NotebookTranspUp.ahk",
    "OllamaControl.ahk",
    "OmniPalettev0.1.ahk",
    "OpenInNotepad.ahk",    ; Essential tool
    "PeekAtDesktopLR.ahk",
    "PostIts.ahk",
    "RegisterScript.ahk",
    "RemapShowDesktop.ahk",
    "RunLastModified.ahk",  ; Launcher tool
    "RunMemoryFlush.ahk",
    "RunNascarahk.ahk",
    "RunNascarps1.ahk",
    "SetRainmeterLayout.ahk",
    "SetOllamaControl.ahk",
    "Stackpngs_hotkey.ahk",
    "Stacktext_hotkey.ahk",
    "StartBiome.ahk",
    "StartupMaster.ahk",
    "TerminalBrowser.ahk",
    "ToDoPopup.ahk",
    "VaultGuardToggle.ahk",
    "Virescent.ahk",
    "VPNActivate.ahk",      ; Shields VPN / elevated scripts from being nuked
    "VPNManualOverride.ahk",
    "WallpaperPlayer.ahk",
    "WebApps.ahk"
]

IsWhitelisted(scriptPath) {
    for name in Whitelist {
        if InStr(scriptPath, name)
            return true
    }
    return false
}

; ==============================================================================
; GLOBAL SCRIPT ACTIONS - NON-WHITELISTED SCRIPTS (EMERGENCY OPTIONS)
; ==============================================================================
KillAllNonWhitelisted() {
    DetectHiddenWindows(true)
    winList := WinGetList("ahk_class AutoHotkey")
    
    for hwnd in winList {
        title := WinGetTitle(hwnd)
        scriptPath := RegExReplace(title, " - AutoHotkey v.*$")
        
        if (!IsWhitelisted(scriptPath) && hwnd != A_ScriptHwnd) {
            WinClose(hwnd)
        }
    }
    ToolTip("All non-whitelisted scripts terminated.")
    SetTimer(() => ToolTip(), -2000)
}

ReloadAllNonWhitelisted() {
    DetectHiddenWindows(true)
    winList := WinGetList("ahk_class AutoHotkey")
    
    for hwnd in winList {
        title := WinGetTitle(hwnd)
        scriptPath := RegExReplace(title, " - AutoHotkey v.*$")
        
        if (!IsWhitelisted(scriptPath) && hwnd != A_ScriptHwnd) {
            PostMessage(0x0111, 65303, 0,, hwnd)
        }
    }
    ToolTip("All non-whitelisted scripts reloaded.")
    SetTimer(() => ToolTip(), -2000)
}

SetPauseAllNonWhitelisted() {
    static globalPaused := false
    globalPaused := !globalPaused

    DetectHiddenWindows(true)
    winList := WinGetList("ahk_class AutoHotkey")

    for hwnd in winList {
        title := WinGetTitle(hwnd)
        scriptPath := RegExReplace(title, " - AutoHotkey v.*$")

        if (!IsWhitelisted(scriptPath) && hwnd != A_ScriptHwnd) {
            ; PostMessage 0x0111, 65306 toggles Pause on AHK windows
            PostMessage(0x0111, 65306, 0,, hwnd)
        }
    }

    status := globalPaused ? "Paused" : "Unpaused"
    ToolTip("All non-whitelisted scripts " . status . ".")
    SetTimer(() => ToolTip(), -2000)
}

; ==============================================================================
; GLOBAL SCRIPT ACTIONS - ALL SCRIPTS (NUCLEAR OPTIONS)
; ==============================================================================

; --- KILL ALL SCRIPTS ---
KillAllAHK() {
    DetectHiddenWindows(true)
    winList := WinGetList("ahk_class AutoHotkey")
    killedCount := 0

    for hwnd in winList {
        if (hwnd != A_ScriptHwnd) {
            WinClose(hwnd)
            killedCount++
        }
    }
    ToolTip("NUCLEAR KILL: " . killedCount . " script(s) terminated.")
    SetTimer(() => ToolTip(), -2000)
}

; --- RELOAD ALL SCRIPTS ---
ReloadAllAHK() {
    DetectHiddenWindows(true)
    winList := WinGetList("ahk_class AutoHotkey")
    reloadedCount := 0

    for hwnd in winList {
        if (hwnd != A_ScriptHwnd) {
            try {
                PostMessage(0x0111, 65303, 0,, hwnd) ; 65303 = Reload
                reloadedCount++
            } catch {
                ; Silently skips elevated scripts if Macros is non-elevated
            }
        }
    }
    ToolTip("RELOADED: " . reloadedCount . " script(s).")
    SetTimer(() => ToolTip(), -2000)
}

; --- PAUSE / UNPAUSE ALL SCRIPTS ---
SetPauseAllAHK(pauseState := "") {
    static globalAllPaused := false
    globalAllPaused := !globalAllPaused

    DetectHiddenWindows(true)
    winList := WinGetList("ahk_class AutoHotkey")
    pausedCount := 0

    for hwnd in winList {
        if (hwnd != A_ScriptHwnd) {
            PostMessage(0x0111, 65306, 0,, hwnd) ; 65306 = Toggle Pause
            pausedCount++
        }
    }

    status := globalAllPaused ? "PAUSED" : "UNPAUSED"
    ToolTip("NUCLEAR PAUSE: " . pausedCount . " script(s) " . status . ".")
    SetTimer(() => ToolTip(), -2000)
}

; ==============================================================================
; GLOBAL CONTROL HOTKEYS
; ==============================================================================
; --- SURGICAL (Selective / Whitelisted) ---

^+!k::KillAllNonWhitelisted()     ; Ctrl + Alt + Shift + K -> Kill non-whitelisted
^+!r::ReloadAllNonWhitelisted()    ; Ctrl + Alt + Shift + R -> Reload non-whitelisted
^+!p::SetPauseAllNonWhitelisted()   ; Ctrl + Alt + Shift + P -> Pause non-whitelisted
; --- NUCLEAR (Every script except Macros.ahk) ---
^#!+k::KillAllAHK()                 ; Ctrl + Win + Alt + Shift + K -> Kill ALL scripts
^#!+r::ReloadAllAHK()               ; Ctrl + Win + Alt + Shift + R -> Reload ALL scripts
^#!+p::SetPauseAllAHK()              ; Ctrl + Win + Alt + Shift + P -> Pause / Unpause ALL scripts

; --- EMERGENCY HOTKEYS ---

^#!+a::Run('"' A_ProgramFiles '\AutoHotkey\UX\AutoHotkeyUX.exe" "C:\Users\brigi\Documents\Jason\Scripts\StartupMaster.ahk"')

; ==============================================================================
; SYSTEM POWER SUITE (sc029 = Backtick / Tilde Key)
; ==============================================================================

^sc029::DllCall("PowrProf\SetSuspendState", "Int", 0, "Int", 1, "Int", 0) ; Ctrl + ` -> Sleep
!sc029::Shutdown(0)                                                       ; Alt + ` -> Sign Out
#sc029::Shutdown(1)                                                       ; Win + ` -> Shut Down
^#sc029::Shutdown(2)                                                       ; Ctrl + Win + ` -> Restart

; ==============================================================================
; RUN / RESET EXPLORER
; ==============================================================================

#!r::Run("explorer.exe")

^#!r:: {
    RunWait("taskkill /f /im explorer.exe",, "Hide")
    ProcessWaitClose("explorer.exe")
    Run("explorer.exe")
}

; ==============================================================================
; PERSONAL MACROS & NAVIGATION
; ==============================================================================

>^j::Send("!{Left}")
>^k::Send("!{Right}")
>^r::Send("{F2}")

+#r::Reload()
+#p::Pause(-1)
^#x::WinClose("A")

; --- UNSTICK MODIFIERS ---
; Hold Left Click and click Middle Mouse Button to reset modifiers
~LButton & RButton:: {
    Send("{LCtrl up}{RCtrl up}{LAlt up}{RAlt up}{LShift up}{RShift up}{LWin up}{RWin up}")
    ToolTip("Keyboard Modifiers Reset!")
    SetTimer(() => ToolTip(), -1500)
}

; --- ALWAYS ON TOP ---
^Space:: {
    WinSetAlwaysOnTop(-1, "A")
    title := WinGetTitle("A")
    ToolTip("Toggled Always-On-Top for:`n" . title)
    SetTimer(() => ToolTip(), -2000)
}

; --- QUICK GOOGLE SEARCH ---
^+g:: {
    A_Clipboard := ""
    Send("^c")
    if ClipWait(1)
        Run("https://www.google.com/search?q=" . A_Clipboard)
}

; --- VOLUME CONTROL VIA MOUSE WHEEL ---
#WheelUp::Send("{Volume_Up}")
#WheelDown::Send("{Volume_Down}")
#MButton::Send("{Volume_Mute}")

; ==============================================================================
; WORD PROCESSOR MACROS
; ==============================================================================

; Insert "," at end of line
!,:: {
    KeyWait("LAlt")
    Send("{End},{Down}{End}")
}

; Push current line down, insert "-" at beginning of new line
#!-::Send("{Home}{Enter}{Up}-{Space}")

; Insert Tab at beginning of new line and move to next line
>^>!Tab::Send("{Space 4}{Left 4}{Down}")

; Insert Tab
>!Tab::Send("{Space 4}")

; Insert Tab for selectio
#+!Tab:: {
    A_Clipboard := ""
    Send("^c")
    if !ClipWait(1)
        return
    Lines := StrSplit(A_Clipboard, "`n", "`r")
    NewText := ""
    for index, line in Lines {
        if (line == "" && index == Lines.Length)
            continue
        NewText .= "    " . line
        if (index < Lines.Length)
            NewText .= "`n"
    }
    A_Clipboard := NewText
    Send("^v")
}

; Comment out selection with ";"
#!;:: {
    A_Clipboard := ""
    Send("^c")
    if !ClipWait(1)
        return
    Lines := StrSplit(A_Clipboard, "`n", "`r")
    NewText := ""
    for index, line in Lines {
        if (line == "" && index == Lines.Length)
            continue
        NewText .= "; " . line
        if (index < Lines.Length)
            NewText .= "`n"
    }
    A_Clipboard := NewText
    Send("^v")
}

; Add "," to line endings of selection
#<!,:: {
    A_Clipboard := ""
    Send("^c")
    if !ClipWait(1)
        return
    Lines := StrSplit(A_Clipboard, "`n", "`r")
    NewText := ""
    for index, line in Lines {
        if (line == "" && index == Lines.Length)
            continue
        NewText .= line . ","
        if (index < Lines.Length)
            NewText .= "`n"
    }
    A_Clipboard := NewText
    Send("^v")
}

; Save, launch last modified file in \Scripts
^#!l:: {
    Send("^s")
    Sleep(300) 
    Send("#!l")
}

; Save, close
^+!x:: {
    Send("^s")
    Sleep(300)
    Send("^#x")
}

; Save, launch last modified, close
^#!x:: {
    Send("^#!l")
    Sleep(300)
    Send("^#x")
}

; Open right click menu

>^p::Send("+{F10}")

; ==============================================================================
; TASKKILL APPS
; ==============================================================================

KillApp(exeName) {
    Run("cmd /c taskkill /F /IM " . exeName . " /T",, "Hide")
    ToolTip("Terminating: " . exeName)
    SetTimer(() => ToolTip(), -1500)
}

:X*:xrain::KillApp("Rainmeter.exe")
:X*:xobs::KillApp("Obsidian.exe")
:X*:xcode::KillApp("Code.exe")
:X*:xpycharm::KillApp("PyCharm64.exe")
:X*:xedge::KillApp("msedge.exe")
:X*:xnotepad::KillApp("notepad.exe")
:X*:xnote++::KillApp("notepad++.exe")
:X*:xcomet::KillApp("comet.exe")
:X*:xfl::KillApp("FL64.exe")
:X*:xfoobar::KillApp("foobar2000.exe")
:X*:xcalibre::KillApp("calibre.exe")
:X*:xwriter::KillApp("soffice.bin")
:X*:xcalc::KillApp("soffice.bin")
:X*:xlibre::KillApp("soffice.bin")
:X*:xccleaner::KillApp("CCleaner.exe")
:X*:xex::KillApp("explorer.exe")
:X*:xwt::KillApp("WindowsTerminal.exe")
:X*:xpowershell:: {
    KillApp("powershell.exe")
    KillApp("pwsh.exe")
}
:X*:xahk:: {
    KillApp("AutoHotkey64.exe")
    KillApp("AutoHotkey32.exe")
    KillApp("AutoHotkey.exe")
}
:X*:xcopilot:: {
    KillApp("Copilot.exe")
    KillApp("CopilotApp.exe")
    KillApp("copilot_setup.exe") ; I think this is right...
}
:X*:xcodx:: {
    KillApp("Codex.exe")
    KillApp("codex-window-sandbox-service.exe")
}

; ==============================================================================
; HOTSTRING OPEN FILE IN NOTEPAD
; ==============================================================================

:X*:runmacro::Run("notepad.exe C:\Users\brigi\Documents\Jason\Scripts\Macros.ahk")
:X*:runanywhere::Run("notepad.exe C:\Users\brigi\Documents\Jason\Scripts\AnywhereCommands.ahk")
:X*:runpalette::Run("notepad.exe C:\Users\brigi\Documents\Jason\Scripts\OmniPalettev0.1.ahk")
:X*:runtodo::Run("notepad.exe H:\Jason's Files\!NTY1T10XYZ\𐌰𐌹𐍂𐌿𐌽𐍄𐌹𐌲𐌹𐍃\♟Åcâdэмΐä💡\💿_Ċøðΐηg_💎\Scratchbox\🔱👁‍🗨\🔱👁‍🗨.md")
:X*:runcode::Run("notepad.exe H:\Jason's Files\!NTY1T10XYZ\𐌰𐌹𐍂𐌿𐌽𐍄𐌹𐌲𐌹𐍃\♟Åcâdэмΐä💡\💿_Ċøðΐηg_💎\Scratchbox\Some @%$! Code\Some @%$! Code.md")
:X*:runagent::Run("notepad.exe H:\Jason's Files\!NTY1T10XYZ\𐌰𐌹𐍂𐌿𐌽𐍄𐌹𐌲𐌹𐍃\øмegå_🌓\Ambitia\Projects\For Agents.md")
:X*:runhover::Run("notepad.exe H:\Jason's Files\!NTY1T10XYZ\𐌰𐌹𐍂𐌿𐌽𐍄𐌹𐌲𐌹𐍃\♟Åcâdэмΐä💡\💿_Ċøðΐηg_💎\Scratchbox\Some @%$! Code\Hover Responses.md")
:X*:runfix::Run("notepad.exe H:\Jason's Files\!NTY1T10XYZ\𐌰𐌹𐍂𐌿𐌽𐍄𐌹𐌲𐌹𐍃\♟Åcâdэмΐä💡\💿_Ċøðΐηg_💎\Scratchbox\🌤Curricula\Fixed.md")
:X*:runindex::Run("notepad.exe C:\Users\brigi\Documents\Jason\Scripts\ScriptIndex.json")
:X*:runrecent::Run("notepad.exe C:\Users\brigi\Documents\Jason\Scripts\Recent.json")
:X*:runfave::Run("notepad.exe C:\Users\brigi\Documents\Jason\Scripts\Favorites.json")
:X*:runtime::Run("notepad.exe C:\Users\brigi\Documents\GitHub\Biome Simulator\TimeController\Source\Time Controller.md")
:X*:runfortime::Run("notepad.exe C:\Users\brigi\Documents\GitHub\Biome Simulator\TimeController\Source\For Agents.txt")
:X*:runspeed::Run("notepad.exe C:\Users\brigi\Documents\Jason\Scripts\OmniSpeedDial.txt")
:X*:runexp::Run("notepad.exe C:\Users\brigi\Documents\GitHub\Biome Simulator\Widgets\Ollama\HoverExplainerQwen.context.json")

; ==============================================================================
; HOTSTRINGS & TYPO CORRECTIONS
; ==============================================================================

:C:AHK::AutoHotkey
:*:needzilp::N33DZ1LP⚡
:*:jlb0::jlb0467@gmail.com
:*:knocko::knockondoorplz@gmail.com
:*:dig0::digital.identifier0@gmail.com

:*:xxahk::taskkill /F /IM AutoHotkey64.exe /IM AutoHotkey32.exe /IM AutoHotkeyU64.exe
:*:xxcode::taskkill /F /IM code.exe
:*:xxtimereload::schtasks /Run /TN "TimeControllerHotkey"
:*:xwall::schtasks /Create /TN "WallpaperNormalizer" /TR "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"C:\Users\brigi\iCloudDrive\Downloads\Wallpapers\Clips\WatchAndNormalize.ps1`"" /SC ONLOGON /RL LIMITED /F
:*:xxwall::schtasks /Delete /TN "WallpaperNormalizer" /F

::hte::the
::htere::there
::hteir::their
::htought::thought
::taht::that
:*?:ugth::ught
:*?:igth::ight
:*?:nght::ngth
:*?:nht::nth
:*?:ehat::what
::i::I
::swe::wel
::asway::away
::agian::again
::sript::script
::meanuful::meaningful
::meanfiulf::meaningful
::meaninful::meaningful
::beautuifl::beautiful
::beautufl::beautiful
::beautilf::beautiful
::speicfically::specifically
::speiciflaly::specifically
::deisplayed::displayed
::deaisplayed::displayed

::tah::that
::tihs::this
::thsi::this
::whith::with
::wiht::with
::wtih::with
::ahve::have
::hvae::have
::msoet::most
::msot::most
::frot::from
::fro::for
::ofr::for
::form::from
::ot::to
::otn::on
::jsut::just
::juts::just
::liem::like
::liek::like
::kno::know
::knwo::know
::konw::know

::dont::don't
::cant::can't
::wont::won't
::doesnt::doesn't
::isnt::isn't
::arent::aren't
::couldnt::couldn't
::wouldnt::wouldn't
::shouldnt::shouldn't
::havent::haven't
::hasnt::hasn't
::didnt::didn't
::youre::you're
::theyre::they're
::theres::there's
::whats::what's

::becuase::because
::becasue::because
::beacuse::because
::bacause::because
::seperate::separate
::seperately::separately
::receieve::receive
::recieve::receive
::thier::their
::tehre::there
::wierd::weird
::diffrent::different
::definitly::definitely
::definately::definitely
::tommorow::tomorrow
::tomorow::tomorrow
::unfortunatly::unfortunately
::goverment::government
::environemnt::environment

::widnow::window
::widnows::windows
::fuction::function
::functoin::function
::retunr::return
::retun::return
::srcript::script
::scipt::script
::stuct::struct
::strutc::struct
::bollean::boolean
::boolen::boolean
::stirng::string
::vairable::variable
::varible::variable