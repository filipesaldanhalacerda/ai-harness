#!/usr/bin/env node
// COST GUARD v2 — duas travas em uma:
// 1) Bloqueia instalacao de dependencia fora do orcamento (.claude/budget.json)
// 2) Bloqueia dependencia incompativel com o alvo de deploy (DEPLOY.md)
// Roda como PreToolUse hook em Bash. Sem budget.json, nao bloqueia nada.

const fs = require("fs");
const path = require("path");

const CWD = process.cwd();
const BUDGET = path.join(CWD, ".claude", "budget.json");
const DEPLOY = path.join(CWD, "DEPLOY.md");

// dependencias que exigem processo persistente / socket / filesystem gravavel
// e portanto NAO rodam em edge/serverless (Cloudflare Workers, Vercel Edge)
const INCOMPATIVEL_EDGE = [
  "express", "fastify", "koa", "hapi", "socket.io", "ws",
  "node-cron", "bull", "bullmq", "agenda", "pm2",
  "sqlite3", "better-sqlite3", "level",
  "puppeteer", "playwright", "sharp", "canvas", "bcrypt",
];

let raw = "";
process.stdin.on("data", (c) => (raw += c));
process.stdin.on("end", () => {
  const allow = () => process.exit(0);
  const deny = (msg) => {
    console.log(JSON.stringify({
      hookSpecificOutput: {
        hookEventName: "PreToolUse",
        permissionDecision: "deny",
        permissionDecisionReason: msg,
      },
    }));
    process.exit(0);
  };

  try {
    const payload = JSON.parse(raw || "{}");
    const cmd = String(
      payload.tool_input?.command || payload.toolInput?.command || ""
    );
    if (!cmd) return allow();

    const m = cmd.match(
      /\b(?:npm\s+(?:i|install|add)|pnpm\s+add|yarn\s+add|bun\s+add|pip\s+install|dotnet\s+add\s+package|cargo\s+add|go\s+get)\s+(.+)/
    );
    if (!m) return allow();

    const pacotes = m[1]
      .split(/\s+/)
      .filter((p) => p && !p.startsWith("-"))
      .map((p) => p.replace(/@[\^~]?[\d.].*$/, "").toLowerCase());
    if (!pacotes.length) return allow();

    // ---- trava 1: alvo de deploy ----
    if (fs.existsSync(DEPLOY)) {
      const alvo = fs.readFileSync(DEPLOY, "utf8").toLowerCase();
      const ehEdge =
        alvo.includes("cloudflare workers") ||
        alvo.includes("vercel edge") ||
        alvo.includes("deno deploy");
      if (ehEdge) {
        const ruim = pacotes.find((p) => INCOMPATIVEL_EDGE.includes(p));
        if (ruim)
          return deny(
            `COST-GUARD: "${ruim}" exige processo persistente e o alvo de deploy (DEPLOY.md) e edge/serverless. ` +
            `Use alternativa compativel (ex: Hono no lugar de Express, Neon/D1 no lugar de SQLite) ou mude o DEPLOY.md com o humano.`
          );
      }
    }

    // ---- trava 2: orcamento ----
    if (!fs.existsSync(BUDGET)) return allow();
    const budget = JSON.parse(fs.readFileSync(BUDGET, "utf8"));
    const aprovadas = new Set(
      (budget.dependencias_aprovadas || []).map((d) => String(d).toLowerCase())
    );
    if (!aprovadas.size) return allow(); // orcamento sem lista = tudo liberado

    const fora = pacotes.filter((p) => !aprovadas.has(p));
    if (fora.length)
      return deny(
        `COST-GUARD: dependencia(s) fora do orcamento aprovado: ${fora.join(", ")}. ` +
        `Se for essencial, adicione em .claude/budget.json > dependencias_aprovadas (somente o humano edita) e rode de novo.`
      );

    return allow();
  } catch {
    return allow(); // guard nunca derruba o fluxo por erro proprio
  }
});
