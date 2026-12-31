param([string]$Culture="zh-CN")
$ErrorActionPreference="Stop"
$root=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$docs=Join-Path $root 'docs'
$parent=(Resolve-Path -LiteralPath ([IO.Path]::GetTempPath())).Path.TrimEnd('\')
$work=Join-Path $parent ("RoadLoaderQA-"+[guid]::NewGuid().ToString('N'))
$folder=New-Item -ItemType Directory -Path $work
try {
    $zip=Join-Path $docs 'files\RoadLoader-1.5.0-win64.zip'
    Expand-Archive -LiteralPath $zip -DestinationPath $work
    $cache=New-Item -ItemType Directory -Path (Join-Path $work 'RoadLoader\Hub')
    Copy-Item -LiteralPath (Join-Path $docs 'screenshots') -Recurse -Destination $cache.FullName
    $fw="$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
    & "$fw\csc.exe" /nologo "/lib:$fw\WPF" /reference:PresentationCore.dll,PresentationFramework.dll,WindowsBase.dll,System.Xaml.dll,System.IO.Compression.dll,System.IO.Compression.FileSystem.dll "/out:$work\Probe.exe" (Join-Path $PSScriptRoot 'LauncherTest.cs')
    if($LASTEXITCODE){throw 'Test compile failed'}
    Push-Location -LiteralPath $work
    try {
        & '.\Probe.exe' $docs $Culture
        if($LASTEXITCODE){throw 'WPF checks failed'}
    } finally {Pop-Location}
} finally {
    $resolved=Get-Item -LiteralPath $work
    if ($resolved.FullName -ceq $folder.FullName -and $resolved.Parent.FullName.TrimEnd('\') -ceq $parent -and
            $resolved.Name -match '^RoadLoaderQA-[0-9a-f]{32}$' -and -not ($resolved.Attributes -band [IO.FileAttributes]::ReparsePoint)){
        Remove-Item -LiteralPath $resolved.FullName -Recurse -Force
    }
}
