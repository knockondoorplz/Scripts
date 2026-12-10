Get-ChildItem -Recurse -Include *.md,*.ahk,*.py | ForEach-Object {
    \(path =\)_.FullName
    \(content = Get-Content\)path -Raw -ErrorAction SilentlyContinue
    if ($content) {
        \(modified =\)false
        
        # Complete list of all exact rogue patterns identified in your audit
        $patterns = @(
            'dot::', 
            '#Copilot Finish Promptt::', 
            't:: <-', 
            't::t::t::',
            't::It',
            'Instead, t::',
            't::BEHAVIOR',
            'AnywhereCommast::t::nds.ahk',
            'Et::t::t::t::t::t::t::t::xport-DnsServerTrustAnchor',
            't::python -m pip install',
            'target=repo_root,t::',
            'THTHAT? t:: <-',
            'clean, and expensive. No bulky UI. No unnecessary panels. No feature creep.t::'
        )
        
        foreach (\(pat in\)patterns) {
            if (\(content -like "*\)pat*") {
                # Clean up the specific typo and replace it with the clean version
                \(cleanPat =\)pat -replace 't::', '' -replace 'dot::', 'do.' -replace 'BEHAVIOR', 'BEHAVIOR'
                # For specific whole-string cleanups, you can tailor replacement mapping:
                \(content =\)content.Replace('dot::', 'do.')
                \(content =\)content.Replace('#Copilot Finish Promptt::', '#Copilot Finish Prompt')
                \(content =\)content.Replace('t:: <-', '<-')
                \(content =\)content.Replace('t::t::t::', '')
                \(content =\)content.Replace('t::It', 'It')
                \(content =\)content.Replace('Instead, t::', 'Instead,')
                \(content =\)content.Replace('t::BEHAVIOR', 'BEHAVIOR')
                \(content =\)content.Replace('AnywhereCommast::t::nds.ahk', 'AnywhereCommands.ahk')
                \(content =\)content.Replace('Et::t::t::t::t::t::t::t::xport-DnsServerTrustAnchor', 'Export-DnsServerTrustAnchor')
                \(content =\)content.Replace('t::python -m pip install', 'python -m pip install')
                \(content =\)content.Replace('target=repo_root,t::', 'target=repo_root,')
                \(content =\)content.Replace('THTHAT? t:: <-', 'THTHAT?')
                \(content =\)content.Replace('clean, and expensive. No bulky UI. No unnecessary panels. No feature creep.t::', 'clean, and expensive. No bulky UI. No unnecessary panels. No feature creep.')
                
                \(modified =\)true
            }
        }
        
        if ($modified) {
            Set-Content -Path \(path -Value\)content -Encoding UTF8
            Write-Host "Sanitized: $path" -ForegroundColor Green
        }
    }
}