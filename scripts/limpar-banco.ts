// scripts/limpar-banco.ts
// Apaga TODOS os dados do banco e deixa só as tabelas de domínio e o usuário ADMIN.
// Serve para recomeçar a demonstração e para preparar o banco do deploy.
//
// Uso:
//   npm run db:limpar -- --confirmar
// Variáveis lidas do .env: DATABASE_URL, ADMIN_EMAIL e ADMIN_SENHA (as do seed do admin).
//
// A estrutura (tabelas, migrations, CHECKs e triggers) continua igual. Relatos, auditoria e
// fechamentos do ranking não podem ser apagados linha a linha (triggers de imutabilidade):
// por isso a limpeza usa TRUNCATE, que esvazia as tabelas sem passar por esses triggers.

import "dotenv/config"
import { execSync } from "node:child_process"
import { PrismaClient } from "@prisma/client"
import { PrismaPg } from "@prisma/adapter-pg"

async function main() {
  const databaseUrl = process.env.DATABASE_URL
  if (!databaseUrl) throw new Error("DATABASE_URL não configurada no .env")
  const url = new URL(databaseUrl)
  const destino = `${url.hostname}:${url.port || "5432"}${url.pathname}`

  if (!process.argv.includes("--confirmar")) {
    console.error(`Isto apaga TODOS os dados do banco ${destino} e deixa só os domínios e o ADMIN.`)
    console.error("Para confirmar, rode: npm run db:limpar -- --confirmar")
    process.exitCode = 1
    return
  }

  // Confere o admin ANTES de apagar, para o banco não ficar sem ninguém para entrar.
  const senha = process.env.ADMIN_SENHA ?? process.env.ADMIN_PASSWORD
  if (!process.env.ADMIN_EMAIL?.trim() || !senha || senha.length < 8 || senha.length > 72) {
    throw new Error("Defina ADMIN_EMAIL e ADMIN_SENHA (8 a 72 caracteres) no .env antes de limpar o banco.")
  }

  const prisma = new PrismaClient({ adapter: new PrismaPg({ connectionString: databaseUrl, max: 1 }) })
  try {
    const tabelas = await prisma.$queryRaw<{ tablename: string }[]>`
      SELECT tablename FROM pg_tables
      WHERE schemaname = current_schema() AND tablename <> '_prisma_migrations'
      ORDER BY tablename`
    const [criancas, usuarios] = await Promise.all([prisma.crianca.count(), prisma.usuario.count()])
    console.log(`Banco ${destino}: ${criancas} aluno(s) e ${usuarios} usuário(s) serão apagados.`)

    await prisma.$executeRawUnsafe(
      `TRUNCATE TABLE ${tabelas.map((t) => `"${t.tablename}"`).join(", ")} RESTART IDENTITY CASCADE`,
    )
    console.log(`${tabelas.length} tabelas esvaziadas.`)
  } finally {
    await prisma.$disconnect()
  }

  // Recria os domínios e o ADMIN com os mesmos seeds do `npm run db:seed`.
  execSync("npx tsx prisma/seed-dominios.ts", { stdio: "inherit" })
  execSync("npx tsx prisma/seed-admin.ts", { stdio: "inherit" })
  console.log("Pronto: o banco tem só os domínios e o usuário ADMIN.")
}

main().catch((e) => {
  console.error(e instanceof Error ? e.message : e)
  process.exitCode = 1
})
