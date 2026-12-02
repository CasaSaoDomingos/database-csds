# database-csds

Migrations e scripts do banco de dados (PostgreSQL) do sistema da Casa São Domingos.

O banco é gerenciado com [Prisma](https://www.prisma.io/) e estes arquivos espelham a pasta `prisma/` do [backend-csds](https://github.com/CasaSaoDomingos/backend-csds).

## Estrutura

```
prisma/
├── schema.prisma          # modelo de dados
├── migrations/            # migrations SQL versionadas (aplicadas em ordem)
├── seed.ts                # roda os seeds em sequência
├── seed-dominios.ts       # dados de domínio (tabelas de apoio)
└── seed-admin.ts          # cria/atualiza o usuário ADMIN inicial
prisma.config.ts           # configuração do Prisma (schema, migrations, seed)
```

## Uso (a partir do backend-csds)

Defina `DATABASE_URL` no `.env` e rode:

| Comando | O que faz |
| --- | --- |
| `npm run db:migrate` | cria/aplica migrations em desenvolvimento |
| `npm run db:deploy` | aplica as migrations pendentes (produção) |
| `npm run db:seed` | popula domínios e o usuário ADMIN (`ADMIN_EMAIL`, `ADMIN_SENHA`) |

Também é possível aplicar os arquivos `prisma/migrations/*/migration.sql` diretamente no PostgreSQL, em ordem alfabética.
