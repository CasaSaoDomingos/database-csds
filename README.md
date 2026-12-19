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
├── seed-admin.ts              # DML: usuário ADMIN inicial
└── seed-demo.ts               # DML: dados fictícios de demonstração (sistema cheio, datas relativas a hoje)
sql/
├── dml/dados-teste.sql        # DML: dados fictícios de teste para todas as telas
└── ddl/schema-completo.sql    # DDL final exportado do banco (gerado, só para consulta)
scripts/
├── executar-do-zero.mjs       # execução reproduzível do início ao fim
├── limpar-banco.ts            # apaga todos os dados e deixa só os domínios e o ADMIN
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
| `npm run db:generate` | gera o cliente do Prisma; rode depois de cada `npm install` (precisa do `.env`) |
| `npm run db:migrate` | cria e aplica uma migration nova em desenvolvimento |
| `npm run db:deploy` | aplica as migrations pendentes |
| `npm run db:seed` | carrega os domínios e o ADMIN (`ADMIN_EMAIL`, `ADMIN_SENHA`) |
| `npm run db:seed:teste` | carrega os dados de teste (`sql/dml/dados-teste.sql`) |
| `npm run db:seed:demo` | carrega os dados de demonstração (`prisma/seed-demo.ts`); só num banco sem alunos |
| `npm run db:limpar -- --confirmar` | apaga todos os dados e deixa só os domínios e o ADMIN |

Usuários de teste: `coordenacao@`, `judo@`, `reforco@` e `musica@teste.csds.local`, todos com a senha `Teste@123`.
**Não carregue `dados-teste.sql` em produção.**

## Dados de demonstração

`npm run db:seed:demo` enche o banco para testar e apresentar o sistema. Tudo é fictício
(nomes, CPFs, telefones, endereços) e as datas são relativas ao dia em que o comando roda.

Passo a passo, com o PostgreSQL já rodando (o do Docker ou outro):

```bash
npm install
cp .env.example .env              # DATABASE_URL, ADMIN_EMAIL e ADMIN_SENHA
npm run db:generate               # gera o cliente do Prisma
npm run db:deploy                 # cria ou atualiza as tabelas
npm run db:limpar -- --confirmar  # só se o banco já tiver dados: apaga tudo
npm run db:seed:demo
```

Use no `.env` o mesmo `DATABASE_URL` do `.env` do backend, para o sistema enxergar os dados.
Para entrar no sistema, use um dos usuários abaixo ou o ADMIN do `.env`.

O que a demonstração cria:

- 10 usuários `*@demo.csds.local` (coordenação e professores), todos com a senha `Teste@123`;
- 4 turmas, 7 oficinas (uma encerrada) e a grade semanal com os professores;
- cerca de 50 alunos com ficha completa, responsáveis (irmãos dividem a família), matrículas
  ativas, pausadas e encerradas, desligamentos e cadastros ainda sem turma;
- uns 5 meses de aulas com chamada e estrelas, aulas canceladas e remarcadas, feriados e recesso;
- justificativas de falta, notas e observações das aulas, relatos de comportamento em todos os
  andamentos e o histórico de cada aluno;
- medições a cada 3 meses, alertas de queda do IMC (abertos e resolvidos), planos e metas;
- fechamentos mensais do ranking (um deles reaberto) e uma amostra da auditoria.

Dois cenários ficam prontos para mostrar ao vivo (o comando diz os nomes no fim):

- **Ranking ao vivo:** a chamada do último dia de aula (hoje, se tiver aula) fica em aberto em
  todas as turmas. Na Manhã A, dois alunos novos estão com 3 de 4 avaliações no mês: ao fazer
  essa chamada, eles entram no ranking. A tela de chamada abre no dia de hoje; num fim de semana,
  escolha a data da última sexta-feira. Nos primeiros dias do mês as aulas anteriores caem no
  mês passado, e o ranking do mês ainda tem poucas avaliações.
- **Alerta de IMC:** registre para o aluno indicado uma medição com peso menor que a última; o
  alerta abre na hora.

A demonstração só roda num banco sem alunos, para nunca se misturar com dados reais.
**Não carregue a demonstração em produção** (as senhas são conhecidas).

## Limpar o banco (recomeçar ou preparar o deploy)

```bash
npm run db:limpar -- --confirmar
```

Apaga **todos** os dados do banco do `DATABASE_URL` e recria só as tabelas de domínio e o
usuário ADMIN (`ADMIN_EMAIL` e `ADMIN_SENHA` do `.env`). Sem `--confirmar`, só mostra qual banco
seria apagado. A estrutura continua igual: migrations, CHECKs e triggers não mudam.

Relatos, auditoria e fechamentos do ranking não podem ser apagados linha a linha (triggers de
imutabilidade). Por isso a limpeza usa `TRUNCATE`, que esvazia as tabelas sem passar por eles.

Para o deploy: aplique as migrations (`npm run db:deploy`) e rode a limpeza com o `DATABASE_URL`
e o ADMIN de produção. O banco fica pronto para a Casa começar a cadastrar.
