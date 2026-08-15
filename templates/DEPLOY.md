# DEPLOY — Lei nº 1 (preenchida na entrevista inicial, editada só pelo humano)

## Alvo de produção
<!-- ONDE este sistema vai rodar quando estiver pronto. Escolha UMA linha e apague as outras. -->
- [ ] Railway            — app full-stack com banco, ~R$ 55-85/mês (US$ 10-15)
- [ ] Render             — similar, free tier dorme 15min, pago a partir de US$ 7/mês
- [ ] Cloudflare Workers + Neon/Supabase — edge, R$ 0-110/mês, SEM processos persistentes
- [ ] VPS (Hetzner/DigitalOcean) — controle total, ~R$ 25-60/mês, você administra
- [ ] Vercel             — front/Next.js, funções serverless

## Teto mensal de produção
R$ ____/mês (tudo incluso: hospedagem, banco, e-mail, storage)

## Consequências (o agente DEVE obedecer)
1. A stack (STACK.md) só pode conter tecnologia que roda no alvo acima.
2. O cost-guard bloqueia dependência incompatível com o alvo automaticamente.
3. Serviço novo (banco extra, fila, e-mail pago) precisa caber no teto — senão, parar e perguntar.
