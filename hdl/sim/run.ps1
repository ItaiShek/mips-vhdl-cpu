# Assembles the test programs with mipsasm, builds the design with GHDL and runs every scenario.
# Usage: hdl\sim\run.ps1 [-ClksPerBit 16] [-Scenario name]
param(
    [int]$ClksPerBit = 16,
    [string]$Scenario = '*'
)

# Not 'Stop': GHDL writes its reports to stderr, which some hosts turn into errors.
$ErrorActionPreference = 'Continue'

$sim = $PSScriptRoot
$hdl = Split-Path $sim
$root = Split-Path $hdl
$work = Join-Path $sim 'work\tb'
$mipsasm = Join-Path $root 'assembler\build\Release\mipsasm.exe'
$ghdlFlags = @('--std=08', '-fsynopsys', "--workdir=$work")

if (-not (Test-Path $mipsasm)) {
    throw "mipsasm.exe not found. Build the assembler first: cmake --build assembler/build --config Release"
}
New-Item -ItemType Directory -Force $work | Out-Null

$registers = @('$zero', '$at', '$v0', '$v1', '$a0', '$a1', '$a2', '$a3',
               '$t0', '$t1', '$t2', '$t3', '$t4', '$t5', '$t6', '$t7',
               '$s0', '$s1', '$s2', '$s3', '$s4', '$s5', '$s6', '$s7',
               '$t8', '$t9', '$k0', '$k1', '$gp', '$sp', '$fp', '$ra')

function Convert-Value([string]$text) {
    $negative = $text.StartsWith('-')
    $digits = $text.TrimStart('-')
    if ($digits -match '^0[xX]') {
        $value = [Convert]::ToInt64($digits.Substring(2), 16)
    } else {
        $value = [int64]$digits
    }
    if ($negative) { $value = -$value }
    return [uint32]($value -band 0xFFFFFFFFL)
}

# Every register that has no "# expect" line must read 0.
Get-ChildItem (Join-Path $sim 'programs\*.asm') | ForEach-Object {
    $name = $_.BaseName
    & $mipsasm --image $_.FullName -o (Join-Path $work "$name.hex")
    if ($LASTEXITCODE -ne 0) { throw "mipsasm failed on $($_.Name)" }

    $expected = New-Object 'uint32[]' 32
    foreach ($match in Select-String -Path $_.FullName -Pattern '^\s*#\s*expect\s+(\$\w+)\s*=\s*(\S+)') {
        $index = [array]::IndexOf($registers, $match.Matches[0].Groups[1].Value)
        if ($index -lt 0) { throw "$($_.Name):$($match.LineNumber): unknown register" }
        $expected[$index] = Convert-Value $match.Matches[0].Groups[2].Value
    }
    $lines = $expected | ForEach-Object { $_.ToString('X8') }
    [IO.File]::WriteAllLines((Join-Path $work "$name.exp"), [string[]]$lines)
}

$sources = Select-String -Path (Join-Path $hdl 'MIPS.qsf') -Pattern 'VHDL_FILE\s+(\S+)' |
    ForEach-Object { Join-Path $hdl $_.Matches[0].Groups[1].Value }

# Quartus reads the design as VHDL-93, so make sure it still analyzes that way.
$lint = Join-Path $sim 'work\lint93'
New-Item -ItemType Directory -Force $lint | Out-Null
& ghdl -a --std=93c -fsynopsys "--workdir=$lint" @sources
if ($LASTEXITCODE -ne 0) { throw 'VHDL-93 analysis failed' }

& ghdl -a @ghdlFlags @sources (Join-Path $sim 'tb_mips.vhd')
if ($LASTEXITCODE -ne 0) { throw 'GHDL analysis failed' }
& ghdl -e @ghdlFlags tb_mips
if ($LASTEXITCODE -ne 0) { throw 'GHDL elaboration failed' }

$failed = @()
$scenarios = Get-ChildItem (Join-Path $sim "scenarios\$Scenario.txt")
Push-Location $work
try {
    foreach ($file in $scenarios) {
        Write-Host "== $($file.BaseName)"
        & ghdl -r @ghdlFlags tb_mips "-gSCENARIO=$($file.FullName)" "-gCLKS_PER_BIT=$ClksPerBit" `
            --ieee-asserts=disable-at-0
        if ($LASTEXITCODE -ne 0) { $failed += $file.BaseName }
    }
} finally {
    Pop-Location
}

if ($failed.Count -gt 0) {
    Write-Host "FAILED: $($failed -join ', ')"
    exit 1
}
Write-Host "All $($scenarios.Count) scenarios passed"
