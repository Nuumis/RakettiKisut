# Turns every WAV file of a folder into an MP3 beside it, with the encoder that
# comes with Windows (nothing to install).
# Use: powershell -ExecutionPolicy Bypass -File to_mp3.ps1 -Folder . -Kbps 128
param([Parameter(Mandatory)][string]$Folder, [int]$Kbps = 160)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
[void][Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
[void][Windows.Media.Transcoding.MediaTranscoder, Windows.Media, ContentType = WindowsRuntime]
[void][Windows.Media.MediaProperties.MediaEncodingProfile, Windows.Media, ContentType = WindowsRuntime]

$methods = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 }
$asTask = $methods | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
$asTaskProgress = $methods | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncActionWithProgress`1' } | Select-Object -First 1

function Wait-Operation($operation, [Type]$type) {
    $task = $asTask.MakeGenericMethod($type).Invoke($null, @($operation))
    [void]$task.Wait()
    $task.Result
}

$path = (Resolve-Path $Folder).Path
$target = Wait-Operation ([Windows.Storage.StorageFolder]::GetFolderFromPathAsync($path)) ([Windows.Storage.StorageFolder])
$running = @()
foreach ($wav in Get-ChildItem $path -Filter *.wav) {
    $source = Wait-Operation ([Windows.Storage.StorageFile]::GetFileFromPathAsync($wav.FullName)) ([Windows.Storage.StorageFile])
    $file = Wait-Operation ($target.CreateFileAsync($wav.BaseName + '.mp3', [Windows.Storage.CreationCollisionOption]::ReplaceExisting)) ([Windows.Storage.StorageFile])
    $encoding = [Windows.Media.MediaProperties.MediaEncodingProfile]::CreateMp3([Windows.Media.MediaProperties.AudioEncodingQuality]::High)
    $encoding.Audio.Bitrate = $Kbps * 1000
    $encoding.Audio.SampleRate = 44100
    $encoding.Audio.ChannelCount = 2
    $coder = New-Object Windows.Media.Transcoding.MediaTranscoder
    $ready = Wait-Operation ($coder.PrepareFileTranscodeAsync($source, $file, $encoding)) ([Windows.Media.Transcoding.PrepareTranscodeResult])
    if (-not $ready.CanTranscode) { throw "$($wav.Name): $($ready.FailureReason)" }
    $task = $asTaskProgress.MakeGenericMethod([double]).Invoke($null, @($ready.TranscodeAsync()))
    $running += [pscustomobject]@{ Task = $task; Path = $file.Path }
}
foreach ($job in $running) {
    [void]$job.Task.Wait()
    "{0}  {1:N0} kB" -f (Split-Path $job.Path -Leaf), ((Get-Item $job.Path).Length / 1kB)
}
