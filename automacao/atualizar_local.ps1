# Atualiza a base SES/SUSEP a partir do seu PC e publica no GitHub.
# Uso (dentro da pasta automacao):
#   .\atualizar_local.ps1                 coleta o que falta + processa + publica
#   .\atualizar_local.ps1 -Forcar         rebaixa todas as 84 consultas (demora)
#   .\atualizar_local.ps1 -PeriodoIni 202607 -PeriodoFim 202609 -Lobs Garantia
#   .\atualizar_local.ps1 -PeriodoIni 202607 -PeriodoFim 202609 -Lobs Garantia -SemPush
#   .\atualizar_local.ps1 -SemPush         so coleta e processa, nao envia ao GitHub
param(
    [switch]$Forcar,
    [switch]$Headless,
    [switch]$SemPush,
    [string]$PeriodoIni = "",
    [string]$PeriodoFim = "",
    [string]$Lobs = ""
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

$py = "..\.venv\Scripts\python.exe"
if (-not (Test-Path $py)) { Write-Host "ERRO: .venv nao encontrado em $py"; exit 1 }

$argsList = @("pipeline.py")
if ($PeriodoIni -ne "") {
    $argsList += @("periodo", "--periodo-ini", $PeriodoIni, "--periodo-fim", $PeriodoFim)
    if ($Lobs -ne "") { $argsList += @("--lobs", $Lobs) }
} else {
    $argsList += "atualizar"
    if ($Forcar) { $argsList += "--forcar" }
}
if ($Headless) { $argsList += "--headless" }

Write-Host ">> executando: $py $($argsList -join ' ')" -ForegroundColor Cyan
& $py @argsList
$code = $LASTEXITCODE
if ($code -ne 0) { Write-Host "Pipeline terminou com codigo $code (veja as linhas acima)." -ForegroundColor Yellow }

if ($SemPush) { Write-Host ">> -SemPush: nada foi enviado ao GitHub."; exit $code }

# Publica o que foi gerado. O git roda da raiz do repositorio (pasta pai de automacao).
Push-Location ..
try {
    $ErrorActionPreference = "Continue"
    & git -c gc.auto=0 add data/raw data/atualizacoes data/snapshots data/runs 2>$null
    & git -c gc.auto=0 diff --cached --quiet 2>$null
    if ($LASTEXITCODE -ne 0) {
        $stamp = Get-Date -Format "yyyy-MM-dd HH:mm"
        & git -c gc.auto=0 commit -m "dados: atualizacao local $stamp"
        & git -c gc.auto=0 pull --no-rebase --autostash origin main
        & git -c gc.auto=0 push origin main
        if ($LASTEXITCODE -eq 0) { Write-Host ">> publicado no GitHub. O app atualiza em ~1 minuto." -ForegroundColor Green }
        else { Write-Host ">> push falhou; resolva o git e rode git push manualmente." -ForegroundColor Yellow }
    } else {
        Write-Host ">> nada novo para commitar."
    }
} finally {
    Pop-Location
}
exit $code
