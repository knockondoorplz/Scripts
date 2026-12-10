>^>!t::
{
    TimeController := "C:\Users\brigi\Documents\GitHub\Biome Simulator\TimeController\build\TimeController_artefacts\Release\VST3\Time Controller.vst3\Contents\x86_64-win\Time Controller.vst3"
    vst3Folder     := "C:\Program Files\Common Files\VST3\"

    ; /Y = overwrite silently if the destination already exists
    Run, *RunAs cmd.exe /c copy /Y "%TimeController%" "%vst3Folder%", , Hide
}
return