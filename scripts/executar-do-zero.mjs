// Execução reproduzível do início ao fim, em ambiente LIMPO:
//   1. derruba o container e APAGA o volume (banco vazio)
//   2. sobe PostgreSQL 18 (docker-compose.yml) e espera ficar saudável
//   3. Prisma 7.10: generate, migrate deploy (DDL) e migrate status
//   4. seeds de domínio + ADMIN (prisma db seed) e carga de teste (sql/dml/dados-teste.sql)
//   5. roda a carga de teste de novo e confere que nada duplicou (idempotência)
//   6. verificação: contagens, integridade, CHECKs e triggers (scripts/verificacao.sql)
//   7. exporta o DDL final do banco (pg_dump --schema-only) para sql/ddl/schema-completo.sql
// Tudo o que aparece no terminal também vai para evidencias/execucao-do-zero.log.
//
// Uso: npm run db:do-zero   (precisa do Docker rodando e de `npm install`)

import { spawnSync } from "node:child_process"
import { mkdirSync, writeFileSync, appendFileSync, readFileSync } from "node:fs"
import { dirname, join } from "node:path"
import { fileURLToPath } from "node:url"

const raiz = join(dirname(fileURLToPath(import.meta.url)), "..")
const logPath = join(raiz, "evidencias", "execucao-do-zero.log")
const ddlPath = join(raiz, "sql", "ddl", "schema-completo.sql")
mkdirSync(dirname(logPath), { recursive: true })
mkdirSync(dirname(ddlPath), { recursive: true })
writeFileSync(logPath, "")

const CONTAINER = "csds-postgres"
// Chama a CLI do Prisma pelo node (sem shell), igual no Windows, Linux e macOS.
const PRISMA = process.execPath
const PRISMA_CLI = join(raiz, "node_modules", "prisma", "build", "index.js")
const env = {
  ...process.env,
  DATABASE_URL: process.env.DATABASE_URL_DO_ZERO ?? "postgresql://csds:csds@localhost:5433/csds?schema=public",
  ADMIN_NOME: "Administrador do Sistema",
  ADMIN_EMAIL: "admin@teste.csds.local",
  ADMIN_SENHA: "Teste@123",
  NO_COLOR: "1",
  PRISMA_HIDE_UPDATE_MESSAGE: "1",
  FORCE_COLOR: "0",
}

const semAnsi = (s) => s.replace(/\x1b\[[0-9;]*[A-Za-z]/g, "")
const log = (texto = "") => {
  process.stdout.write(texto + "\n")
  // O log vai para o repositório: troca o caminho local da pasta por "." .
  appendFileSync(logPath, semAnsi(texto).split(raiz).join(".") + "\n")
}

let etapa = 0
function rodar(titulo, comando, args, { entrada, capturar = false } = {}) {
  etapa += 1
  log(`\n### ${etapa}. ${titulo}`)
  const exibido = comando === PRISMA ? ["prisma", ...args.slice(1)] : [comando, ...args]
  log(`$ ${exibido.join(" ")}`)
  const inicio = Date.now()
  const r = spawnSync(comando, args, {
    cwd: raiz,
    env,
    input: entrada,
    encoding: "utf8",
    maxBuffer: 64 * 1024 * 1024,
  })
  const saida = `${r.stdout ?? ""}${r.stderr ?? ""}`.trimEnd()
  if (!capturar && saida) log(saida)
  log(`-> código de saída ${r.status} (${((Date.now() - inicio) / 1000).toFixed(1)}s)`)
  if (r.status !== 0) {
    if (capturar && saida) log(saida)
    log("\nFALHOU. Execução interrompida.")
    process.exit(r.status ?? 1)
  }
  return r.stdout ?? ""
}

const psql = (titulo, sql, extra = []) =>
  rodar(titulo, "docker", ["exec", "-i", CONTAINER, "psql", "-U", "csds", "-d", "csds", "-v", "ON_ERROR_STOP=1", ...extra], { entrada: sql })

log("Execução reproduzível do banco CSDS (PostgreSQL 18 + Prisma 7.10)")
log(`Início: ${new Date().toISOString()}`)

log(`node ${process.version}`)
rodar("Versão do Docker", "docker", ["version", "--format", "client {{.Client.Version}} / server {{.Server.Version}}"])
rodar("Ambiente limpo: remove container e volume", "docker", ["compose", "down", "-v", "--remove-orphans"])
rodar("Sobe PostgreSQL 18 e espera o healthcheck", "docker", ["compose", "up", "-d", "--wait"])
psql("Confere a versão do servidor", "SHOW server_version;")
rodar("Versão do Prisma", PRISMA, [PRISMA_CLI, "--version"])
rodar("Gera o Prisma Client", PRISMA, [PRISMA_CLI, "generate"])
rodar("DDL: aplica as migrations", PRISMA, [PRISMA_CLI, "migrate", "deploy"])
rodar("Status das migrations", PRISMA, [PRISMA_CLI, "migrate", "status"])
rodar("Schema do Prisma bate com o banco (migrate diff deve sair vazio)", PRISMA, [
  PRISMA_CLI, "migrate", "diff", "--from-config-datasource", "--to-schema", "prisma/schema.prisma", "--exit-code",
])
rodar("DML: domínios + usuário ADMIN (prisma db seed)", PRISMA, [PRISMA_CLI, "db", "seed"])
rodar("DML: dados de teste (sql/dml/dados-teste.sql)", PRISMA, [PRISMA_CLI, "db", "execute", "--file", "sql/dml/dados-teste.sql"])

const CONTAGEM = `SELECT string_agg(t || '=' || n, ' ' ORDER BY t) FROM (
  SELECT table_name AS t,
         (xpath('/row/c/text()', query_to_xml(format('SELECT count(*) AS c FROM %I', table_name), false, true, '')))[1]::text AS n
  FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'BASE TABLE') x;`
const antes = psql("Contagem após a primeira carga", CONTAGEM, ["-At"])
rodar("Idempotência: roda os seeds e a carga de teste de novo", PRISMA, [PRISMA_CLI, "db", "seed"])
rodar("Idempotência: carga de teste de novo", PRISMA, [PRISMA_CLI, "db", "execute", "--file", "sql/dml/dados-teste.sql"])
const depois = psql("Contagem após a segunda carga", CONTAGEM, ["-At"])
if (antes.trim() !== depois.trim()) {
  log("\nFALHOU: a segunda carga mudou a quantidade de registros (não é idempotente).")
  process.exit(1)
}
log("OK: a segunda carga não duplicou nenhum registro.")

psql("Verificação: contagens, integridade, CHECKs e triggers (scripts/verificacao.sql)",
  readFileSync(join(raiz, "scripts", "verificacao.sql"), "utf8"))

const dump = rodar("Exporta o DDL final (pg_dump --schema-only)", "docker", [
  "exec", CONTAINER, "pg_dump", "-U", "csds", "-d", "csds", "--schema-only", "--no-owner", "--no-privileges",
], { capturar: true })
writeFileSync(
  ddlPath,
  "-- DDL completo gerado por `npm run db:do-zero` (pg_dump --schema-only do PostgreSQL 18).\n" +
    "-- Fonte da verdade: prisma/migrations. Este arquivo é só para leitura/consulta.\n\n" +
    dump.split("\n").filter((l) => !/^\\(un)?restrict /.test(l)).join("\n"),
)
log(`DDL salvo em sql/ddl/schema-completo.sql (${dump.split("\n").length} linhas)`)

log(`\nFim: ${new Date().toISOString()}`)
log("RESULTADO: SUCESSO — banco criado do zero, carga de teste aplicada e regras conferidas.")
