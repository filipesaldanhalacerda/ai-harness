#!/usr/bin/env node
// TOKEN GUARD — impede que valores crus de cor entrem em arquivos de UI.
// Roda como PreToolUse em Write/Edit. So atua se design/tokens.css existir.
// Arquivos isentos: o proprio tokens.css, mockups em design/, e configs de tema.

const fs = require("fs");
const path = require("path");

const TOKENS = path.join(process.cwd(), "design", "tokens.css");
const UI_EXT = /\.(css|scss|tsx|jsx|ts|js|vue|svelte|html|razor|cshtml)$/i;
const ISENTOS = [
  /design[\/\\]tokens\.css$/i,
  /design[\/\\].*\.html$/i,          // mockups da fase de design
  /tailwind\.config\./i,
  /theme\.(ts|js|json)$/i,
];

let raw = "";
process.stdin.on("data", (c) => (raw += c));
process.stdin.on("end", () => {
  const allow = () => process.exit(0);
  try {
    if (!fs.existsSync(TOKENS)) return allow();

    const p = JSON.parse(raw || "{}");
    const input = p.tool_input || p.toolInput || {};
    const file = input.file_path || input.path || "";
    if (!file || !UI_EXT.test(file)) return allow();
    if (ISENTOS.some((r) => r.test(file))) return allow();

    const texto = [input.content, input.new_string, input.new_str]
      .filter(Boolean)
      .join("\n");
    if (!texto) return allow();

    const achados = [];
    // hex de 3, 4, 6 ou 8 digitos
    for (const m of texto.matchAll(/#[0-9a-fA-F]{3,8}\b/g)) achados.push(m[0]);
    // rgb()/rgba()/hsl() com numeros literais
    for (const m of texto.matchAll(/\b(?:rgba?|hsla?)\([^)]*\d[^)]*\)/g)) {
      if (!m[0].includes("var(")) achados.push(m[0]);
    }

    const unicos = [...new Set(achados)].slice(0, 8);
    if (!unicos.length) return allow();

    const motivo =
      `TOKEN GUARD: valor de cor cru em ${path.basename(file)} -> ${unicos.join(", ")}.\n` +
      `Use var(--token) de design/tokens.css. Se a cor realmente nao existe no sistema, ` +
      `PARE: isso e uma decisao de design, nao de implementacao. Escale para o humano ` +
      `adicionar o token em design/tokens.css primeiro.`;

    process.stdout.write(
      JSON.stringify({
        hookSpecificOutput: {
          hookEventName: "PreToolUse",
          permissionDecision: "deny",
          permissionDecisionReason: motivo,
        },
      })
    );
    process.exit(0);
  } catch (_) {
    return allow();
  }
});
