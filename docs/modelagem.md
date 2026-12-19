# Modelagem de dados — Core CSDS

Banco **PostgreSQL 18**, modelado com **Prisma 7.10** (`prisma/schema.prisma`).
São **34 tabelas** e **9 enums**. O DDL é gerado pelas migrations em `prisma/migrations/`;
regras que o Prisma não expressa (CHECKs e triggers) estão escritas à mão nas próprias migrations.

## Convenções

- Chave primária `id` UUID (texto), gerada pela aplicação.
- Colunas em camelCase (`"criancaId"`), tabelas em snake_case (`@@map`).
- `createdAt`/`updatedAt` em todas as tabelas editáveis; tabelas só de inserção têm apenas `createdAt`.
- **Nada de histórico é apagado**: usuários, oficinas e turmas são desativados (`ativo`/`ativa = false`),
  sessões viram `CANCELADA`, matrículas viram `ENCERRADA`.
- Tabelas de domínio (`escolaridades`, `tipos_moradia`, `restricoes_alimentares`) no lugar de enums,
  para a coordenação ajustar valores sem migration.

## Telas → tabelas

| Tela / funcionalidade | Tabelas |
|---|---|
| Login, sessão persistente e logout | `usuarios`, `sessoes_usuario` |
| Gestão de usuários (coordenação/admin) | `usuarios` (`role`: PROFESSOR, COORDENADOR, ADMIN) |
| Ficha cadastral da criança (segue a ficha em papel da Casa, 2026) | `criancas`, `escolaridades`, `tipos_moradia`, `restricoes_alimentares`, `criancas_restricoes_alimentares` |
| Responsáveis e contatos | `responsaveis`, `criancas_responsaveis` |
| Turmas e transferência de turma | `turmas`, `transferencias_turma` |
| Catálogo de oficinas e matrículas | `oficinas`, `matriculas_oficinas` |
| Calendário (modelo semanal, feriados, sessões) | `horarios_recorrentes`, `horarios_professores`, `dias_nao_letivos`, `sessoes_oficina`, `sessoes_professores` |
| Remarcar / cancelar aula | `sessoes_oficina` (`dataOriginal`, `justificativaAlteracao`, `alteradaPorId`) |
| Chamada e comportamento (estrelas) | `presencas` |
| Justificativa de falta | `justificativas` |
| Registro de aula / nota | `registros_aula` |
| Relatos de comportamento e contato com a família | `relatorios_comportamento` |
| Linha do tempo do aluno | `historico_aluno` |
| Saúde e nutrição | `registros_nutricionais`, `alertas_nutricionais` |
| Planos alimentares e metas nutricionais | `planos_alimentares`, `metas_nutricionais` |
| Ranking de comportamento e fechamento do período | `fechamentos_ranking`, `fechamentos_ranking_itens` |
| Recuperação de senha por e-mail | `tokens_recuperacao_senha` (só o hash SHA-256 do token) |
| Parametrizações do sistema e categoria das oficinas | `parametros_sistema` (linha única), `oficinas.categoria` |
| Integração com os outros módulos (API Key) | `chaves_integracao` (só o hash da chave), `eventos_integracao` |
| Auditoria | `auditoria` |

## Diagrama entidade-relacionamento

Para manter o diagrama legível, ele mostra as chaves e os atributos principais de cada tabela.
A lista completa de colunas está em `prisma/schema.prisma` e em `sql/ddl/schema-completo.sql`.

```mermaid
erDiagram
    usuarios ||--o{ sessoes_usuario : "faz login"
    usuarios ||--o{ usuarios : "cria conta"

    turmas ||--o{ criancas : agrupa
    criancas ||--o{ criancas_responsaveis : tem
    responsaveis ||--o{ criancas_responsaveis : "responde por"
    criancas ||--o{ criancas_restricoes_alimentares : tem
    restricoes_alimentares ||--o{ criancas_restricoes_alimentares : classifica
    escolaridades |o--o{ criancas : "escolaridade mãe/pai"
    tipos_moradia |o--o{ criancas : "mora em"
    criancas ||--o{ historico_aluno : "linha do tempo"
    criancas ||--o{ transferencias_turma : "troca de turma"
    turmas |o--o{ transferencias_turma : "de / para"

    criancas ||--o{ matriculas_oficinas : "matricula-se"
    oficinas ||--o{ matriculas_oficinas : recebe

    oficinas ||--o{ horarios_recorrentes : "modelo semanal"
    turmas ||--o{ horarios_recorrentes : "modelo semanal"
    horarios_recorrentes ||--o{ horarios_professores : "professor padrão"
    usuarios ||--o{ horarios_professores : leciona
    turmas |o--o{ dias_nao_letivos : "sem aula"

    horarios_recorrentes |o--o{ sessoes_oficina : gera
    oficinas ||--o{ sessoes_oficina : "acontece em"
    turmas ||--o{ sessoes_oficina : "para a turma"
    sessoes_oficina ||--o{ sessoes_professores : escala
    usuarios ||--o{ sessoes_professores : "dá aula"

    sessoes_oficina ||--o{ presencas : chamada
    criancas ||--o{ presencas : "presente/faltou"
    presencas ||--o| justificativas : justifica

    criancas ||--o{ registros_aula : avaliada
    oficinas ||--o{ registros_aula : "na oficina"
    sessoes_oficina |o--o{ registros_aula : "na sessão"

    sessoes_oficina ||--o{ relatorios_comportamento : "durante"
    criancas ||--o{ relatorios_comportamento : "sobre"
    usuarios ||--o{ relatorios_comportamento : "escreve / lê / contata"

    criancas ||--o{ registros_nutricionais : medida
    criancas ||--o{ alertas_nutricionais : alerta
    criancas ||--o{ planos_alimentares : "segue"
    criancas ||--o{ metas_nutricionais : "tem meta"
    usuarios ||--o{ tokens_recuperacao_senha : "pede nova senha"
    usuarios ||--o{ parametros_sistema : "atualiza"
    criancas ||--o{ eventos_integracao : "citada em"
    usuarios |o--o{ auditoria : "ação de"

    usuarios {
        uuid id PK
        string email UK
        string senhaHash
        string role "PROFESSOR|COORDENADOR|ADMIN"
        bool ativo
        uuid criadoPorId FK
    }
    sessoes_usuario {
        uuid id PK
        string familiaId
        string tokenHash UK "SHA-256"
        datetime expiraEm
        datetime usadaEm
        datetime revogadaEm
        uuid usuarioId FK
    }
    turmas {
        uuid id PK
        string nome UK
        bool ativa
    }
    criancas {
        uuid id PK
        string nome
        date dataNascimento
        date dataIngresso
        string cpf UK
        bool consentimentoLgpd
        bool recebeBolsaFamilia
        bool autorizaUsoImagem
        bool autorizaDeslocamento
        string emergenciaNome
        uuid escolaridadeMaeId FK
        uuid tipoMoradiaId FK
        uuid turmaId FK
    }
    escolaridades {
        uuid id PK
        string nome UK
        int ordem
        bool baixa
    }
    tipos_moradia {
        uuid id PK
        string nome UK
        bool precaria
    }
    restricoes_alimentares {
        uuid id PK
        string nome UK
    }
    criancas_restricoes_alimentares {
        uuid criancaId PK, FK
        uuid restricaoId PK, FK
    }
    responsaveis {
        uuid id PK
        string nome
        string celular
    }
    criancas_responsaveis {
        uuid id PK
        enum parentesco
        bool principal
        bool autorizadoBuscar
        uuid criancaId FK
        uuid responsavelId FK
    }
    historico_aluno {
        uuid id PK
        string tipo
        date dataEvento
        bool automatico
        uuid criancaId FK
    }
    transferencias_turma {
        uuid id PK
        uuid criancaId FK
        uuid deTurmaId FK
        uuid paraTurmaId FK
    }
    oficinas {
        uuid id PK
        string nome UK
        string slug UK
        bool ativa
    }
    matriculas_oficinas {
        uuid id PK
        enum status "ATIVA|PAUSADA|ENCERRADA"
        date inicioEm
        uuid criancaId FK
        uuid oficinaId FK
    }
    horarios_recorrentes {
        uuid id PK
        int diaSemana "0=dom..6=sáb"
        string horaInicio
        string horaFim
        date vigenteDe
        uuid oficinaId FK
        uuid turmaId FK
    }
    horarios_professores {
        uuid id PK
        uuid horarioId FK
        uuid professorId FK
    }
    dias_nao_letivos {
        uuid id PK
        date data
        uuid turmaId FK "nulo = todas"
    }
    sessoes_oficina {
        uuid id PK
        date data
        enum status "AGENDADA|REALIZADA|CANCELADA"
        date dataOriginal "remarcação"
        uuid oficinaId FK
        uuid turmaId FK
        uuid horarioRecorrenteId FK
    }
    sessoes_professores {
        uuid id PK
        uuid sessaoId FK
        uuid professorId FK
    }
    presencas {
        uuid id PK
        enum status "PENDENTE|PRESENTE|FALTOU"
        int comportamento "1..5"
        uuid sessaoId FK
        uuid criancaId FK
    }
    justificativas {
        uuid id PK
        enum status "PENDENTE|APROVADA|REJEITADA"
        uuid presencaId FK, UK
    }
    registros_aula {
        uuid id PK
        date data
        decimal nota "0..10"
        uuid criancaId FK
        uuid oficinaId FK
        uuid sessaoId FK
    }
    relatorios_comportamento {
        uuid id PK
        text texto "imutável"
        enum status "NOVO|LIDO|CONTATO_REALIZADO"
        uuid criancaId FK
        uuid sessaoId FK
        uuid professorId FK
    }
    registros_nutricionais {
        uuid id PK
        date data
        decimal pesoKg
        decimal alturaM
        uuid criancaId FK
    }
    alertas_nutricionais {
        uuid id PK
        bool resolvido
        uuid criancaId FK
    }
    planos_alimentares {
        uuid id PK
        uuid criancaId FK
        date vigenteDe
        date vigenteAte
        bool ativo "um ativo por criança"
    }
    metas_nutricionais {
        uuid id PK
        uuid criancaId FK
        enum tipo "PESO | IMC"
        decimal valorAlvo
        date prazo
        enum situacao
    }
    tokens_recuperacao_senha {
        uuid id PK
        uuid usuarioId FK
        string tokenHash UK "SHA-256"
        datetime expiraEm
    }
    parametros_sistema {
        int id PK "sempre 1"
        int limiteFaltasPercentual
        string categoriasOficina "lista"
    }
    chaves_integracao {
        uuid id PK
        string moduloOrigem UK
        string apiKeyHash UK
    }
    eventos_integracao {
        uuid id PK
        string moduloOrigem
        uuid criancaId FK
    }
    auditoria {
        uuid id PK
        string acao
        string entidade
        json alteracoes
        uuid usuarioId FK
    }
```

## Regras garantidas pelo banco

| Regra | Onde |
|---|---|
| Uma matrícula por criança e oficina | `UNIQUE (criancaId, oficinaId)` |
| Uma linha de chamada por criança e sessão | `UNIQUE (criancaId, sessaoId)` |
| O modelo semanal não gera a mesma sessão duas vezes | `UNIQUE (horarioRecorrenteId, data)` |
| No máximo uma justificativa por falta | `UNIQUE (presencaId)` |
| Estrelas de comportamento entre 1 e 5 | `CHECK presencas_comportamento_faixa` |
| Estrelas só para quem estava presente | `CHECK presencas_comportamento_so_presente` |
| Relato de comportamento com no mínimo 10 caracteres | `CHECK relatorios_comportamento_texto_minimo` |
| Texto, criança, sessão e autor do relato são imutáveis; relato não é apagado | trigger `relatorio_comportamento_imutavel` |
| Auditoria não é alterada nem apagada | trigger `auditoria_imutavel` |
| Sessão com chamada não é apagada; criança com relato/histórico não é apagada | `ON DELETE RESTRICT` |
| Parametrizações têm uma linha só | `CHECK parametros_sistema_linha_unica` (`id = 1`) |
| Limite de faltas entre 0 e 100% | `CHECK parametros_sistema_limite_faltas` |
| Ano letivo e faixa de idade coerentes (início antes do fim, mínima ≤ máxima) | `CHECK parametros_sistema_ano_letivo`, `CHECK parametros_sistema_idades` |
| No máximo um plano alimentar ativo por criança | índice único parcial `planos_alimentares_um_ativo_por_crianca` |
| Fim da vigência do plano não vem antes do início | `CHECK planos_alimentares_vigencia` |
| Meta nutricional com valor-alvo positivo | `CHECK metas_nutricionais_valor_alvo` |
| Uma chave de integração por módulo; token e chave guardados só como hash | `UNIQUE (moduloOrigem)`, `UNIQUE (apiKeyHash)`, `UNIQUE (tokenHash)` |

Todas essas regras são testadas a cada execução de `npm run db:do-zero` (`scripts/verificacao.sql`).

## Nome social

Só os adultos da ficha têm nome social (`nomeSocialMae`, `nomeSocialPai`, `nomeSocialResponsavel`, opcionais).
A criança não tem: os alunos têm de 7 a 15 anos. A migration `20261217120000_ficha_cadastral_completa`
removeu a coluna `criancas.nomeSocial`.

## Dados de teste (`sql/dml/dados-teste.sql`)

Dados fictícios pensados para exercitar cada tela:

- **Usuários:** 1 coordenadora, 3 professores ativos e 1 desligada (senha de teste `Teste@123`), além do ADMIN do seed.
- **Turmas:** Manhã e Tarde. **Oficinas:** Judô, Reforço Pedagógico, Música e Teatro (inativa).
- **Crianças:** 8 com ficha completa e variada (bolsa família, deficiência, asma, nacionalidade estrangeira,
  moradia precária), sendo uma ainda sem turma. Todas têm responsável vinculado. Três têm também os campos
  da ficha de 2026: contato de emergência, autorizações de imagem e deslocamento, nome social de um
  responsável e medicamento controlado.
- **Matrículas:** ativas, uma pausada e uma encerrada.
- **Calendário:** 4 modelos semanais, um feriado geral e um recesso só da Tarde, além de sessões geradas
  de 4 semanas atrás até 2 semanas à frente. Há uma cancelada, uma remarcada e uma avulsa.
- **Chamada:** sessões passadas com presença ou falta e estrelas; sessões futuras com chamada pendente.
  Há justificativas nos três status e notas de aula no Reforço.
- **Relatos de comportamento:** um em cada etapa (NOVO, LIDO, CONTATO_REALIZADO).
- **Histórico, transferência de turma, medições nutricionais com alertas e auditoria.**
- **Nutrição:** um plano alimentar encerrado e um ativo, uma meta de peso em andamento e uma de IMC atingida.
- **Parametrizações:** ano letivo do ano corrente, limite de faltas de 25%, categorias Esporte, Educação e Arte
  (já aplicadas às oficinas), idade de 6 a 15 anos e até 3 oficinas por criança.
- Tokens de recuperação de senha e chaves de integração **não** têm carga de teste: guardam hashes de segredos
  e são criados pela API.

As datas são relativas a `CURRENT_DATE`, então sempre há aulas passadas e futuras, qualquer que seja o dia da execução.

## Dados de demonstração (`prisma/seed-demo.ts`)

Uma carga bem maior, para testar e apresentar o sistema cheio: 10 usuários, 4 turmas, 7 oficinas, cerca de
50 alunos e uns 5 meses de aulas. O que ela cria e como rodar está no [README](../README.md#dados-de-demonstração).

Os dados seguem as mesmas regras da API, para a tela nunca mostrar algo que o sistema não deixaria acontecer:

- toda queda de IMC entre duas medições tem o seu alerta automático;
- não há aula em dia não letivo nem chamada pendente em aula passada (só a do último dia de aula fica aberta);
- só presente tem estrela, e a sessão com chamada completa fica `REALIZADA`;
- cada aluno ativo está dentro da faixa de idade das parametrizações e tem no máximo o limite de matrículas;
- auditoria e histórico usam os mesmos textos que a API grava, e nenhum registro fica com data no futuro.

O script só roda num banco sem alunos. Para recomeçar, `scripts/limpar-banco.ts` (`npm run db:limpar -- --confirmar`)
esvazia as tabelas com `TRUNCATE`, porque os triggers de imutabilidade de relatos, auditoria e fechamentos não
deixam apagar linha a linha, e recria os domínios e o ADMIN.
