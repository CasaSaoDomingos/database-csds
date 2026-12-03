# database-csds

Modelagem, DDL e DML do banco de dados do sistema da Casa São Domingos.
O banco é **PostgreSQL 18** e o modelo é mantido com **Prisma 7.10**.

## Estrutura

```
docs/modelagem.md              # modelagem: telas → tabelas, diagrama ER e regras do banco
prisma/
├── schema.prisma              # modelo de dados (Prisma)
├── migrations/                # DDL versionado (aplicado em ordem pelo `prisma migrate deploy`)
├── seed.ts                    # roda os seeds abaixo em sequência (`prisma db seed`)
├── seed-dominios.ts           # DML: tabelas de domínio (escolaridades, moradia, restrições)
└── seed-admin.ts              # DML: usuário ADMIN inicial
sql/
├── dml/dados-teste.sql        # DML: dados fictícios de teste para todas as telas
└── ddl/schema-completo.sql    # DDL final exportado do banco (gerado, só para consulta)
scripts/
├── executar-do-zero.mjs       # execução reproduzível do início ao fim
└── verificacao.sql            # contagens, integridade, CHECKs e triggers
evidencias/execucao-do-zero.log  # saída completa da última execução
docker-compose.yml             # PostgreSQL 18 (porta 5433)
prisma.config.ts               # configuração do Prisma (schema, migrations, seed)
```

## Execução do zero (reproduzível)

Requisitos: Node 20.19 ou superior e Docker.

```bash
npm install
npm run db:do-zero
```

O script:

1. apaga o container e o volume, deixando o ambiente limpo;
2. sobe o PostgreSQL 18;
3. roda `prisma generate`, `migrate deploy` e `migrate status`, e confere com `migrate diff` que o schema bate com o banco;
4. carrega os domínios, o usuário ADMIN e os dados de teste;
5. carrega tudo de novo e confere que nenhum registro foi duplicado (idempotência);
6. roda `scripts/verificacao.sql`: versão, migrations, contagens, integridade e testes de CHECKs e triggers;
7. exporta o DDL final para `sql/ddl/schema-completo.sql`.

A saída completa fica em [`evidencias/execucao-do-zero.log`](evidencias/execucao-do-zero.log).

## Uso no dia a dia

Copie `.env.example` para `.env` e ajuste os valores. Depois:

| Comando | O que faz |
| --- | --- |
| `npm run db:up` / `npm run db:down` | sobe / derruba (e apaga) o PostgreSQL 18 do Docker |
| `npm run db:migrate` | cria e aplica uma migration nova em desenvolvimento |
| `npm run db:deploy` | aplica as migrations pendentes |
| `npm run db:seed` | carrega os domínios e o ADMIN (`ADMIN_EMAIL`, `ADMIN_SENHA`) |
| `npm run db:seed:teste` | carrega os dados de teste (`sql/dml/dados-teste.sql`) |

Usuários de teste: `coordenacao@`, `judo@`, `reforco@` e `musica@teste.csds.local`, todos com a senha `Teste@123`.
**Não carregue `dados-teste.sql` em produção.**
