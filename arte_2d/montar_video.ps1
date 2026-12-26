# Junta trechos de video, cartelas e trilha num MP4 (Windows.Media.Editing).
# -lista: JSON { "clipes": [[arquivo, inicio, fim, volume], ...], "trilhas": [[wav, entra_em, corta_inicio, dura, volume], ...] }
param($lista,$saida,[int]$bitrate=4000000)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
[void][Windows.Storage.StorageFile,Windows.Storage,ContentType=WindowsRuntime]
[void][Windows.Storage.StorageFolder,Windows.Storage,ContentType=WindowsRuntime]
[void][Windows.Media.Editing.MediaClip,Windows.Media.Editing,ContentType=WindowsRuntime]
[void][Windows.Media.Editing.MediaComposition,Windows.Media.Editing,ContentType=WindowsRuntime]
[void][Windows.Media.Editing.BackgroundAudioTrack,Windows.Media.Editing,ContentType=WindowsRuntime]
[void][Windows.Media.MediaProperties.MediaEncodingProfile,Windows.Media.MediaProperties,ContentType=WindowsRuntime]
[void][Windows.Media.Transcoding.TranscodeFailureReason,Windows.Media.Transcoding,ContentType=WindowsRuntime]
$m=[System.WindowsRuntimeSystemExtensions].GetMethods()|?{$_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1}
$op1=($m|?{$_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'})[0]
$op2=($m|?{$_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperationWithProgress`2'})[0]
function Wait-Op($o,$t){$k=$op1.MakeGenericMethod($t).Invoke($null,@($o));$k.Wait();$k.Result}
function Add-Item2($l,$t,$x){[void][System.Collections.Generic.ICollection`1].MakeGenericType($t).GetMethod('Add').Invoke($l,@($x))}
function Get-File($p){Wait-Op ([Windows.Storage.StorageFile]::GetFileFromPathAsync($p)) ([Windows.Storage.StorageFile])}
$d=Get-Content $lista -Raw -Encoding UTF8|ConvertFrom-Json
$c=New-Object Windows.Media.Editing.MediaComposition
foreach($x in $d.clipes){
 $k=Wait-Op ([Windows.Media.Editing.MediaClip]::CreateFromFileAsync((Get-File $x[0]))) ([Windows.Media.Editing.MediaClip])
 $k.TrimTimeFromStart=[TimeSpan]::FromSeconds($x[1]); $k.TrimTimeFromEnd=$k.OriginalDuration-[TimeSpan]::FromSeconds($x[2]); $k.Volume=$x[3]
 Add-Item2 $c.Clips ([Windows.Media.Editing.MediaClip]) $k
}
foreach($x in $d.trilhas){
 $k=Wait-Op ([Windows.Media.Editing.BackgroundAudioTrack]::CreateFromFileAsync((Get-File $x[0]))) ([Windows.Media.Editing.BackgroundAudioTrack])
 $k.Delay=[TimeSpan]::FromSeconds($x[1]); $k.TrimTimeFromStart=[TimeSpan]::FromSeconds($x[2])
 $k.TrimTimeFromEnd=$k.OriginalDuration-[TimeSpan]::FromSeconds($x[2]+$x[3]); $k.Volume=$x[4]
 Add-Item2 $c.BackgroundAudioTracks ([Windows.Media.Editing.BackgroundAudioTrack]) $k
}
"montagem $($c.Duration)"
$fol=Wait-Op ([Windows.Storage.StorageFolder]::GetFolderFromPathAsync((Split-Path $saida))) ([Windows.Storage.StorageFolder])
$dst=Wait-Op ($fol.CreateFileAsync((Split-Path $saida -Leaf),[Windows.Storage.CreationCollisionOption]::ReplaceExisting)) ([Windows.Storage.StorageFile])
$p=[Windows.Media.MediaProperties.MediaEncodingProfile]::CreateMp4([Windows.Media.MediaProperties.VideoEncodingQuality]::HD1080p)
$p.Video.Width=1600;$p.Video.Height=900;$p.Video.Bitrate=$bitrate;$p.Video.FrameRate.Numerator=60;$p.Video.FrameRate.Denominator=1
$k=$op2.MakeGenericMethod([Windows.Media.Transcoding.TranscodeFailureReason],[double]).Invoke($null,@($c.RenderToFileAsync($dst,[Windows.Media.Editing.MediaTrimmingPreference]::Precise,$p)));$k.Wait()
"resultado $($k.Result) bytes $((Get-Item $saida).Length)"
