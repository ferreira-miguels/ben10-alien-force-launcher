# Uso (chamado pelo RecompLauncher):
#   Ben10.bat prepare "game=C:\disco.iso" ["textures=C:\pacote.zip"] ["pnach=C:\wide.pnach"]
#   Ben10.bat play [scale=1..4] [tex=original|hd] [buttons=xbox|playstation]
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'

$Commit    = 'b8745d8818f5597b5557bf4afaef3bc7726a7c22'   # ps2-native-recomp
$TexCommit = '350862b'                                    # repositorio das texturas (botoes Xbox)
$XboxFiles = '2717a17589efbbfb-d4bbc1521a6d263c-00002213.png',
             'dcbd03bb1a2b4f9c-88175cd36c1eda8e-00001dd3.png'

$modo = $args[0]
$op = @{}
foreach ($a in ($args | Select-Object -Skip 1)) { $k, $v = "$a" -split '=', 2; $op[$k] = $v }

$Data = $env:RECOMPLAUNCHER_DATA
if (-not $Data) { $Data = Join-Path $PSScriptRoot 'recompdata' }
$Pad   = $env:RECOMPLAUNCHER_PAD
$Motor = Join-Path $Data 'engine'
$Tex   = Join-Path $Data 'textures'
$Saves = Join-Path $Data 'saves'
$Jogo  = Join-Path $Motor 'games\ben10'
$Play  = Join-Path $Jogo 'play.txt'
$Log   = Join-Path $Data 'build.log'
New-Item -ItemType Directory -Force $Data, $Saves | Out-Null

function Progresso($n, $texto) { [Console]::Out.WriteLine("progress $n $texto") }
function Aspas([string]$s) { "'" + $s.Replace('\', '/').Replace("'", "'\''") + "'" }
function Baixar($url, $destino) { Invoke-WebRequest $url -OutFile $destino -UseBasicParsing }
function Rodar-Bash([string]$comando) {
    $ErrorActionPreference = 'Continue'
    & "$Motor\tools\portable\mingit\usr\bin\bash.exe" -c $comando 2>&1 | ForEach-Object {
        $l = "$_"
        Add-Content $Log $l
        [Console]::Out.WriteLine($l)
        if ($l -match '^== \[(\d)/6\]\s*(.*)') { Progresso (0.2 + 0.1 * $Matches[1]) "Compilando: $($Matches[2])" }
    }
    if ($LASTEXITCODE -ne 0) { throw "A compilacao falhou. Veja $Log" }
}

function Preparar-Texturas([string]$zip) {
    $hd = Join-Path $Tex 'hd-ps'
    $marca = Join-Path $Tex 'pacote.txt'
    $id = "$((Get-Item -LiteralPath $zip).Length)"
    if ((Test-Path $marca) -and (Get-Content $marca) -eq $id) { return }
    Progresso 0.92 'Extraindo as texturas HD'
    $tmp = Join-Path $Tex 'tmp'
    Remove-Item $tmp, $hd, (Join-Path $Tex 'hd-xbox'), $marca -Recurse -Force -ErrorAction SilentlyContinue
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($zip, $tmp)
    $rep = Get-ChildItem $tmp -Directory -Recurse -Filter replacements | Select-Object -First 1
    if (-not $rep) { throw 'O zip nao tem uma pasta "replacements".' }
    New-Item -ItemType Directory -Force $hd | Out-Null
    Move-Item $rep.FullName (Join-Path $hd 'replacements')
    Remove-Item $tmp -Recurse -Force
    Set-Content $marca $id
}

function Preparar-Botoes {
    $so = Join-Path $Tex 'xbox-only\replacements'
    New-Item -ItemType Directory -Force $so | Out-Null
    foreach ($f in $XboxFiles) {
        if (-not (Test-Path "$so\$f")) {
            Baixar "https://raw.githubusercontent.com/Atreus171/Ben10-Alien-Force-PS2-HD-Textures/$TexCommit/extras/buttons-xbox/$f" "$so\$f.part"
            Move-Item "$so\$f.part" "$so\$f"
        }
    }
    # HD + Xbox: os mesmos arquivos do pacote HD (hardlink, sem ocupar espaco) com os dois botoes trocados
    $hd = Join-Path $Tex 'hd-ps\replacements'
    $hx = Join-Path $Tex 'hd-xbox\replacements'
    if ((Test-Path $hd) -and -not (Test-Path "$Tex\hd-xbox\ok")) {
        New-Item -ItemType Directory -Force $hx | Out-Null
        foreach ($a in Get-ChildItem $hd -File) {
            $d = Join-Path $hx $a.Name
            if (Test-Path $d) { continue }
            if ($XboxFiles -contains $a.Name) { Copy-Item "$so\$($a.Name)" $d; continue }
            try { New-Item -ItemType HardLink -Path $d -Target $a.FullName | Out-Null }
            catch { Copy-Item $a.FullName $d }
        }
        Set-Content "$Tex\hd-xbox\ok" 'ok'
    }
}

function Preparar {
    $versao = $Commit
    if ($op.pnach) { $versao += (Get-FileHash -LiteralPath $op.pnach).Hash }
    $marca = Join-Path $Data 'build.ok'

    if ((Test-Path $Play) -and (Test-Path $marca) -and (Get-Content $marca) -eq $versao) {
        Progresso 0.9 'Jogo ja compilado'
    } else {
        if (-not $op.game) { throw 'Escolha o ISO do jogo.' }
        Remove-Item $marca, $Play, $Log -Force -ErrorAction SilentlyContinue
        $feito = Join-Path $Motor 'fonte.txt'
        if (-not ((Test-Path $feito) -and (Get-Content $feito) -eq $Commit)) {
            Progresso 0.02 'Baixando o recompilador'
            Baixar "https://github.com/exoteric33/ps2-native-recomp/archive/$Commit.zip" "$Data\motor.zip"
            Expand-Archive "$Data\motor.zip" "$Data\motor-tmp" -Force
            New-Item -ItemType Directory -Force $Motor | Out-Null
            Copy-Item "$Data\motor-tmp\*\*" $Motor -Recurse -Force
            Remove-Item "$Data\motor.zip", "$Data\motor-tmp" -Recurse -Force
            Set-Content $feito $Commit
        }
        Progresso 0.08 'Baixando as ferramentas de compilacao'
        & powershell -NoProfile -ExecutionPolicy Bypass -File "$Motor\scripts\portable.ps1"
        if ($LASTEXITCODE -ne 0) { throw 'Falha ao baixar as ferramentas.' }
        . "$Motor\tools\portable\env.ps1" -Quiet
        $ErrorActionPreference = 'Stop'

        Progresso 0.18 'Preparando as bibliotecas'
        Rodar-Bash "$(Aspas "$Motor\scripts\setup.sh") --native-only"
        $extra = '--widescreen'
        if ($op.pnach) { $extra = "--pnach $(Aspas $op.pnach) --pnach-section 'Widescreen 16:9'" }
        Rodar-Bash "$(Aspas "$Motor\scripts\port.sh") ben10 $(Aspas $op.game) --native-only $extra"

        $m = Select-String -Path $Log -Pattern '^Play it natively:\s+(.*)$' | Select-Object -Last 1
        if (-not $m) { throw "Compilou, mas nao achei o comando para jogar. Veja $Log" }
        # o memory card vai para recompdata\saves
        $linha = $m.Matches[0].Groups[1].Value.Replace('--memcard games/ben10/ben10.ps2', '--memcard ../saves/ben10.ps2')
        Set-Content $Play $linha -Encoding ASCII
        Set-Content $marca $versao
    }

    if ($op.textures) { Preparar-Texturas $op.textures }
    try { Preparar-Botoes } catch { Write-Host "Aviso: botoes Xbox indisponiveis: $($_.Exception.Message)" }
    Progresso 1 'Pronto'
}

function Jogar {
    if (-not (Test-Path $Play)) { throw 'O jogo ainda nao foi preparado.' }
    . "$Motor\tools\portable\env.ps1" -Quiet
    $ErrorActionPreference = 'Stop'
    $env:PS2_SCALE = if ($op.scale) { $op.scale } else { '2' }

    $hd = $op.tex -ne 'original' -and (Test-Path "$Tex\hd-ps\replacements")
    $botoes = if ($op.buttons) { $op.buttons } elseif ($Pad) { $Pad } else { 'playstation' }
    $pacote = $null
    if ($botoes -eq 'xbox') {
        $pacote = if ($hd) { "$Tex\hd-xbox\replacements" } else { "$Tex\xbox-only\replacements" }
    } elseif ($hd) { $pacote = "$Tex\hd-ps\replacements" }
    if ($pacote -and (Test-Path $pacote)) { $env:PS2_TEX_PACK = $pacote }

    $env:PATH += ";$Motor\tools\portable\llvm-mingw\bin"
    $ErrorActionPreference = 'Continue'
    & "$Motor\tools\portable\mingit\usr\bin\bash.exe" -c "cd $(Aspas $Motor) && $(Get-Content $Play -Raw)"
    exit $LASTEXITCODE
}

try {
    switch ($modo) {
        'prepare' { Preparar }
        'play'    { Jogar }
        default   { throw 'Abra este jogo pelo RecompLauncher.' }
    }
} catch {
    Write-Host "ERRO: $($_.Exception.Message)"
    exit 1
}
