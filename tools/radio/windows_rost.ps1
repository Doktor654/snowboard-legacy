# Läser jobb.json ([{ssml, rost, ut}]) och skriver wav-filer med Windows egna röster. Spelar aldrig upp något.
param([string]$Jobb)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
[Windows.Media.SpeechSynthesis.SpeechSynthesizer,Windows.Media.SpeechSynthesis,ContentType=WindowsRuntime] | Out-Null
$task = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0].MakeGenericMethod([Windows.Media.SpeechSynthesis.SpeechSynthesisStream])
$alla = [Windows.Media.SpeechSynthesis.SpeechSynthesizer]::AllVoices
$s = New-Object Windows.Media.SpeechSynthesis.SpeechSynthesizer
foreach ($j in (Get-Content -Raw -Encoding UTF8 $Jobb | ConvertFrom-Json)) {
	$v = $alla | Where-Object { $_.DisplayName -like "*$($j.rost)" } | Select-Object -First 1
	if (-not $v) { throw "Rösten $($j.rost) finns inte i Windows (Inställningar > Tid och språk > Tal)" }
	$s.Voice = $v
	$t = $task.Invoke($null, @($s.SynthesizeSsmlToStreamAsync($j.ssml))); $t.Wait()
	$f = [System.IO.File]::Create($j.ut)
	[System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($t.Result).CopyTo($f)
	$f.Close()
}
