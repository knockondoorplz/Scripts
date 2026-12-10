#Requires AutoHotkey v2
#SingleInstance Force

; ====================================================
; PRISM V1
; ====================================================

global Notes := []
global ActiveNote := ""

global FontSize := 12
global FontName := "Segoe UI"

global PrismMode := 0
; 0 = STATIC
; 1 = FOLLOW
; 2 = ORBIT

global ShowLinks := true

global OrbitRadius := 120
global OrbitSpeed := 0.001

SetTimer(UpdatePrism, 16)

; ====================================================
; HOTKEYS
; ====================================================

>^MButton::
{
    saved := ClipboardAll()

    A_Clipboard := ""
    Send("^c")

    if ClipWait(0.2)
    {
        txt := Trim(A_Clipboard)

        if (txt != "")
        {
            MouseGetPos(&mx,&my)
            CreatePrism(txt,mx,my)
        }
    }

    A_Clipboard := saved
}

^+MButton::
{
    global ActiveNote

    if !IsObject(ActiveNote)
        return

    saved := ClipboardAll()

    A_Clipboard := ActiveNote.text
    Sleep(20)
    Send("^v")

    A_Clipboard := saved

    ActiveNote.state := "float"
    ActiveNote.floatStart := A_TickCount
}

>^>!m::
{
    global PrismMode

    PrismMode := Mod(PrismMode+1,3)

    mode :=
        PrismMode=0 ? "STATIC"
      : PrismMode=1 ? "FOLLOW"
      : "ORBIT"

    ToolTip("Prism: " mode)
    SetTimer(() => ToolTip(), -1200)
}

>^>!c::
{
    global ShowLinks

    ShowLinks := !ShowLinks

    ToolTip(
        "Connections: "
        (ShowLinks ? "ON" : "OFF")
    )

    SetTimer(() => ToolTip(), -1200)
}

^!WheelUp::
{
    global FontSize

    FontSize++

    ToolTip("Font " FontSize)
    SetTimer(() => ToolTip(), -800)
}

^!WheelDown::
{
    global FontSize

    FontSize := Max(8,FontSize-1)

    ToolTip("Font " FontSize)
    SetTimer(() => ToolTip(), -800)
}

>^>!x::
{
ExitApp()
}
; ====================================================
; NOTE CREATION
; ====================================================

CreatePrism(text,mx,my)
{
    global Notes
    global ActiveNote
    global FontSize
    global FontName

    g := Gui(
        "+AlwaysOnTop -Caption +ToolWindow"
    )

    g.BackColor := "101820"

    width :=
        Min(
            600,
            Max(
                180,
                StrLen(text)*7
            )
        )

    height :=
        Max(
            44,
            Ceil(StrLen(text)/60)*30
        )

    t :=
        g.AddText(
            "x12 y10 w" (width-24)
            " cFFFFFF BackgroundTrans"
            ,
            text
        )

    t.SetFont(
        "s" FontSize,
        FontName
    )

    g.Show(
        "NA x" mx
        " y" my
        " w" width
        " h" height
    )

    WinSetTransparent(
        65,
        "ahk_id " g.Hwnd
    )

    note := {
        gui: g,
        hwnd: g.Hwnd,
        text: text,

        state: "held",

        x: mx,
        y: my,

        angle: Random(0,628)/100,

        phase1: Random(0,628)/100,
        phase2: Random(0,628)/100,
        phase3: Random(0,628)/100,

        floatStart: 0
    }

    Notes.Push(note)

    ActiveNote := note

    OnMessage(
        0x201,
        NoteClick
    )
}

; ====================================================
; SELECT NOTE
; ====================================================

NoteClick(w,l,m,hwnd)
{
    global Notes
    global ActiveNote

    for n in Notes
    {
        if (n.hwnd = hwnd)
        {
            ActiveNote := n
            break
        }
    }
}

; ====================================================
; UPDATE LOOP
; ====================================================

UpdatePrism()
{
    global Notes
    global ActiveNote
    global PrismMode
    global OrbitRadius
    global OrbitSpeed

    MouseGetPos(&mx,&my)

    now := A_TickCount

    for n in Notes
    {
        if (n.state = "held")
        {
            switch PrismMode
            {
                case 0:
                {
                    ; STATIC
                }

                case 1:
                {
                    n.x += ((mx+24)-n.x)*0.08
                    n.y += ((my+24)-n.y)*0.08
                }

                case 2:
                {
                    n.angle += OrbitSpeed*16

                    r :=
                        OrbitRadius
                        + Sin(
                            now/800
                            + n.phase2
                        )*25

                    n.x :=
                        mx
                        + Cos(n.angle)*r

                    n.y :=
                        my
                        + Sin(n.angle)*r
                }
            }

            WinMove(
                Round(n.x),
                Round(n.y),
                ,
                ,
                "ahk_id " n.hwnd
            )
        }

        else if (n.state = "float")
        {
            t :=
                (now - n.floatStart)
                / 1000

            n.y -= 0.4

            alpha :=
                Max(
                    15,
                    Round(
                        65-t*12
                    )
                )

            WinSetTransparent(
                alpha,
                "ahk_id " n.hwnd
            )

            WinMove(
                Round(n.x),
                Round(n.y),
                ,
                ,
                "ahk_id " n.hwnd
            )
        }
    }
}

; ====================================================
; CONNECTIONS
; ====================================================

Similarity(a,b)
{
    score := 0

    wa :=
        StrSplit(
            StrLower(a),
            A_Space
        )

    wb :=
        StrSplit(
            StrLower(b),
            A_Space
        )

    for x in wa
    {
        for y in wb
        {
            if (x = y)
                score++
        }
    }

    return score
}