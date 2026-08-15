# =====================================================================
#  AI-HARNESS v4.1 — instalador
#  Uso:
#    .\instalar.ps1                          -> diagnostico + instala + cria projeto
#    .\instalar.ps1 -SoDiagnostico           -> so mostra o que tem/falta
#    .\instalar.ps1 -Projeto "C:\caminho"    -> pula pergunta do projeto
#  Idempotente: rodar de novo nao quebra nada.
# =====================================================================
param(
  [switch]$SoDiagnostico,
  [string]$Projeto = ""
)
$ErrorActionPreference = "SilentlyContinue"
$repo = $PSScriptRoot

function Tem($cmd) { return [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }
function Ok($t)    { Write-Host ("  [OK]    " + $t) -ForegroundColor Green }
function Falta($t) { Write-Host ("  [FALTA] " + $t) -ForegroundColor Red }
function Passo($t) { Write-Host ""; Write-Host ("==> " + $t) -ForegroundColor Cyan }

# ---------------------------------------------------------------- 1. DIAGNOSTICO
Passo "Diagnostico da maquina"
$temNode   = Tem "node";     if ($temNode)   { Ok "Node.js $(node -v)" }        else { Falta "Node.js" }
$temGit    = Tem "git";      if ($temGit)    { Ok "Git" }                        else { Falta "Git" }
$temUv     = Tem "uv";       if ($temUv)     { Ok "uv" }                         else { Falta "uv (para o Graphify)" }
$temClaude = Tem "claude";   if ($temClaude) { Ok "Claude Code" }                else { Falta "Claude Code" }
$temGsd    = Test-Path "$HOME\.claude\get-shit-done"
if ($temGsd) { Ok "GSD (get-shit-done)" } else { Falta "GSD" }
$temGraph  = Tem "graphify"; if ($temGraph)  { Ok "Graphify" }                   else { Falta "Graphify" }
$temObs    = Test-Path "$HOME\.claude\plugins\*agents-observe*"
if ($temObs) { Ok "agents-observe" } else { Falta "agents-observe (painel)" }
$temSd     = (Test-Path "$HOME\.claude\skills\superdesign") -or (Test-Path "$HOME\.agents\skills\superdesign")
if ($temSd) { Ok "Superdesign" } else { Falta "Superdesign" }

if ($SoDiagnostico) { Write-Host ""; Write-Host "Diagnostico concluido (nada foi alterado)."; exit 0 }

# ---------------------------------------------------------------- 2. BASE VIA WINGET
Passo "Instalando o que falta (base)"
if (-not $temNode) { winget install OpenJS.NodeJS.LTS --silent --accept-package-agreements --accept-source-agreements }
if (-not $temGit)  { winget install Git.Git           --silent --accept-package-agreements --accept-source-agreements }
if (-not $temUv)   { winget install astral-sh.uv      --silent --accept-package-agreements --accept-source-agreements }

# recarrega PATH desta sessao
$env:Path = [Environment]::GetEnvironmentVariable("Path","Machine") + ";" +
            [Environment]::GetEnvironmentVariable("Path","User")

if (-not (Tem "node")) { Write-Host "Node nao encontrado apos instalar. Feche e reabra o PowerShell e rode o instalador de novo." -ForegroundColor Yellow; exit 1 }

# ---------------------------------------------------------------- 3. FERRAMENTAS DO HARNESS
Passo "Claude Code"
if (-not (Tem "claude")) { npm install -g @anthropic-ai/claude-code }

Passo "GSD (fluxo de fases)"
if (-not $temGsd) { npx --yes get-shit-done-cc@latest }

Passo "Graphify (grafo do sistema)"
if (-not (Tem "graphify")) {
  uv tool install graphifyy
  uv tool update-shell
  $env:Path = "$HOME\.local\bin;" + $env:Path
}
if (Tem "graphify") { graphify install | Out-Null; Ok "skill do Graphify registrada" }

Passo "MCPs de navegador (o agente testa o que constroi)"
claude mcp add playwright     -s user -- npx "@playwright/mcp@latest"     2>$null
claude mcp add chrome-devtools -s user -- npx "chrome-devtools-mcp@latest" 2>$null
Ok "Playwright MCP + Chrome DevTools MCP"

Passo "Superdesign (design system)"
if (-not $temSd) { npx --yes skills add superdesigndev/superdesign-skill }

Passo "claude-mem (memoria entre sessoes) — OPCIONAL"
Write-Host "  AVISO: auditoria de seguranca classificou risco ALTO se exposto em rede." -ForegroundColor Yellow
Write-Host "  Instale APENAS em maquina pessoal. Nunca em maquina de empresa." -ForegroundColor Yellow
$r = Read-Host "  Esta e uma maquina PESSOAL e voce quer memoria entre sessoes? (s/N)"
if ($r -eq "s") { npx --yes claude-mem install }

# ---------------------------------------------------------------- 4. PLUGINS (dentro do claude — interativo)
Passo "Plugins do Claude Code"
$pluginsOk = $temObs
if (-not $pluginsOk) {
  Write-Host @"
  Os plugins sao instalados DENTRO do claude (tela interativa).
  Abra outro terminal, digite  claude  e cole UMA LINHA POR VEZ:

    /plugin marketplace add anthropics/claude-plugins-official
    /plugin install frontend-design@claude-plugins-official
    /plugin install code-review@claude-plugins-official
    /plugin install security-guidance@claude-plugins-official
    /plugin install context7@claude-plugins-official
    /plugin marketplace add simple10/agents-observe
    /plugin install agents-observe

  Em cada tela, escolha:  Install for you (user scope)
"@ -ForegroundColor Yellow
}

# ---------------------------------------------------------------- 5. PROJETO
Passo "Setup do projeto"
if (-not $Projeto) { $Projeto = Read-Host "  Caminho completo do projeto (ex: C:\Users\voce\Desktop\meu-app). ENTER para pular" }
if ($Projeto) {
  New-Item -ItemType Directory -Force $Projeto | Out-Null
  New-Item -ItemType Directory -Force "$Projeto\.claude\hooks" | Out-Null
  New-Item -ItemType Directory -Force "$Projeto\design\referencias" | Out-Null

  Copy-Item "$repo\guards\cost-guard.js"  "$Projeto\.claude\hooks\" -Force
  Copy-Item "$repo\guards\token-guard.js" "$Projeto\.claude\hooks\" -Force
  if (-not (Test-Path "$Projeto\.claude\settings.json")) { Copy-Item "$repo\templates\settings.json" "$Projeto\.claude\" }
  if (-not (Test-Path "$Projeto\.claude\budget.json"))   { Copy-Item "$repo\templates\budget.json"   "$Projeto\.claude\" }
  foreach ($f in "CLAUDE.md","DEPLOY.md","STACK.md") {
    if (-not (Test-Path "$Projeto\$f")) { Copy-Item "$repo\templates\$f" "$Projeto\" }
  }
  if (-not (Test-Path "$Projeto\design\tokens.css")) { Copy-Item "$repo\templates\tokens.css" "$Projeto\design\" }

  # --- hooks do agents-observe no settings do projeto (necessario no Windows) ---
  $gitbash = "C:\Program Files\Git\bin\bash.exe"
  if (-not (Test-Path $gitbash)) { $gitbash = "C:\Program Files (x86)\Git\bin\bash.exe" }
  $obsHook = Get-ChildItem "$HOME\.claude\plugins" -Recurse -Filter "hook.sh" -EA 0 |
             Where-Object FullName -match "observe" | Select-Object -First 1 -Expand FullName
  if ($obsHook -and (Test-Path $gitbash)) {
    $obsUnix = $obsHook -replace '\\','/'
    $sf = "$Projeto\.claude\settings.json"
    $sj = Get-Content $sf -Raw | ConvertFrom-Json
    if (-not $sj.hooks) { $sj | Add-Member hooks ([pscustomobject]@{}) }
    # eventos suportados (PostToolBatch e UserPromptExpansion ficam FORA: versoes atuais rejeitam)
    $eventos = "PostToolUse","Stop","UserPromptSubmit","SessionStart","SessionEnd",
               "SubagentStart","SubagentStop","PostToolUseFailure","Notification","PreCompact"
    foreach ($ev in $eventos) {
      $cmd = "`"$gitbash`" `"$obsUnix`" $ev"
      $entrada = [pscustomobject]@{ matcher = ""; hooks = @([pscustomobject]@{ type = "command"; command = $cmd }) }
      if ($sj.hooks.PSObject.Properties.Name -contains $ev) {
        $ja = @($sj.hooks.$ev) | Where-Object { $_.hooks.command -match "observe|hook\.sh" }
        if (-not $ja) { $sj.hooks.$ev = @($sj.hooks.$ev) + $entrada }
      } else {
        $sj.hooks | Add-Member $ev @($entrada)
      }
    }
    $sj | ConvertTo-Json -Depth 12 | Set-Content $sf -NoNewline
    Ok "hooks do agents-observe registrados no projeto (via bash do Git)"
  } elseif (-not (Test-Path $gitbash)) {
    Write-Host "  AVISO: bash do Git nao encontrado - painel agents-observe nao recebera eventos." -ForegroundColor Yellow
  } else {
    Write-Host "  AVISO: plugin agents-observe ainda nao instalado - rode o instalador de novo apos instalar o plugin no claude." -ForegroundColor Yellow
  }

  foreach ($l in ".claude/events.jsonl","graphify-out/cost.json","node_modules/",".env") {
    $gi = "$Projeto\.gitignore"
    if (-not (Test-Path $gi) -or -not (Select-String -Path $gi -Pattern ([regex]::Escape($l)) -Quiet)) { Add-Content $gi $l }
  }
  if (-not (Test-Path "$Projeto\.git")) { git -C $Projeto init -q }

  # ------------------------------------------------------------- 6. COMECE-AQUI
  $guia = @"
# COMECE AQUI — seu harness esta pronto

## Passo a passo
1. Abra o projeto:        code "$Projeto"
2. No terminal do VS Code: claude
   (primeira vez: faca o login que ele pedir)
3. Se ainda nao instalou os plugins, cole as linhas que o instalador mostrou.
4. Cole seu PROMPT INICIAL descrevendo o produto.
   O agente vai te entrevistar sobre:
   - o que e o produto e para quem
   - ONDE vai rodar em producao + teto R$/mes  -> vira DEPLOY.md (Lei 1)
   - referencias visuais                        -> Superdesign gera o design system
5. Aprove o design no canvas.
6. Digite:  /gsd:new-project   e depois siga com  /gsd:go
7. Va viver sua vida. O harness trabalha.

## Acompanhe (Docker Desktop precisa estar aberto para o painel)
- http://localhost:3000   -> seu app nascendo (quando o dev server subir)
- http://localhost:4981   -> agentes, tokens e custo (agents-observe)
- graphify-out\graph.html -> anatomia do sistema (regenera a cada commit)

## As 4 leis (so VOCE edita)
DEPLOY.md | STACK.md | .claude\budget.json | design\tokens.css

## Comandos uteis
graphify .              -> reindexar o grafo
graphify hook install   -> reindexar sozinho a cada commit
/gsd:progress           -> onde o projeto esta
"@
  [IO.File]::WriteAllText("$Projeto\COMECE-AQUI.md", $guia, (New-Object Text.UTF8Encoding $false))

  Write-Host ""
  Write-Host "=====================================================" -ForegroundColor Green
  Write-Host " PRONTO. Leia: $Projeto\COMECE-AQUI.md" -ForegroundColor Green
  Write-Host "=====================================================" -ForegroundColor Green
  Get-Content "$Projeto\COMECE-AQUI.md"
} else {
  Write-Host "  Nenhum projeto criado (voce pode rodar de novo com -Projeto)." -ForegroundColor Yellow
}
