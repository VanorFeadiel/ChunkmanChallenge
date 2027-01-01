# Builds the mod and tests it with the game's own classes, in its own data folders. Needs no graphics and touches no save.
# Three parts run at the same time: the wall on foot and the chunks; drawing, menu, vehicles and speed; the challenges.
param([string[]]$parts = @('foot', 'draw', 'rules'))
$p = 'C:\llm\local-llm-setup\spawn-chunk'; $t = "$p\test"; $py = 'C:\llm\venv\Scripts\python.exe'; $other = 'C:\llm\local-llm-setup\project-capitalism\test'
$g = 'C:\Program Files (x86)\Steam\steamapps\common\ProjectZomboid'; $id = 'ChunkmanChallenge'; $u = New-Object Text.UTF8Encoding $false; $jobs = @()
& $py "$p\tools\pack.py"; if ($LASTEXITCODE) { exit 1 }
$w = [Diagnostics.Stopwatch]::StartNew(); $raven = "$(Split-Path (Split-Path $g))\workshop\content\108600\3484263516\mods\Raven Creek B42"
foreach ($part in $parts) {
  $c = "$t\data_$part"; if (Test-Path $c) { Remove-Item $c -Recurse -Force }
  New-Item -ItemType Directory -Force "$c\mods", "$c\harness" | Out-Null
  Copy-Item "$p\$id" "$c\mods\$id" -Recurse
  $map = "$c\mods\$id\common\media\maps\Test Town"; New-Item -ItemType Directory -Force $map | Out-Null                             # an added map
  [IO.File]::WriteAllText("$map\map.info", "title=Test Town`nlots=Muldraugh, KY`ndescription=For the test`nfixed2x=true`n", $u)
  [IO.File]::WriteAllText("$map\spawnpoints.lua", "function SpawnPoints() return { unemployed = { { posX = 3000, posY = 11000, posZ = 0 } } } end`n", $u)
  if (Test-Path $raven) {                                                                                                                  # and a real one: only its texts
    foreach ($f in '42\mod.info', 'common\media\maps\Raven Creek B42\map.info', 'common\media\maps\Raven Creek B42\spawnpoints.lua') {
      $to = "$c\mods\Raven Creek B42\$f"; New-Item -ItemType Directory -Force (Split-Path $to) | Out-Null; Copy-Item "$raven\$f" $to }
    [IO.File]::AppendAllText("$c\mods\$id\42\mod.info", "`nrequire=\RavenCreekB42`n", $u) }                 # the copy asks for it, so that the game loads it too
  $z = "$c\mods\$id\42\media\lua\server\zz"; New-Item -ItemType Directory -Force $z | Out-Null      # the game runs Lua only from inside a mod
  Copy-Item "$other\before.lua" "$z\zz_before.lua"; [IO.File]::WriteAllText("$z\zz_test.lua", "local PART = '$part'`n" + [IO.File]::ReadAllText("$t\test.lua"), $u)
  & $py "$other\make_harness.py" 'C:\llm\local-llm-setup\pz-real-calories\test-tools\work\harness_player.py' "$c\harness\harness.py"
  & $py -I "$c\harness\harness.py" "$c\harness\Harness.class" sandbox
  $a = @('--enable-native-access=ALL-UNNAMED', '--add-exports=java.base/jdk.internal.misc=ALL-UNNAMED', '-Xms64m', '-Xmx1500m', '-XX:+UseSerialGC', '-XX:ActiveProcessorCount=2', '-Djava.library.path=./natives/;./natives/win64/;./',
    '-cp', "`"./;projectzomboid.jar;$c\harness`"", 'Harness', "`"$c`"", "`"$c\items.txt`"", $id, "`"$z\zz_before.lua`"", "`"$z\zz_test.lua`"")
  $j = Start-Process -FilePath "$g\jre64\bin\java.exe" -ArgumentList $a -WorkingDirectory $g -PassThru -WindowStyle Hidden -RedirectStandardOutput "$c\run.log" -RedirectStandardError "$c\run.err"
  $null = $j.Handle; $jobs += [pscustomobject]@{ part = $part; java = $j; folder = $c }
}
foreach ($x in $jobs) {
  if ($x.java.WaitForExit([Math]::Max(1000, 100000 - $w.ElapsedMilliseconds))) { "== $($x.part): exit $($x.java.ExitCode), $([int]$w.Elapsed.TotalSeconds) s" } else { $x.java.Kill(); "== $($x.part): timed out" }
  $r = Get-ChildItem $x.folder -Recurse -Filter chunkman_test.txt | Select-Object -First 1
  if ($r) { [IO.File]::ReadAllText($r.FullName) } else { 'no result file'; Get-Content "$($x.folder)\run.err" -Tail 20; Get-Content "$($x.folder)\run.log" -Tail 30 }
}