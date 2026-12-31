# Gets StardewMods.zip, unzips it and installs the missing mods. The readme has the line to run it.
# It uses the zip in Downloads, or asks for the private link that the host sent.
function Get-StardewMods {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue' # the progress bar makes big downloads very slow
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $downloads = if ($env:STARDEW_DOWNLOADS) { $env:STARDEW_DOWNLOADS } else { (New-Object -ComObject Shell.Application).NameSpace('shell:Downloads').Self.Path }
    $link = $env:STARDEW_LINK

    function Test-Pack($path) {
        try { $file = [IO.Compression.ZipFile]::OpenRead($path) } catch { return $false }
        try { return [bool]($file.Entries | Where-Object { $_.FullName -eq 'stardew/mods/list.txt' }) } finally { $file.Dispose() }
    }

    # links that open a web page, changed to download the file
    function Get-DirectLink($url) {
        if ($url -match 'drive\.google\.com.*?(?:/d/|[?&]id=)([A-Za-z0-9_-]+)') { return "https://drive.usercontent.google.com/download?id=$($Matches[1])&export=download&confirm=t" }
        if ($url -match 'dropbox\.com') { return $url -replace '([?&])dl=0', '$1dl=1' }
        return $url
    }

    $tmp = Join-Path ([IO.Path]::GetTempPath()) "stardew-$([guid]::NewGuid().ToString('N'))"
    [void][IO.Directory]::CreateDirectory($tmp)
    try {
        $zip = $null
        if (-not $link) {
            # the newest one, because browsers add (1), (2)...
            $zip = Get-ChildItem -LiteralPath $downloads -Filter 'StardewMods*.zip' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Where-Object { Test-Pack $_.FullName } | Select-Object -First 1 -ExpandProperty FullName
            if (-not $zip) {
                $link = Read-Host 'Paste the link to the mods and press Enter'
                if (-not $link) { Write-Host 'No link. Ask the host for it, and run this again.'; return }
            }
        }
        if ($link) {
            Write-Host 'Downloading the mods. This can take a few minutes...'
            $zip = Join-Path $tmp 'StardewMods.zip'
            try { Invoke-WebRequest -Uri (Get-DirectLink $link.Trim()) -OutFile $zip -UseBasicParsing } catch { Write-Host $_.Exception.Message }
            if (-not (Test-Pack $zip)) {
                Write-Host "That link didn't give the mods file."
                Write-Host 'Open it in your browser, download StardewMods.zip, and run this again. It will find the file in Downloads.'
                return
            }
        }
        Write-Host "Using: $zip"
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, $tmp)
        powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $tmp 'stardew\install.ps1')
    }
    finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}
Get-StardewMods
