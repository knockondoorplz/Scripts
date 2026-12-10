#Requires AutoHotkey v2
#SingleInstance Force

global Fragments := []
global OrbitRadius := 90
global OrbitSpeed := 0.0018

SetTimer(UpdateOrbit, 16)

; Lift text into orbit
MButton::
{
    saved := ClipboardAll()

    A_Clipboard := ""
    Send("^c")

    if ClipWait(0.2)
    {
        txt := Trim(A_Clipboard)

        if (txt != "")
            CreateFragment(txt)
    }

    A_Clipboard := saved
}

; Deploy nearest fragment
<^MButton::
{
    global Fragments

    if (Fragments.Length = 0)
        return

    f := Fragments[1]

    saved := ClipboardAll()
    A_Clipboard := f.text

    Sleep(30)
    Send("^v")

    A_Clipboard := saved

    try f.gui.Destroy()

    Fragments.RemoveAt(1)
}

CreateFragment(text)
{
    global Fragments

    idx := Fragments.Length + 1

    g := Gui("+AlwaysOnTop -Caption +ToolWindow")

    g.BackColor := "101010"

    t := g.AddText(
        "cFFFFFF BackgroundTrans"
        ,"  " text "  "
    )

    g.Show("NA w220 h36")

    Fragments.Push({
        gui: g,
        text: text,
        angle: Random(0,628)/100,
        radius: Random(70,120),
        phase: Random(0,628)/100
    })

    if (Fragments.Length > 7)
    {
        old := Fragments.RemoveAt(1)
        try old.gui.Destroy()
    }
}

UpdateOrbit()
{
    global Fragments
    global OrbitSpeed

    MouseGetPos(&mx,&my)

    now := A_TickCount

    for f in Fragments
    {
        f.angle += OrbitSpeed * 16

        r :=
            f.radius
            + Sin(now/1000 + f.phase) * 12

        x := mx + Cos(f.angle)*r
        y := my + Sin(f.angle)*r

        ; spectral pulse
        hue :=
            180
            + Sin(now/900 + f.phase)*40
            + Sin(now/350 + f.phase)*20

        WinMove(
            x-110,
            y-18,
            ,
            ,
            "ahk_id " f.gui.Hwnd
        )

        alpha :=
            45
            + Round(
                15 * Sin(
                    now/500 + f.phase
                )
            )

        WinSetTransparent(alpha,
            "ahk_id " f.gui.Hwnd)
    }
}