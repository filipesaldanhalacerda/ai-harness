# AI-Harness v4.1

**Uma arquitetura de agentes autônomos para Claude Code: você descreve o produto, aprova o design, e assiste o sistema ser construído — dentro do orçamento e da identidade visual, com o agente testando no navegador o que ele mesmo criou.**

Montada só com peças consolidadas de mercado (nada reinventado) + ~200 linhas de travas próprias que não existem em lugar nenhum.

---

## Instalação (um comando)

```powershell
git clone https://github.com/filipesaldanhalacerda/ai-harness.git
cd ai-harness
.\instalar.ps1
```

O instalador **diagnostica** o que sua máquina já tem, **instala só o que falta**, cria seu projeto com as travas configuradas e gera um `COMECE-AQUI.md` com o passo a passo. Rodar duas vezes não quebra nada.

Só quer conferir a máquina sem alterar nada?

```powershell
.\instalar.ps1 -SoDiagnostico
```

> **Windows/PowerShell.** Se scripts estiverem bloqueados:
> `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`

---

## O fluxo (você intervém 2 vezes)

```
Prompt inicial
  ↓
Entrevista única — produto · DEPLOY (onde roda + teto R$/mês) · referências visuais
  ↓
Superdesign gera o Design System  →  ✋ você aprova
  ↓
GSD planeja (com /deep-research nas decisões técnicas)
  ↓
/goal executa fase a fase
  ├─ portão: build + testes passam
  ├─ portão: Playwright testa no NAVEGADOR REAL
  └─ portão: identidade visual (token-guard)
  ↓
Sistema pronto — dentro do orçamento (cost-guard)
```

---

## As camadas

| Camada | Peça | Origem |
|---|---|---|
| Loop autônomo | `/goal` + `/loop` + auto-continue | nativo do Claude Code |
| Fluxo de fases | [GSD](https://github.com/gsd-build/get-shit-done) — Opus planeja · Sonnet executa · Haiku revisa | ~59k ⭐ |
| Design system | [Superdesign](https://github.com/superdesigndev/superdesign-skill) + frontend-design oficial | mercado |
| Pesquisa técnica | `/deep-research` nativo + Context7 | nativo/oficial |
| Verificação real | Playwright MCP + Chrome DevTools MCP | oficial |
| Memória do código | [Graphify](https://github.com/safishamsi/graphify) — os agentes consultam o grafo | ~75k ⭐ |
| Memória de sessões | [claude-mem](https://github.com/thedotmack/claude-mem) *(opcional — ver Segurança)* | ~72k ⭐ |
| Observabilidade | [agents-observe](https://github.com/simple10/agents-observe) — tokens, custo, replay | plugin |
| **As leis** | `DEPLOY.md` · `STACK.md` · `budget.json` · `tokens.css` + 2 guards | **este repo** |

---

## As 4 leis (o diferencial deste harness)

Quatro arquivos que **o agente não consegue editar** (bloqueados via `permissions.deny`) e dois hooks que fiscalizam na prática:

| Lei | Arquivo | Quem fiscaliza |
|---|---|---|
| 1. Onde roda em produção + teto R$/mês | `DEPLOY.md` | **cost-guard** — bloqueia dependência incompatível com o alvo (ex.: Express num deploy Cloudflare Workers) |
| 2. Tecnologias permitidas | `STACK.md` | derivada da Lei 1 na entrevista |
| 3. Orçamento e dependências aprovadas | `.claude/budget.json` | **cost-guard** — bloqueia `npm install` de pacote fora da lista |
| 4. Identidade visual | `design/tokens.css` | **token-guard** — bloqueia cor crua (hex/rgb) em arquivo de UI |

**Por que a Lei 1 vem primeiro:** a entrevista pergunta ONDE o sistema vai rodar e quanto pode custar **antes** de escolher a stack — invertendo a ordem usual. O agente fica impedido, por hook, de construir algo que você não vai conseguir hospedar.

Referências de custo usadas na entrevista (2026): Railway ~US$ 10-15/mês (padrão dev solo) · Render free dorme em 15min · Cloudflare Workers + Neon/Supabase = US$ 0-20/mês · VPS Hetzner ~€4/mês.

---

## O cockpit (o que você assiste)

| Tela | Responde | Atualiza |
|---|---|---|
| `localhost:3000` | **o app nascendo** (dev server + hot reload) | instantâneo |
| `localhost:4981` | quem trabalha, tokens, custo, replay (agents-observe) | streaming |
| `graphify-out/graph.html` | anatomia do sistema (nós, módulos, dependências) | por commit |
| `graphify export callflow-html` | fluxos de chamada em diagramas Mermaid | sob demanda |
| Terminal | só decisões | raro |

---

## Estrutura do repositório

```
ai-harness/
├── instalar.ps1        # instalador idempotente (diagnóstico → instala → projeto → guia)
├── guards/
│   ├── cost-guard.js   # orçamento + compatibilidade com alvo de deploy
│   └── token-guard.js  # identidade visual
├── templates/
│   ├── CLAUDE.md       # as regras que o agente lê
│   ├── DEPLOY.md       # Lei 1 (template da entrevista)
│   ├── STACK.md        # Lei 2
│   ├── budget.json     # Lei 3
│   ├── tokens.css      # Lei 4 (preenchido pelo Superdesign)
│   └── settings.json   # permissões + hooks prontos
└── README.md
```

---

## Perguntas frequentes

**Preciso pagar algo além do Claude?**
Não para desenvolver. As peças são open-source ou nativas. O custo real é o consumo de tokens do plano Claude — os perfis de modelo do GSD (Opus só no planejamento) existem para segurar isso.

**Funciona no Mac/Linux?**
As peças sim (todas multiplataforma). O `instalar.ps1` é Windows; um `instalar.sh` equivalente está no roadmap.

**O agente pode gastar dinheiro sozinho?**
Não. `git push` e `npm install` pedem confirmação; dependência fora do orçamento é bloqueada por hook; serviço pago novo exige edição humana do `budget.json`.

**E se eu quiser parar tudo?**
`Esc` no terminal para a sessão. `git reset --hard` volta ao último commit. Cada fase do GSD commita atomicamente — você nunca perde mais que uma fase.

## Segurança

- **claude-mem é opcional e tem ressalva séria**: auditoria comunitária (fev/2026) classificou risco ALTO — API local na porta 37777 sem autenticação. O instalador só o oferece com aviso explícito. **Instale apenas em máquina pessoal**, nunca corporativa.
- Os guards deste repo rodam 100% local, sem rede, sem telemetria.
- `.env` está bloqueado para leitura do agente no `settings.json`.

## Créditos

Este harness **orquestra** projetos de terceiros — todo o mérito das peças é dos seus autores: [GSD](https://github.com/gsd-build/get-shit-done) (TÂCHES), [Graphify](https://github.com/safishamsi/graphify), [Superdesign](https://superdesign.dev), [agents-observe](https://github.com/simple10/agents-observe) (simple10), [claude-mem](https://github.com/thedotmack/claude-mem) (thedotmack), e as skills oficiais da Anthropic.

## Correções aprendidas em campo (v4.1.1)

- Hooks do agents-observe são registrados no `settings.json` do projeto apontando para o `hook.sh` real do plugin — no Windows os hooks do plugin não disparam sozinhos.
- Comandos de hook usam o **bash do Git** explicitamente (`bash` puro cai no WSL e falha em muitas máquinas).
- Eventos `PostToolBatch` e `UserPromptExpansion` ficam fora — versões atuais do Claude Code os rejeitam e **ignoram o arquivo inteiro** de settings.
- O painel exige **Docker Desktop aberto**.

## Licença

MIT — use, modifique, repasse.
