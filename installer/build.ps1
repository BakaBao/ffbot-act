# Builds FFBot-ACT-Setup.exe from this repository, with the C# compiler included in Windows: right click, Run with PowerShell
$ErrorActionPreference = 'Stop'; Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$here = $PSScriptRoot; $root = (Resolve-Path "$here\..\ffbot_act").Path; $zip = "$here\payload.zip"
if (Test-Path $zip) { Remove-Item $zip }
$z = [IO.Compression.ZipFile]::Open($zip, 'Create')
foreach ($f in Get-ChildItem $root -Recurse -File) { $null = [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z, $f.FullName, 'ffbot_act/' + $f.FullName.Substring($root.Length + 1).Replace('\', '/')) }
$null = [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z, "$here\override-block.cfg", 'override.cfg')
$z.Dispose()
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /target:winexe /optimize "/out:$here\FFBot-ACT-Setup.exe" "/win32manifest:$here\app.manifest" "/win32icon:$here\act.ico" "/resource:$zip,payload.zip" "/resource:$here\sprites.png,sprites.png" /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll "$here\installer.cs"
if ($LASTEXITCODE) { throw 'The compiler reported an error' }
Remove-Item $zip; "Done: $here\FFBot-ACT-Setup.exe"
