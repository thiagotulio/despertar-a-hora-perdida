# Le as falas em voz alta com as vozes do Windows (Maria e Daniel, locais, sem internet).
# powershell -File falas.ps1 <lista.json: [{n, voz, texto, vel}]> <pasta de saida>
param([string]$Lista, [string]$Saida)
Add-Type -AssemblyName System.Runtime.WindowsRuntime
[void][Windows.Media.SpeechSynthesis.SpeechSynthesizer,Windows.Media.SpeechSynthesis,ContentType=WindowsRuntime]
$espera = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0].MakeGenericMethod([Windows.Media.SpeechSynthesis.SpeechSynthesisStream])
$s = New-Object Windows.Media.SpeechSynthesis.SpeechSynthesizer
$vozes = [Windows.Media.SpeechSynthesis.SpeechSynthesizer]::AllVoices
$itens = [IO.File]::ReadAllText($Lista, [Text.Encoding]::UTF8) | ConvertFrom-Json
foreach ($i in $itens) {
  $s.Voice = $vozes | Where-Object { $_.DisplayName -like "*$($i.voz)*" } | Select-Object -First 1
  $s.Options.SpeakingRate = $i.vel
  $t = $espera.Invoke($null, @($s.SynthesizeTextToStreamAsync($i.texto)))
  $st = [System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($t.Result)
  $f = [IO.File]::Create((Join-Path $Saida "$($i.n).wav")); $st.CopyTo($f); $f.Close(); $st.Dispose()
}
Write-Output "$($itens.Count) falas"
