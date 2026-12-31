param([string]$Out="RoadLoader.exe")
$ErrorActionPreference = "Stop"
Push-Location (Join-Path $PSScriptRoot "..\..")
try {
    $fw = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
    $refs = @("/nologo","/optimize+","/lib:$fw\WPF","/reference:PresentationCore.dll,PresentationFramework.dll,WindowsBase.dll,System.Xaml.dll")
    $maker = Join-Path $env:TEMP ("RoadIcon-"+[guid]::NewGuid()+".exe")
    & "$fw\csc.exe" @refs "/out:$maker" RoadLoader\src\IconMaker.cs
    if ($LASTEXITCODE) { throw "Icon compile failed" }
    & $maker
    if ($LASTEXITCODE) { throw "Icon generation failed" }
    Remove-Item -LiteralPath $maker
    & "$fw\csc.exe" @refs /target:winexe "/out:$Out" /reference:System.Web.Extensions.dll,System.IO.Compression.dll,System.IO.Compression.FileSystem.dll /win32icon:RoadLoader\art\RoadLoader.ico /resource:RoadLoader\LICENSE,MITNC.txt /resource:RoadLoader\art\RoadLoader.png,Icon.png /resource:RoadLoader\art\Desert.png,Desert.png /resource:RoadLoader\src\UI.xaml,UI.xaml RoadLoader\src\Manager.cs RoadLoader\src\Desktop.cs RoadLoader\src\Hub.cs RoadLoader\src\HubView.cs RoadLoader\src\Submit.cs /resource:RoadLoader\src\Hub.xaml,Hub.xaml
    if ($LASTEXITCODE) { throw "Build failed" }
} finally { Pop-Location }
