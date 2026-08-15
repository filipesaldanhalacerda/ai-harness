# Leis do projeto (harness v4.1)

## As 4 leis — arquivos que VOCÊ NÃO PODE EDITAR (só o humano)
1. `DEPLOY.md`          — onde roda em produção e teto mensal
2. `STACK.md`           — tecnologias permitidas
3. `.claude/budget.json`— orçamento e dependências aprovadas
4. `design/tokens.css`  — identidade visual

## Ordem obrigatória em projeto novo
1. ENTREVISTA: pergunte (a) o que é o produto, (b) ONDE roda em produção e teto R$/mês → preencha proposta de DEPLOY.md e espere aprovação, (c) referências visuais.
2. DESIGN: use Superdesign para gerar o design system. Espere aprovação humana antes de qualquer código.
3. STACK: derive STACK.md do DEPLOY.md aprovado. Tecnologia incompatível com o alvo é proibida.
4. Só então: /gsd:new-project e fases.

## Regras de execução
- Consulte `graphify query "<pergunta>"` ANTES de grep/glob amplo ou reler arquivos um a um.
- Doc de biblioteca? Context7, não memória.
- Decisão de produto sem resposta: escolha a opção mais simples e anote em DECISOES-PENDENTES.md. NÃO pare para perguntar.
- Fase concluída = build ok + testes ok + testes Playwright do fluxo principal passando.

## Comandos bash
- NUNCA use `cd` combinado com `git` (ex.: `cd X && git status`). Você já está na raiz.
- Evite chaves `{}` em comandos.
- `git push` sempre pergunta ao humano.
