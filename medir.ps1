<#
.SYNOPSIS
  Compara Zentella, Edge y Brave: tiempo hasta pintar la primera página y memoria con las mismas pestañas.
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File medir.ps1 -Zentella C:\Zentella\Zentella.exe
.NOTES
  Usa perfiles temporales propios: no toca los tuyos ni cierra tus navegadores.
  Cierra juegos y descargas antes de empezar y no uses el equipo mientras mide.
#>
param(
  [Parameter(Mandatory)][string]$Zentella,
  [string[]]$Paginas = @('https://www.youtube.com/','https://www.twitch.tv/','https://store.steampowered.com/','https://discord.com/','https://es.wikipedia.org/wiki/Videojuego'),
  [int]$Repeticiones = 5,
  [int]$Reposo = 30,
  [int]$Puerto = 48731,
  [string]$Salida = (Join-Path (Get-Location) 'medicion.csv')
)
$ErrorActionPreference = 'Stop'

function Buscar([string[]]$rutas) { $rutas | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1 }
$pf = $env:ProgramFiles; $pf86 = ${env:ProgramFiles(x86)}; $lad = $env:LOCALAPPDATA
$navegadores = [ordered]@{
  Zentella = (Resolve-Path $Zentella).Path
  Edge     = Buscar @("$pf86\Microsoft\Edge\Application\msedge.exe", "$pf\Microsoft\Edge\Application\msedge.exe")
  Brave    = Buscar @("$pf\BraveSoftware\Brave-Browser\Application\brave.exe", "$pf86\BraveSoftware\Brave-Browser\Application\brave.exe", "$lad\BraveSoftware\Brave-Browser\Application\brave.exe")
}
foreach ($n in @($navegadores.Keys)) { if (-not $navegadores[$n]) { Write-Warning "$n no está instalado: se omite."; $navegadores.Remove($n) } }

$base = Join-Path $env:TEMP ('zentella-medir-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
foreach ($n in $navegadores.Keys) { New-Item -ItemType Directory -Force (Join-Path $base $n) | Out-Null }
# Sin esto Zentella recuperaría las pestañas de la repetición anterior.
if ($navegadores.Contains('Zentella')) { [IO.File]::WriteAllText((Join-Path $base 'Zentella\ajustes.json'), '{"restore":false,"welcomed":true}') }

function Abrir($nombre, [string[]]$urls) {
  $perfil = Join-Path $base $nombre
  if ($nombre -eq 'Zentella') { $a = @('--perfil', "`"$perfil`"", '--url') + $urls }
  else { $a = @("--user-data-dir=`"$perfil`"", '--no-first-run', '--no-default-browser-check') + $urls }
  Start-Process -FilePath $navegadores[$nombre] -ArgumentList $a -PassThru
}

# Todos los procesos descendientes del que lanzó este script.
function Arbol([int]$raiz) {
  $todos = Get-CimInstance Win32_Process -Property ProcessId, ParentProcessId
  $hijos = @{}; foreach ($p in $todos) { $k = [int]$p.ParentProcessId; if (-not $hijos.ContainsKey($k)) { $hijos[$k] = @() }; $hijos[$k] += [int]$p.ProcessId }
  $vistos = New-Object 'System.Collections.Generic.HashSet[int]'; $cola = New-Object 'System.Collections.Generic.Queue[int]'; $cola.Enqueue($raiz)
  while ($cola.Count) { $x = $cola.Dequeue(); if ($vistos.Add($x) -and $hijos.ContainsKey($x)) { foreach ($h in $hijos[$x]) { $cola.Enqueue($h) } } }
  $vistos
}

# "Espacio de trabajo privado": la cifra del Administrador de tareas. No cuenta dos veces la memoria compartida.
function Memoria([int]$raiz) {
  $ids = Arbol $raiz; $suma = 0; $n = 0
  foreach ($p in Get-CimInstance Win32_PerfFormattedData_PerfProc_Process -Property IDProcess, WorkingSetPrivate, Name) {
    if ($p.Name -ne '_Total' -and $ids.Contains([int]$p.IDProcess)) { $suma += [double]$p.WorkingSetPrivate; $n++ }
  }
  [pscustomobject]@{ MB = [math]::Round($suma / 1MB, 1); Procesos = $n }
}

function Cerrar($proceso) {
  $ids = @(Arbol $proceso.Id)
  $proceso.Refresh(); if (-not $proceso.HasExited) { [void]$proceso.CloseMainWindow(); [void]$proceso.WaitForExit(6000) }
  foreach ($i in $ids) { Stop-Process -Id $i -Force -ErrorAction SilentlyContinue }
  Start-Sleep -Seconds 2
}

$servidor = New-Object System.Net.HttpListener
$servidor.Prefixes.Add("http://localhost:$Puerto/"); $servidor.Start()
$html = [Text.Encoding]::UTF8.GetBytes('<!doctype html><meta charset=utf-8><title>Medida</title><body style="background:#123;color:#fff"><h1>Medida</h1><script>requestAnimationFrame(()=>requestAnimationFrame(()=>fetch("/pintada"+location.search)))</script>')

# Cronometra desde que se lanza el programa hasta que la página avisa de que ya se ha pintado.
function Cronometrar($nombre) {
  $id = [guid]::NewGuid().ToString('N'); $reloj = [Diagnostics.Stopwatch]::StartNew()
  $p = Abrir $nombre @("http://localhost:$Puerto/?$id"); $ms = $null
  while ($reloj.Elapsed.TotalSeconds -lt 45 -and $null -eq $ms) {
    if (-not $script:pendiente) { $script:pendiente = $servidor.GetContextAsync() }
    if (-not $script:pendiente.Wait(500)) { continue }
    $c = $script:pendiente.Result; $script:pendiente = $null
    if ($c.Request.Url.AbsolutePath -eq '/pintada' -and $c.Request.Url.Query -eq "?$id") { $ms = $reloj.ElapsedMilliseconds }
    elseif ($c.Request.Url.AbsolutePath -eq '/') { $c.Response.ContentType = 'text/html'; $c.Response.OutputStream.Write($html, 0, $html.Length) }
    else { $c.Response.StatusCode = 404 }
    $c.Response.Close()
  }
  Cerrar $p; $ms
}

$filas = @(); $script:pendiente = $null
try {
  Write-Host "Preparación: primer arranque de cada navegador (no se mide)."
  foreach ($n in $navegadores.Keys) { $p = Abrir $n $Paginas; Start-Sleep -Seconds 40; Cerrar $p }
  $nombres = @($navegadores.Keys)
  for ($r = 1; $r -le $Repeticiones; $r++) {
    # El orden rota para que ninguno salga siempre beneficiado.
    for ($k = 0; $k -lt $nombres.Count; $k++) {
      $n = $nombres[($k + $r - 1) % $nombres.Count]
      $ms = Cronometrar $n
      $p = Abrir $n $Paginas; Start-Sleep -Seconds $Reposo; $m = Memoria $p.Id; Cerrar $p
      $filas += [pscustomobject]@{ Repeticion = $r; Navegador = $n; AperturaMs = $ms; MemoriaMB = $m.MB; Procesos = $m.Procesos }
      Write-Host ("{0}/{1} {2,-9} apertura {3} ms, memoria {4} MB en {5} procesos" -f $r, $Repeticiones, $n, $(if ($null -eq $ms) { 'sin dato' } else { $ms }), $m.MB, $m.Procesos)
    }
  }
}
finally {
  $servidor.Close()
  Remove-Item -Recurse -Force $base -ErrorAction SilentlyContinue
}

function Mediana($v) { $s = @($v | Where-Object { $null -ne $_ } | Sort-Object); if (-not $s.Count) { return $null }; $i = [math]::Floor($s.Count / 2); if ($s.Count % 2) { $s[$i] } else { ($s[$i - 1] + $s[$i]) / 2 } }
$filas | Export-Csv -NoTypeInformation -Encoding UTF8 $Salida
"`nMedianas de $Repeticiones repeticiones con $($Paginas.Count) pestañas, $Reposo s después de abrir:"
$filas | Group-Object Navegador | ForEach-Object {
  $t = $_.Group.AperturaMs | Where-Object { $null -ne $_ } | Measure-Object -Minimum -Maximum; $g = $_.Group.MemoriaMB | Measure-Object -Minimum -Maximum
  [pscustomobject]@{ Navegador = $_.Name; 'Apertura (ms)' = Mediana $_.Group.AperturaMs; 'Rango (ms)' = "$($t.Minimum)-$($t.Maximum)"; 'Memoria (MB)' = Mediana $_.Group.MemoriaMB; 'Rango (MB)' = "$($g.Minimum)-$($g.Maximum)" }
} | Format-Table -AutoSize
"Datos completos en $Salida. Si los rangos se solapan, la diferencia no es concluyente."
