-- DDL completo gerado por `npm run db:do-zero` (pg_dump --schema-only do PostgreSQL 18).
-- Fonte da verdade: prisma/migrations. Este arquivo é só para leitura/consulta.

--
-- PostgreSQL database dump
--


-- Dumped from database version 18.7 (Debian 18.7-1.pgdg13+5)
-- Dumped by pg_dump version 18.7 (Debian 18.7-1.pgdg13+5)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: Parentesco; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."Parentesco" AS ENUM (
    'MAE',
    'PAI',
    'AVO',
    'AVOZINHA',
    'TIO',
    'TIA',
    'RESPONSAVEL_LEGAL',
    'OUTRO'
);


--
-- Name: SituacaoMetaNutricional; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."SituacaoMetaNutricional" AS ENUM (
    'EM_ANDAMENTO',
    'ATINGIDA',
    'NAO_ATINGIDA',
    'CANCELADA'
);


--
-- Name: StatusJustificativa; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."StatusJustificativa" AS ENUM (
    'PENDENTE',
    'APROVADA',
    'REJEITADA'
);


--
-- Name: StatusParticipacao; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."StatusParticipacao" AS ENUM (
    'ATIVA',
    'PAUSADA',
    'ENCERRADA'
);


--
-- Name: StatusPresenca; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."StatusPresenca" AS ENUM (
    'PENDENTE',
    'PRESENTE',
    'FALTOU'
);


--
-- Name: StatusRelatorioComportamento; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."StatusRelatorioComportamento" AS ENUM (
    'NOVO',
    'LIDO',
    'CONTATO_REALIZADO'
);


--
-- Name: StatusSessao; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."StatusSessao" AS ENUM (
    'AGENDADA',
    'REALIZADA',
    'CANCELADA'
);


--
-- Name: TipoFechamentoRanking; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."TipoFechamentoRanking" AS ENUM (
    'MENSAL',
    'ANUAL'
);


--
-- Name: TipoMetaNutricional; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."TipoMetaNutricional" AS ENUM (
    'PESO',
    'IMC'
);


--
-- Name: auditoria_imutavel(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.auditoria_imutavel() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF TG_OP = 'UPDATE'
     AND NEW."usuarioId" IS NULL
     AND (NEW."id", NEW."acao", NEW."entidade", NEW."entidadeId", NEW."descricao", NEW."alteracoes"::text, NEW."createdAt")
         IS NOT DISTINCT FROM
         (OLD."id", OLD."acao", OLD."entidade", OLD."entidadeId", OLD."descricao", OLD."alteracoes"::text, OLD."createdAt")
  THEN
    RETURN NEW;
  END IF;
  RAISE EXCEPTION 'A auditoria não pode ser alterada nem apagada.';
END;
$$;


--
-- Name: fechamento_ranking_imutavel(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fechamento_ranking_imutavel() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'Um fechamento de ranking não pode ser apagado.';
  END IF;
  IF (NEW."tipo", NEW."ano", NEW."mes", NEW."minimoAvaliacoes", NEW."criadoPorId", NEW."createdAt")
     IS DISTINCT FROM
     (OLD."tipo", OLD."ano", OLD."mes", OLD."minimoAvaliacoes", OLD."criadoPorId", OLD."createdAt")
  THEN
    RAISE EXCEPTION 'O fechamento é imutável; apenas a reabertura é permitida.';
  END IF;
  IF OLD."reabertoEm" IS NOT NULL THEN
    RAISE EXCEPTION 'Este fechamento já foi reaberto.';
  END IF;
  RETURN NEW;
END;
$$;


--
-- Name: fechamento_ranking_item_imutavel(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fechamento_ranking_item_imutavel() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'Os itens de um fechamento de ranking são imutáveis.';
END;
$$;


--
-- Name: relatorio_comportamento_imutavel(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.relatorio_comportamento_imutavel() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'O relato de comportamento não pode ser apagado.';
  END IF;
  IF (NEW."texto", NEW."criancaId", NEW."sessaoId", NEW."professorId", NEW."createdAt")
     IS DISTINCT FROM
     (OLD."texto", OLD."criancaId", OLD."sessaoId", OLD."professorId", OLD."createdAt")
  THEN
    RAISE EXCEPTION 'O texto, a criança, a sessão, o autor e a data do relato não podem ser alterados.';
  END IF;
  RETURN NEW;
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: _prisma_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public._prisma_migrations (
    id character varying(36) NOT NULL,
    checksum character varying(64) NOT NULL,
    finished_at timestamp with time zone,
    migration_name character varying(255) NOT NULL,
    logs text,
    rolled_back_at timestamp with time zone,
    started_at timestamp with time zone DEFAULT now() NOT NULL,
    applied_steps_count integer DEFAULT 0 NOT NULL
);


--
-- Name: alertas_nutricionais; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alertas_nutricionais (
    id text NOT NULL,
    descricao text NOT NULL,
    resolvido boolean DEFAULT false NOT NULL,
    "resolvidoEm" timestamp(3) without time zone,
    "resolvidoPorId" text,
    "criancaId" text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: auditoria; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.auditoria (
    id text NOT NULL,
    acao character varying(30) NOT NULL,
    entidade character varying(40) NOT NULL,
    "entidadeId" character varying(36),
    descricao text,
    alteracoes jsonb,
    "usuarioId" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: chaves_integracao; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.chaves_integracao (
    id text NOT NULL,
    "moduloOrigem" character varying(60) NOT NULL,
    "apiKeyHash" character varying(64) NOT NULL,
    prefixo character varying(12) NOT NULL,
    ativo boolean DEFAULT true NOT NULL,
    "ultimoUsoEm" timestamp(3) without time zone,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL
);


--
-- Name: criancas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.criancas (
    id text NOT NULL,
    nome text NOT NULL,
    "dataNascimento" date NOT NULL,
    ativo boolean DEFAULT true NOT NULL,
    "consentimentoLgpd" boolean DEFAULT false NOT NULL,
    "consentimentoLgpdData" timestamp(3) without time zone,
    "turmaId" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    "anoConclusao" integer,
    asma boolean DEFAULT false NOT NULL,
    "atualizadoPorId" text,
    bairro character varying(100),
    cep character varying(8),
    cidade character varying(100),
    "cidadeEscola" character varying(100),
    "convenioMedico" character varying(100),
    "corRaca" character varying(20),
    cpf character varying(11),
    "criadoPorId" text,
    "dataDesligamento" date,
    "dataIngresso" date DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "descricaoDeficiencia" text,
    diabetes boolean DEFAULT false NOT NULL,
    "escolaOrigem" character varying(150),
    "escolaridadeMaeId" text,
    "escolaridadePaiId" text,
    hipertensao boolean DEFAULT false NOT NULL,
    "irmaosGemeos" text,
    "municipioNascimento" character varying(100),
    nacionalidade character varying(60),
    "nomeMae" character varying(150),
    "nomePai" character varying(150),
    "paisOrigem" character varying(60),
    "parentescoResponsavel" character varying(40),
    "pessoasAutorizadasBuscar" text,
    "possuiDeficiencia" boolean DEFAULT false NOT NULL,
    "precisaTransporteEscolar" boolean DEFAULT false NOT NULL,
    "profissaoMae" character varying(100),
    "profissaoPai" character varying(100),
    "recebeBolsaFamilia" boolean DEFAULT false NOT NULL,
    "responsavelNome" character varying(150),
    "restricaoMedicamentos" text,
    rg character varying(30),
    rua character varying(150),
    serie character varying(50),
    sexo character varying(1),
    "telefoneCelular" character varying(11),
    "tipoMoradiaId" text,
    "totalPessoasCasa" integer,
    "tratamentoMedico" text,
    uf character varying(2),
    "ufNascimento" character varying(2),
    "usoMedicamentosControlados" boolean DEFAULT false NOT NULL,
    "autorizaDeslocamento" boolean DEFAULT false NOT NULL,
    "autorizaUsoImagem" boolean DEFAULT false NOT NULL,
    "emergenciaNome" character varying(150),
    "emergenciaParentesco" character varying(40),
    "emergenciaTelefones" character varying(150),
    "localTrabalhoMae" character varying(150),
    "localTrabalhoPai" character varying(150),
    "medicamentoControlado" character varying(150),
    "medicamentoDosagem" character varying(100),
    "medicamentoHorario" character varying(100),
    "nomeSocialMae" character varying(150),
    "nomeSocialPai" character varying(150),
    "nomeSocialResponsavel" character varying(150),
    numero character varying(10),
    "providenciasTratamento" text,
    "resideCom" character varying(150),
    "telefoneFixo" character varying(10),
    "zonaRural" boolean DEFAULT false NOT NULL
);


--
-- Name: criancas_responsaveis; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.criancas_responsaveis (
    id text NOT NULL,
    parentesco public."Parentesco" NOT NULL,
    principal boolean DEFAULT false NOT NULL,
    "contatoEmergencia" boolean DEFAULT false NOT NULL,
    "autorizadoBuscar" boolean DEFAULT true NOT NULL,
    "criancaId" text NOT NULL,
    "responsavelId" text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: criancas_restricoes_alimentares; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.criancas_restricoes_alimentares (
    "criancaId" text NOT NULL,
    "restricaoId" text NOT NULL
);


--
-- Name: dias_nao_letivos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dias_nao_letivos (
    id text NOT NULL,
    data date NOT NULL,
    descricao text NOT NULL,
    "turmaId" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: escolaridades; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.escolaridades (
    id text NOT NULL,
    nome text NOT NULL,
    ordem integer NOT NULL,
    baixa boolean DEFAULT false NOT NULL
);


--
-- Name: eventos_integracao; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eventos_integracao (
    id text NOT NULL,
    "moduloOrigem" character varying(60) NOT NULL,
    "tipoEvento" character varying(60) NOT NULL,
    "criancaId" text,
    payload jsonb NOT NULL,
    "dataHora" timestamp(3) without time zone NOT NULL,
    status character varying(20) DEFAULT 'RECEBIDO'::character varying NOT NULL,
    "recebidoEm" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: fechamentos_ranking; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.fechamentos_ranking (
    id text NOT NULL,
    tipo public."TipoFechamentoRanking" NOT NULL,
    ano integer NOT NULL,
    mes integer,
    "minimoAvaliacoes" integer NOT NULL,
    "criadoPorId" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "motivoReabertura" text,
    "reabertoPorId" text,
    "reabertoEm" timestamp(3) without time zone,
    CONSTRAINT fechamentos_ranking_mes_por_tipo CHECK ((((tipo = 'MENSAL'::public."TipoFechamentoRanking") AND ((mes >= 1) AND (mes <= 12))) OR ((tipo = 'ANUAL'::public."TipoFechamentoRanking") AND (mes IS NULL))))
);


--
-- Name: fechamentos_ranking_itens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.fechamentos_ranking_itens (
    id text NOT NULL,
    "fechamentoId" text NOT NULL,
    "turmaId" text NOT NULL,
    "turmaNome" text NOT NULL,
    posicao integer NOT NULL,
    "criancaId" text NOT NULL,
    media double precision NOT NULL,
    avaliacoes integer NOT NULL,
    "taxaPresenca" double precision,
    CONSTRAINT fechamentos_ranking_itens_validos CHECK (((posicao >= 1) AND (avaliacoes >= 1) AND (media >= (1)::double precision) AND (media <= (5)::double precision)))
);


--
-- Name: historico_aluno; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.historico_aluno (
    id text NOT NULL,
    tipo character varying(80) NOT NULL,
    descricao text NOT NULL,
    "dataEvento" date NOT NULL,
    automatico boolean DEFAULT false NOT NULL,
    "criancaId" text NOT NULL,
    "registradoPorId" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: horarios_professores; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.horarios_professores (
    id text NOT NULL,
    "horarioId" text NOT NULL,
    "professorId" text NOT NULL
);


--
-- Name: horarios_recorrentes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.horarios_recorrentes (
    id text NOT NULL,
    "diaSemana" integer NOT NULL,
    "horaInicio" character varying(5) NOT NULL,
    "horaFim" character varying(5) NOT NULL,
    "vigenteDe" date NOT NULL,
    "vigenteAte" date,
    ativo boolean DEFAULT true NOT NULL,
    "oficinaId" text NOT NULL,
    "turmaId" text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL
);


--
-- Name: justificativas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.justificativas (
    id text NOT NULL,
    motivo text NOT NULL,
    status public."StatusJustificativa" DEFAULT 'PENDENTE'::public."StatusJustificativa" NOT NULL,
    "presencaId" text NOT NULL,
    "registradaPorId" text,
    "avaliadaPorId" text,
    "avaliadaEm" timestamp(3) without time zone,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL
);


--
-- Name: matriculas_oficinas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.matriculas_oficinas (
    id text NOT NULL,
    status public."StatusParticipacao" DEFAULT 'ATIVA'::public."StatusParticipacao" NOT NULL,
    "inicioEm" date DEFAULT CURRENT_DATE NOT NULL,
    "encerradaEm" date,
    "criancaId" text NOT NULL,
    "oficinaId" text NOT NULL,
    "alteradoPorId" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL
);


--
-- Name: metas_nutricionais; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.metas_nutricionais (
    id text NOT NULL,
    "criancaId" text NOT NULL,
    tipo public."TipoMetaNutricional" NOT NULL,
    "valorInicial" numeric(5,2),
    "valorAlvo" numeric(5,2) NOT NULL,
    prazo date NOT NULL,
    situacao public."SituacaoMetaNutricional" DEFAULT 'EM_ANDAMENTO'::public."SituacaoMetaNutricional" NOT NULL,
    observacao text,
    "criadoPorId" text,
    "encerradaEm" timestamp(3) without time zone,
    "encerradaPorId" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    CONSTRAINT metas_nutricionais_valor_alvo CHECK (("valorAlvo" > (0)::numeric))
);


--
-- Name: oficinas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.oficinas (
    id text NOT NULL,
    nome text NOT NULL,
    slug text NOT NULL,
    descricao text,
    ativa boolean DEFAULT true NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    local character varying(150),
    categoria character varying(60)
);


--
-- Name: parametros_sistema; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.parametros_sistema (
    id integer DEFAULT 1 NOT NULL,
    "anoLetivoInicio" date,
    "anoLetivoFim" date,
    "limiteFaltasPercentual" integer DEFAULT 25 NOT NULL,
    "categoriasOficina" text[] DEFAULT ARRAY[]::text[],
    "idadeMinimaMatricula" integer,
    "idadeMaximaMatricula" integer,
    "maxOficinasPorCrianca" integer,
    "atualizadoPorId" text,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    CONSTRAINT parametros_sistema_ano_letivo CHECK ((("anoLetivoInicio" IS NULL) OR ("anoLetivoFim" IS NULL) OR ("anoLetivoInicio" < "anoLetivoFim"))),
    CONSTRAINT parametros_sistema_idades CHECK ((("idadeMinimaMatricula" IS NULL) OR ("idadeMaximaMatricula" IS NULL) OR ("idadeMinimaMatricula" <= "idadeMaximaMatricula"))),
    CONSTRAINT parametros_sistema_limite_faltas CHECK ((("limiteFaltasPercentual" >= 0) AND ("limiteFaltasPercentual" <= 100))),
    CONSTRAINT parametros_sistema_linha_unica CHECK ((id = 1))
);


--
-- Name: planos_alimentares; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.planos_alimentares (
    id text NOT NULL,
    "criancaId" text NOT NULL,
    orientacoes text NOT NULL,
    restricoes text,
    "vigenteDe" date NOT NULL,
    "vigenteAte" date,
    ativo boolean DEFAULT true NOT NULL,
    "criadoPorId" text,
    "encerradoEm" timestamp(3) without time zone,
    "encerradoPorId" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    CONSTRAINT planos_alimentares_vigencia CHECK ((("vigenteAte" IS NULL) OR ("vigenteAte" >= "vigenteDe")))
);


--
-- Name: presencas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.presencas (
    id text NOT NULL,
    status public."StatusPresenca" DEFAULT 'PENDENTE'::public."StatusPresenca" NOT NULL,
    "sessaoId" text NOT NULL,
    "criancaId" text NOT NULL,
    "registradaPorId" text,
    "registradaEm" timestamp(3) without time zone,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    comportamento integer,
    CONSTRAINT presencas_comportamento_faixa CHECK (((comportamento >= 1) AND (comportamento <= 5))),
    CONSTRAINT presencas_comportamento_so_presente CHECK (((comportamento IS NULL) OR (status = 'PRESENTE'::public."StatusPresenca")))
);


--
-- Name: registros_aula; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.registros_aula (
    id text NOT NULL,
    data date NOT NULL,
    nota numeric(3,1),
    observacao text,
    "criancaId" text NOT NULL,
    "oficinaId" text NOT NULL,
    "sessaoId" text,
    "professorId" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL
);


--
-- Name: registros_nutricionais; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.registros_nutricionais (
    id text NOT NULL,
    data date NOT NULL,
    "pesoKg" numeric(5,2) NOT NULL,
    "alturaM" numeric(3,2) NOT NULL,
    "criancaId" text NOT NULL,
    "registradoPorId" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: relatorios_comportamento; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.relatorios_comportamento (
    id text NOT NULL,
    texto text NOT NULL,
    status public."StatusRelatorioComportamento" DEFAULT 'NOVO'::public."StatusRelatorioComportamento" NOT NULL,
    "observacaoCoordenacao" text,
    "criancaId" text NOT NULL,
    "sessaoId" text NOT NULL,
    "professorId" text NOT NULL,
    "lidoPorId" text,
    "lidoEm" timestamp(3) without time zone,
    "contatoPorId" text,
    "contatoEm" timestamp(3) without time zone,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT relatorios_comportamento_texto_minimo CHECK ((char_length(btrim(texto)) >= 10))
);


--
-- Name: responsaveis; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.responsaveis (
    id text NOT NULL,
    nome text NOT NULL,
    celular text NOT NULL,
    email text,
    endereco text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL
);


--
-- Name: restricoes_alimentares; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.restricoes_alimentares (
    id text NOT NULL,
    nome text NOT NULL
);


--
-- Name: sessoes_oficina; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sessoes_oficina (
    id text NOT NULL,
    data date NOT NULL,
    "horaInicio" character varying(5) NOT NULL,
    "horaFim" character varying(5) NOT NULL,
    status public."StatusSessao" DEFAULT 'AGENDADA'::public."StatusSessao" NOT NULL,
    observacao text,
    "oficinaId" text NOT NULL,
    "turmaId" text NOT NULL,
    "horarioRecorrenteId" text,
    "criadaPorId" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    "alteradaEm" timestamp(3) without time zone,
    "alteradaPorId" text,
    "dataOriginal" date,
    "horaFimOriginal" character varying(5),
    "horaInicioOriginal" character varying(5),
    "justificativaAlteracao" text
);


--
-- Name: sessoes_professores; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sessoes_professores (
    id text NOT NULL,
    "sessaoId" text NOT NULL,
    "professorId" text NOT NULL
);


--
-- Name: sessoes_usuario; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sessoes_usuario (
    id text NOT NULL,
    "familiaId" character varying(36) NOT NULL,
    "tokenHash" character varying(64) NOT NULL,
    "expiraEm" timestamp(3) without time zone NOT NULL,
    "usadaEm" timestamp(3) without time zone,
    "revogadaEm" timestamp(3) without time zone,
    "usuarioId" text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: tipos_moradia; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tipos_moradia (
    id text NOT NULL,
    nome text NOT NULL,
    precaria boolean DEFAULT false NOT NULL
);


--
-- Name: tokens_recuperacao_senha; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tokens_recuperacao_senha (
    id text NOT NULL,
    "usuarioId" text NOT NULL,
    "tokenHash" character varying(64) NOT NULL,
    "expiraEm" timestamp(3) without time zone NOT NULL,
    "usadoEm" timestamp(3) without time zone,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: transferencias_turma; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.transferencias_turma (
    id text NOT NULL,
    motivo text,
    "criancaId" text NOT NULL,
    "deTurmaId" text,
    "paraTurmaId" text,
    "alteradoPorId" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: turmas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.turmas (
    id text NOT NULL,
    nome text NOT NULL,
    ativa boolean DEFAULT true NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL
);


--
-- Name: usuarios; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.usuarios (
    id text NOT NULL,
    nome text NOT NULL,
    email text NOT NULL,
    "senhaHash" text NOT NULL,
    role character varying(20) DEFAULT 'PROFESSOR'::character varying NOT NULL,
    ativo boolean DEFAULT true NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    "criadoPorId" text,
    "ultimoLoginEm" timestamp(3) without time zone,
    telefone character varying(11)
);


--
-- Name: _prisma_migrations _prisma_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public._prisma_migrations
    ADD CONSTRAINT _prisma_migrations_pkey PRIMARY KEY (id);


--
-- Name: alertas_nutricionais alertas_nutricionais_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alertas_nutricionais
    ADD CONSTRAINT alertas_nutricionais_pkey PRIMARY KEY (id);


--
-- Name: auditoria auditoria_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.auditoria
    ADD CONSTRAINT auditoria_pkey PRIMARY KEY (id);


--
-- Name: chaves_integracao chaves_integracao_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.chaves_integracao
    ADD CONSTRAINT chaves_integracao_pkey PRIMARY KEY (id);


--
-- Name: criancas criancas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.criancas
    ADD CONSTRAINT criancas_pkey PRIMARY KEY (id);


--
-- Name: criancas_responsaveis criancas_responsaveis_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.criancas_responsaveis
    ADD CONSTRAINT criancas_responsaveis_pkey PRIMARY KEY (id);


--
-- Name: criancas_restricoes_alimentares criancas_restricoes_alimentares_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.criancas_restricoes_alimentares
    ADD CONSTRAINT criancas_restricoes_alimentares_pkey PRIMARY KEY ("criancaId", "restricaoId");


--
-- Name: dias_nao_letivos dias_nao_letivos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dias_nao_letivos
    ADD CONSTRAINT dias_nao_letivos_pkey PRIMARY KEY (id);


--
-- Name: escolaridades escolaridades_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.escolaridades
    ADD CONSTRAINT escolaridades_pkey PRIMARY KEY (id);


--
-- Name: eventos_integracao eventos_integracao_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eventos_integracao
    ADD CONSTRAINT eventos_integracao_pkey PRIMARY KEY (id);


--
-- Name: fechamentos_ranking_itens fechamentos_ranking_itens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.fechamentos_ranking_itens
    ADD CONSTRAINT fechamentos_ranking_itens_pkey PRIMARY KEY (id);


--
-- Name: fechamentos_ranking fechamentos_ranking_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.fechamentos_ranking
    ADD CONSTRAINT fechamentos_ranking_pkey PRIMARY KEY (id);


--
-- Name: historico_aluno historico_aluno_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.historico_aluno
    ADD CONSTRAINT historico_aluno_pkey PRIMARY KEY (id);


--
-- Name: horarios_professores horarios_professores_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.horarios_professores
    ADD CONSTRAINT horarios_professores_pkey PRIMARY KEY (id);


--
-- Name: horarios_recorrentes horarios_recorrentes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.horarios_recorrentes
    ADD CONSTRAINT horarios_recorrentes_pkey PRIMARY KEY (id);


--
-- Name: justificativas justificativas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.justificativas
    ADD CONSTRAINT justificativas_pkey PRIMARY KEY (id);


--
-- Name: matriculas_oficinas matriculas_oficinas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.matriculas_oficinas
    ADD CONSTRAINT matriculas_oficinas_pkey PRIMARY KEY (id);


--
-- Name: metas_nutricionais metas_nutricionais_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.metas_nutricionais
    ADD CONSTRAINT metas_nutricionais_pkey PRIMARY KEY (id);


--
-- Name: oficinas oficinas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oficinas
    ADD CONSTRAINT oficinas_pkey PRIMARY KEY (id);


--
-- Name: parametros_sistema parametros_sistema_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.parametros_sistema
    ADD CONSTRAINT parametros_sistema_pkey PRIMARY KEY (id);


--
-- Name: planos_alimentares planos_alimentares_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.planos_alimentares
    ADD CONSTRAINT planos_alimentares_pkey PRIMARY KEY (id);


--
-- Name: presencas presencas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.presencas
    ADD CONSTRAINT presencas_pkey PRIMARY KEY (id);


--
-- Name: registros_aula registros_aula_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.registros_aula
    ADD CONSTRAINT registros_aula_pkey PRIMARY KEY (id);


--
-- Name: registros_nutricionais registros_nutricionais_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.registros_nutricionais
    ADD CONSTRAINT registros_nutricionais_pkey PRIMARY KEY (id);


--
-- Name: relatorios_comportamento relatorios_comportamento_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.relatorios_comportamento
    ADD CONSTRAINT relatorios_comportamento_pkey PRIMARY KEY (id);


--
-- Name: responsaveis responsaveis_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.responsaveis
    ADD CONSTRAINT responsaveis_pkey PRIMARY KEY (id);


--
-- Name: restricoes_alimentares restricoes_alimentares_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.restricoes_alimentares
    ADD CONSTRAINT restricoes_alimentares_pkey PRIMARY KEY (id);


--
-- Name: sessoes_oficina sessoes_oficina_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessoes_oficina
    ADD CONSTRAINT sessoes_oficina_pkey PRIMARY KEY (id);


--
-- Name: sessoes_professores sessoes_professores_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessoes_professores
    ADD CONSTRAINT sessoes_professores_pkey PRIMARY KEY (id);


--
-- Name: sessoes_usuario sessoes_usuario_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessoes_usuario
    ADD CONSTRAINT sessoes_usuario_pkey PRIMARY KEY (id);


--
-- Name: tipos_moradia tipos_moradia_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tipos_moradia
    ADD CONSTRAINT tipos_moradia_pkey PRIMARY KEY (id);


--
-- Name: tokens_recuperacao_senha tokens_recuperacao_senha_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tokens_recuperacao_senha
    ADD CONSTRAINT tokens_recuperacao_senha_pkey PRIMARY KEY (id);


--
-- Name: transferencias_turma transferencias_turma_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.transferencias_turma
    ADD CONSTRAINT transferencias_turma_pkey PRIMARY KEY (id);


--
-- Name: turmas turmas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.turmas
    ADD CONSTRAINT turmas_pkey PRIMARY KEY (id);


--
-- Name: usuarios usuarios_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_pkey PRIMARY KEY (id);


--
-- Name: alertas_nutricionais_criancaId_resolvido_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "alertas_nutricionais_criancaId_resolvido_idx" ON public.alertas_nutricionais USING btree ("criancaId", resolvido);


--
-- Name: auditoria_createdAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "auditoria_createdAt_idx" ON public.auditoria USING btree ("createdAt");


--
-- Name: auditoria_entidade_entidadeId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "auditoria_entidade_entidadeId_idx" ON public.auditoria USING btree (entidade, "entidadeId");


--
-- Name: auditoria_usuarioId_createdAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "auditoria_usuarioId_createdAt_idx" ON public.auditoria USING btree ("usuarioId", "createdAt");


--
-- Name: chaves_integracao_apiKeyHash_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "chaves_integracao_apiKeyHash_key" ON public.chaves_integracao USING btree ("apiKeyHash");


--
-- Name: chaves_integracao_moduloOrigem_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "chaves_integracao_moduloOrigem_key" ON public.chaves_integracao USING btree ("moduloOrigem");


--
-- Name: criancas_bairro_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX criancas_bairro_idx ON public.criancas USING btree (bairro);


--
-- Name: criancas_cpf_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX criancas_cpf_key ON public.criancas USING btree (cpf);


--
-- Name: criancas_dataIngresso_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "criancas_dataIngresso_idx" ON public.criancas USING btree ("dataIngresso");


--
-- Name: criancas_nome_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX criancas_nome_idx ON public.criancas USING btree (nome);


--
-- Name: criancas_responsaveis_criancaId_responsavelId_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "criancas_responsaveis_criancaId_responsavelId_key" ON public.criancas_responsaveis USING btree ("criancaId", "responsavelId");


--
-- Name: criancas_responsaveis_responsavelId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "criancas_responsaveis_responsavelId_idx" ON public.criancas_responsaveis USING btree ("responsavelId");


--
-- Name: criancas_restricoes_alimentares_restricaoId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "criancas_restricoes_alimentares_restricaoId_idx" ON public.criancas_restricoes_alimentares USING btree ("restricaoId");


--
-- Name: criancas_serie_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX criancas_serie_idx ON public.criancas USING btree (serie);


--
-- Name: criancas_turmaId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "criancas_turmaId_idx" ON public.criancas USING btree ("turmaId");


--
-- Name: dias_nao_letivos_data_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX dias_nao_letivos_data_idx ON public.dias_nao_letivos USING btree (data);


--
-- Name: escolaridades_nome_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX escolaridades_nome_key ON public.escolaridades USING btree (nome);


--
-- Name: eventos_integracao_criancaId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "eventos_integracao_criancaId_idx" ON public.eventos_integracao USING btree ("criancaId");


--
-- Name: eventos_integracao_moduloOrigem_recebidoEm_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "eventos_integracao_moduloOrigem_recebidoEm_idx" ON public.eventos_integracao USING btree ("moduloOrigem", "recebidoEm");


--
-- Name: fechamentos_ranking_ano_mes_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX fechamentos_ranking_ano_mes_idx ON public.fechamentos_ranking USING btree (ano, mes);


--
-- Name: fechamentos_ranking_ativo_unico; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX fechamentos_ranking_ativo_unico ON public.fechamentos_ranking USING btree (tipo, ano, COALESCE(mes, 0)) WHERE ("reabertoEm" IS NULL);


--
-- Name: fechamentos_ranking_itens_fechamentoId_turmaId_posicao_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "fechamentos_ranking_itens_fechamentoId_turmaId_posicao_idx" ON public.fechamentos_ranking_itens USING btree ("fechamentoId", "turmaId", posicao);


--
-- Name: fechamentos_ranking_tipo_ano_mes_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX fechamentos_ranking_tipo_ano_mes_idx ON public.fechamentos_ranking USING btree (tipo, ano, mes);


--
-- Name: historico_aluno_criancaId_dataEvento_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "historico_aluno_criancaId_dataEvento_idx" ON public.historico_aluno USING btree ("criancaId", "dataEvento");


--
-- Name: horarios_professores_horarioId_professorId_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "horarios_professores_horarioId_professorId_key" ON public.horarios_professores USING btree ("horarioId", "professorId");


--
-- Name: horarios_professores_professorId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "horarios_professores_professorId_idx" ON public.horarios_professores USING btree ("professorId");


--
-- Name: horarios_recorrentes_oficinaId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "horarios_recorrentes_oficinaId_idx" ON public.horarios_recorrentes USING btree ("oficinaId");


--
-- Name: horarios_recorrentes_turmaId_diaSemana_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "horarios_recorrentes_turmaId_diaSemana_idx" ON public.horarios_recorrentes USING btree ("turmaId", "diaSemana");


--
-- Name: justificativas_presencaId_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "justificativas_presencaId_key" ON public.justificativas USING btree ("presencaId");


--
-- Name: justificativas_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX justificativas_status_idx ON public.justificativas USING btree (status);


--
-- Name: matriculas_oficinas_criancaId_oficinaId_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "matriculas_oficinas_criancaId_oficinaId_key" ON public.matriculas_oficinas USING btree ("criancaId", "oficinaId");


--
-- Name: matriculas_oficinas_oficinaId_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "matriculas_oficinas_oficinaId_status_idx" ON public.matriculas_oficinas USING btree ("oficinaId", status);


--
-- Name: metas_nutricionais_criancaId_situacao_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "metas_nutricionais_criancaId_situacao_idx" ON public.metas_nutricionais USING btree ("criancaId", situacao);


--
-- Name: oficinas_nome_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX oficinas_nome_key ON public.oficinas USING btree (nome);


--
-- Name: oficinas_slug_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX oficinas_slug_key ON public.oficinas USING btree (slug);


--
-- Name: planos_alimentares_criancaId_ativo_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "planos_alimentares_criancaId_ativo_idx" ON public.planos_alimentares USING btree ("criancaId", ativo);


--
-- Name: planos_alimentares_um_ativo_por_crianca; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX planos_alimentares_um_ativo_por_crianca ON public.planos_alimentares USING btree ("criancaId") WHERE ativo;


--
-- Name: presencas_criancaId_sessaoId_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "presencas_criancaId_sessaoId_key" ON public.presencas USING btree ("criancaId", "sessaoId");


--
-- Name: presencas_sessaoId_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "presencas_sessaoId_status_idx" ON public.presencas USING btree ("sessaoId", status);


--
-- Name: registros_aula_criancaId_data_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "registros_aula_criancaId_data_idx" ON public.registros_aula USING btree ("criancaId", data);


--
-- Name: registros_aula_oficinaId_data_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "registros_aula_oficinaId_data_idx" ON public.registros_aula USING btree ("oficinaId", data);


--
-- Name: registros_aula_professorId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "registros_aula_professorId_idx" ON public.registros_aula USING btree ("professorId");


--
-- Name: registros_aula_sessaoId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "registros_aula_sessaoId_idx" ON public.registros_aula USING btree ("sessaoId");


--
-- Name: registros_nutricionais_criancaId_data_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "registros_nutricionais_criancaId_data_idx" ON public.registros_nutricionais USING btree ("criancaId", data);


--
-- Name: relatorios_comportamento_criancaId_createdAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "relatorios_comportamento_criancaId_createdAt_idx" ON public.relatorios_comportamento USING btree ("criancaId", "createdAt");


--
-- Name: relatorios_comportamento_professorId_createdAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "relatorios_comportamento_professorId_createdAt_idx" ON public.relatorios_comportamento USING btree ("professorId", "createdAt");


--
-- Name: relatorios_comportamento_sessaoId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "relatorios_comportamento_sessaoId_idx" ON public.relatorios_comportamento USING btree ("sessaoId");


--
-- Name: relatorios_comportamento_status_createdAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "relatorios_comportamento_status_createdAt_idx" ON public.relatorios_comportamento USING btree (status, "createdAt");


--
-- Name: responsaveis_nome_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX responsaveis_nome_idx ON public.responsaveis USING btree (nome);


--
-- Name: restricoes_alimentares_nome_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX restricoes_alimentares_nome_key ON public.restricoes_alimentares USING btree (nome);


--
-- Name: sessoes_oficina_data_turmaId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "sessoes_oficina_data_turmaId_idx" ON public.sessoes_oficina USING btree (data, "turmaId");


--
-- Name: sessoes_oficina_horarioRecorrenteId_dataOriginal_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "sessoes_oficina_horarioRecorrenteId_dataOriginal_idx" ON public.sessoes_oficina USING btree ("horarioRecorrenteId", "dataOriginal");


--
-- Name: sessoes_oficina_horarioRecorrenteId_data_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "sessoes_oficina_horarioRecorrenteId_data_key" ON public.sessoes_oficina USING btree ("horarioRecorrenteId", data);


--
-- Name: sessoes_oficina_oficinaId_data_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "sessoes_oficina_oficinaId_data_idx" ON public.sessoes_oficina USING btree ("oficinaId", data);


--
-- Name: sessoes_professores_professorId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "sessoes_professores_professorId_idx" ON public.sessoes_professores USING btree ("professorId");


--
-- Name: sessoes_professores_sessaoId_professorId_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "sessoes_professores_sessaoId_professorId_key" ON public.sessoes_professores USING btree ("sessaoId", "professorId");


--
-- Name: sessoes_usuario_familiaId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "sessoes_usuario_familiaId_idx" ON public.sessoes_usuario USING btree ("familiaId");


--
-- Name: sessoes_usuario_tokenHash_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "sessoes_usuario_tokenHash_key" ON public.sessoes_usuario USING btree ("tokenHash");


--
-- Name: sessoes_usuario_usuarioId_revogadaEm_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "sessoes_usuario_usuarioId_revogadaEm_idx" ON public.sessoes_usuario USING btree ("usuarioId", "revogadaEm");


--
-- Name: tipos_moradia_nome_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tipos_moradia_nome_key ON public.tipos_moradia USING btree (nome);


--
-- Name: tokens_recuperacao_senha_tokenHash_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "tokens_recuperacao_senha_tokenHash_key" ON public.tokens_recuperacao_senha USING btree ("tokenHash");


--
-- Name: tokens_recuperacao_senha_usuarioId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "tokens_recuperacao_senha_usuarioId_idx" ON public.tokens_recuperacao_senha USING btree ("usuarioId");


--
-- Name: transferencias_turma_criancaId_createdAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "transferencias_turma_criancaId_createdAt_idx" ON public.transferencias_turma USING btree ("criancaId", "createdAt");


--
-- Name: turmas_nome_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX turmas_nome_key ON public.turmas USING btree (nome);


--
-- Name: usuarios_email_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX usuarios_email_key ON public.usuarios USING btree (email);


--
-- Name: usuarios_role_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX usuarios_role_idx ON public.usuarios USING btree (role);


--
-- Name: auditoria auditoria_imutavel; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER auditoria_imutavel BEFORE DELETE OR UPDATE ON public.auditoria FOR EACH ROW EXECUTE FUNCTION public.auditoria_imutavel();


--
-- Name: fechamentos_ranking fechamento_ranking_imutavel; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER fechamento_ranking_imutavel BEFORE DELETE OR UPDATE ON public.fechamentos_ranking FOR EACH ROW EXECUTE FUNCTION public.fechamento_ranking_imutavel();


--
-- Name: fechamentos_ranking_itens fechamento_ranking_item_imutavel; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER fechamento_ranking_item_imutavel BEFORE DELETE OR UPDATE ON public.fechamentos_ranking_itens FOR EACH ROW EXECUTE FUNCTION public.fechamento_ranking_item_imutavel();


--
-- Name: relatorios_comportamento relatorio_comportamento_imutavel; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER relatorio_comportamento_imutavel BEFORE DELETE OR UPDATE ON public.relatorios_comportamento FOR EACH ROW EXECUTE FUNCTION public.relatorio_comportamento_imutavel();


--
-- Name: alertas_nutricionais alertas_nutricionais_criancaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alertas_nutricionais
    ADD CONSTRAINT "alertas_nutricionais_criancaId_fkey" FOREIGN KEY ("criancaId") REFERENCES public.criancas(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: alertas_nutricionais alertas_nutricionais_resolvidoPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alertas_nutricionais
    ADD CONSTRAINT "alertas_nutricionais_resolvidoPorId_fkey" FOREIGN KEY ("resolvidoPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: auditoria auditoria_usuarioId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.auditoria
    ADD CONSTRAINT "auditoria_usuarioId_fkey" FOREIGN KEY ("usuarioId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: criancas criancas_atualizadoPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.criancas
    ADD CONSTRAINT "criancas_atualizadoPorId_fkey" FOREIGN KEY ("atualizadoPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: criancas criancas_criadoPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.criancas
    ADD CONSTRAINT "criancas_criadoPorId_fkey" FOREIGN KEY ("criadoPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: criancas criancas_escolaridadeMaeId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.criancas
    ADD CONSTRAINT "criancas_escolaridadeMaeId_fkey" FOREIGN KEY ("escolaridadeMaeId") REFERENCES public.escolaridades(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: criancas criancas_escolaridadePaiId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.criancas
    ADD CONSTRAINT "criancas_escolaridadePaiId_fkey" FOREIGN KEY ("escolaridadePaiId") REFERENCES public.escolaridades(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: criancas_responsaveis criancas_responsaveis_criancaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.criancas_responsaveis
    ADD CONSTRAINT "criancas_responsaveis_criancaId_fkey" FOREIGN KEY ("criancaId") REFERENCES public.criancas(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: criancas_responsaveis criancas_responsaveis_responsavelId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.criancas_responsaveis
    ADD CONSTRAINT "criancas_responsaveis_responsavelId_fkey" FOREIGN KEY ("responsavelId") REFERENCES public.responsaveis(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: criancas_restricoes_alimentares criancas_restricoes_alimentares_criancaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.criancas_restricoes_alimentares
    ADD CONSTRAINT "criancas_restricoes_alimentares_criancaId_fkey" FOREIGN KEY ("criancaId") REFERENCES public.criancas(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: criancas_restricoes_alimentares criancas_restricoes_alimentares_restricaoId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.criancas_restricoes_alimentares
    ADD CONSTRAINT "criancas_restricoes_alimentares_restricaoId_fkey" FOREIGN KEY ("restricaoId") REFERENCES public.restricoes_alimentares(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: criancas criancas_tipoMoradiaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.criancas
    ADD CONSTRAINT "criancas_tipoMoradiaId_fkey" FOREIGN KEY ("tipoMoradiaId") REFERENCES public.tipos_moradia(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: criancas criancas_turmaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.criancas
    ADD CONSTRAINT "criancas_turmaId_fkey" FOREIGN KEY ("turmaId") REFERENCES public.turmas(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: dias_nao_letivos dias_nao_letivos_turmaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dias_nao_letivos
    ADD CONSTRAINT "dias_nao_letivos_turmaId_fkey" FOREIGN KEY ("turmaId") REFERENCES public.turmas(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: eventos_integracao eventos_integracao_criancaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eventos_integracao
    ADD CONSTRAINT "eventos_integracao_criancaId_fkey" FOREIGN KEY ("criancaId") REFERENCES public.criancas(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: fechamentos_ranking fechamentos_ranking_criadoPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.fechamentos_ranking
    ADD CONSTRAINT "fechamentos_ranking_criadoPorId_fkey" FOREIGN KEY ("criadoPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: fechamentos_ranking_itens fechamentos_ranking_itens_criancaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.fechamentos_ranking_itens
    ADD CONSTRAINT "fechamentos_ranking_itens_criancaId_fkey" FOREIGN KEY ("criancaId") REFERENCES public.criancas(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: fechamentos_ranking_itens fechamentos_ranking_itens_fechamentoId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.fechamentos_ranking_itens
    ADD CONSTRAINT "fechamentos_ranking_itens_fechamentoId_fkey" FOREIGN KEY ("fechamentoId") REFERENCES public.fechamentos_ranking(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: fechamentos_ranking_itens fechamentos_ranking_itens_turmaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.fechamentos_ranking_itens
    ADD CONSTRAINT "fechamentos_ranking_itens_turmaId_fkey" FOREIGN KEY ("turmaId") REFERENCES public.turmas(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: fechamentos_ranking fechamentos_ranking_reabertoPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.fechamentos_ranking
    ADD CONSTRAINT "fechamentos_ranking_reabertoPorId_fkey" FOREIGN KEY ("reabertoPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: historico_aluno historico_aluno_criancaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.historico_aluno
    ADD CONSTRAINT "historico_aluno_criancaId_fkey" FOREIGN KEY ("criancaId") REFERENCES public.criancas(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: historico_aluno historico_aluno_registradoPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.historico_aluno
    ADD CONSTRAINT "historico_aluno_registradoPorId_fkey" FOREIGN KEY ("registradoPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: horarios_professores horarios_professores_horarioId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.horarios_professores
    ADD CONSTRAINT "horarios_professores_horarioId_fkey" FOREIGN KEY ("horarioId") REFERENCES public.horarios_recorrentes(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: horarios_professores horarios_professores_professorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.horarios_professores
    ADD CONSTRAINT "horarios_professores_professorId_fkey" FOREIGN KEY ("professorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: horarios_recorrentes horarios_recorrentes_oficinaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.horarios_recorrentes
    ADD CONSTRAINT "horarios_recorrentes_oficinaId_fkey" FOREIGN KEY ("oficinaId") REFERENCES public.oficinas(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: horarios_recorrentes horarios_recorrentes_turmaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.horarios_recorrentes
    ADD CONSTRAINT "horarios_recorrentes_turmaId_fkey" FOREIGN KEY ("turmaId") REFERENCES public.turmas(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: justificativas justificativas_avaliadaPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.justificativas
    ADD CONSTRAINT "justificativas_avaliadaPorId_fkey" FOREIGN KEY ("avaliadaPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: justificativas justificativas_presencaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.justificativas
    ADD CONSTRAINT "justificativas_presencaId_fkey" FOREIGN KEY ("presencaId") REFERENCES public.presencas(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: justificativas justificativas_registradaPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.justificativas
    ADD CONSTRAINT "justificativas_registradaPorId_fkey" FOREIGN KEY ("registradaPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: matriculas_oficinas matriculas_oficinas_alteradoPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.matriculas_oficinas
    ADD CONSTRAINT "matriculas_oficinas_alteradoPorId_fkey" FOREIGN KEY ("alteradoPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: matriculas_oficinas matriculas_oficinas_criancaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.matriculas_oficinas
    ADD CONSTRAINT "matriculas_oficinas_criancaId_fkey" FOREIGN KEY ("criancaId") REFERENCES public.criancas(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: matriculas_oficinas matriculas_oficinas_oficinaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.matriculas_oficinas
    ADD CONSTRAINT "matriculas_oficinas_oficinaId_fkey" FOREIGN KEY ("oficinaId") REFERENCES public.oficinas(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: metas_nutricionais metas_nutricionais_criadoPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.metas_nutricionais
    ADD CONSTRAINT "metas_nutricionais_criadoPorId_fkey" FOREIGN KEY ("criadoPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: metas_nutricionais metas_nutricionais_criancaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.metas_nutricionais
    ADD CONSTRAINT "metas_nutricionais_criancaId_fkey" FOREIGN KEY ("criancaId") REFERENCES public.criancas(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: metas_nutricionais metas_nutricionais_encerradaPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.metas_nutricionais
    ADD CONSTRAINT "metas_nutricionais_encerradaPorId_fkey" FOREIGN KEY ("encerradaPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: parametros_sistema parametros_sistema_atualizadoPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.parametros_sistema
    ADD CONSTRAINT "parametros_sistema_atualizadoPorId_fkey" FOREIGN KEY ("atualizadoPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: planos_alimentares planos_alimentares_criadoPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.planos_alimentares
    ADD CONSTRAINT "planos_alimentares_criadoPorId_fkey" FOREIGN KEY ("criadoPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: planos_alimentares planos_alimentares_criancaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.planos_alimentares
    ADD CONSTRAINT "planos_alimentares_criancaId_fkey" FOREIGN KEY ("criancaId") REFERENCES public.criancas(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: planos_alimentares planos_alimentares_encerradoPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.planos_alimentares
    ADD CONSTRAINT "planos_alimentares_encerradoPorId_fkey" FOREIGN KEY ("encerradoPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: presencas presencas_criancaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.presencas
    ADD CONSTRAINT "presencas_criancaId_fkey" FOREIGN KEY ("criancaId") REFERENCES public.criancas(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: presencas presencas_registradaPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.presencas
    ADD CONSTRAINT "presencas_registradaPorId_fkey" FOREIGN KEY ("registradaPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: presencas presencas_sessaoId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.presencas
    ADD CONSTRAINT "presencas_sessaoId_fkey" FOREIGN KEY ("sessaoId") REFERENCES public.sessoes_oficina(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: registros_aula registros_aula_criancaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.registros_aula
    ADD CONSTRAINT "registros_aula_criancaId_fkey" FOREIGN KEY ("criancaId") REFERENCES public.criancas(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: registros_aula registros_aula_oficinaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.registros_aula
    ADD CONSTRAINT "registros_aula_oficinaId_fkey" FOREIGN KEY ("oficinaId") REFERENCES public.oficinas(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: registros_aula registros_aula_professorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.registros_aula
    ADD CONSTRAINT "registros_aula_professorId_fkey" FOREIGN KEY ("professorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: registros_aula registros_aula_sessaoId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.registros_aula
    ADD CONSTRAINT "registros_aula_sessaoId_fkey" FOREIGN KEY ("sessaoId") REFERENCES public.sessoes_oficina(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: registros_nutricionais registros_nutricionais_criancaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.registros_nutricionais
    ADD CONSTRAINT "registros_nutricionais_criancaId_fkey" FOREIGN KEY ("criancaId") REFERENCES public.criancas(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: registros_nutricionais registros_nutricionais_registradoPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.registros_nutricionais
    ADD CONSTRAINT "registros_nutricionais_registradoPorId_fkey" FOREIGN KEY ("registradoPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: relatorios_comportamento relatorios_comportamento_contatoPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.relatorios_comportamento
    ADD CONSTRAINT "relatorios_comportamento_contatoPorId_fkey" FOREIGN KEY ("contatoPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: relatorios_comportamento relatorios_comportamento_criancaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.relatorios_comportamento
    ADD CONSTRAINT "relatorios_comportamento_criancaId_fkey" FOREIGN KEY ("criancaId") REFERENCES public.criancas(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: relatorios_comportamento relatorios_comportamento_lidoPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.relatorios_comportamento
    ADD CONSTRAINT "relatorios_comportamento_lidoPorId_fkey" FOREIGN KEY ("lidoPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: relatorios_comportamento relatorios_comportamento_professorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.relatorios_comportamento
    ADD CONSTRAINT "relatorios_comportamento_professorId_fkey" FOREIGN KEY ("professorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: relatorios_comportamento relatorios_comportamento_sessaoId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.relatorios_comportamento
    ADD CONSTRAINT "relatorios_comportamento_sessaoId_fkey" FOREIGN KEY ("sessaoId") REFERENCES public.sessoes_oficina(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: sessoes_oficina sessoes_oficina_alteradaPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessoes_oficina
    ADD CONSTRAINT "sessoes_oficina_alteradaPorId_fkey" FOREIGN KEY ("alteradaPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: sessoes_oficina sessoes_oficina_criadaPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessoes_oficina
    ADD CONSTRAINT "sessoes_oficina_criadaPorId_fkey" FOREIGN KEY ("criadaPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: sessoes_oficina sessoes_oficina_horarioRecorrenteId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessoes_oficina
    ADD CONSTRAINT "sessoes_oficina_horarioRecorrenteId_fkey" FOREIGN KEY ("horarioRecorrenteId") REFERENCES public.horarios_recorrentes(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: sessoes_oficina sessoes_oficina_oficinaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessoes_oficina
    ADD CONSTRAINT "sessoes_oficina_oficinaId_fkey" FOREIGN KEY ("oficinaId") REFERENCES public.oficinas(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: sessoes_oficina sessoes_oficina_turmaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessoes_oficina
    ADD CONSTRAINT "sessoes_oficina_turmaId_fkey" FOREIGN KEY ("turmaId") REFERENCES public.turmas(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: sessoes_professores sessoes_professores_professorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessoes_professores
    ADD CONSTRAINT "sessoes_professores_professorId_fkey" FOREIGN KEY ("professorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: sessoes_professores sessoes_professores_sessaoId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessoes_professores
    ADD CONSTRAINT "sessoes_professores_sessaoId_fkey" FOREIGN KEY ("sessaoId") REFERENCES public.sessoes_oficina(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: sessoes_usuario sessoes_usuario_usuarioId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessoes_usuario
    ADD CONSTRAINT "sessoes_usuario_usuarioId_fkey" FOREIGN KEY ("usuarioId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: tokens_recuperacao_senha tokens_recuperacao_senha_usuarioId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tokens_recuperacao_senha
    ADD CONSTRAINT "tokens_recuperacao_senha_usuarioId_fkey" FOREIGN KEY ("usuarioId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: transferencias_turma transferencias_turma_alteradoPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.transferencias_turma
    ADD CONSTRAINT "transferencias_turma_alteradoPorId_fkey" FOREIGN KEY ("alteradoPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: transferencias_turma transferencias_turma_criancaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.transferencias_turma
    ADD CONSTRAINT "transferencias_turma_criancaId_fkey" FOREIGN KEY ("criancaId") REFERENCES public.criancas(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: transferencias_turma transferencias_turma_deTurmaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.transferencias_turma
    ADD CONSTRAINT "transferencias_turma_deTurmaId_fkey" FOREIGN KEY ("deTurmaId") REFERENCES public.turmas(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: transferencias_turma transferencias_turma_paraTurmaId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.transferencias_turma
    ADD CONSTRAINT "transferencias_turma_paraTurmaId_fkey" FOREIGN KEY ("paraTurmaId") REFERENCES public.turmas(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: usuarios usuarios_criadoPorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT "usuarios_criadoPorId_fkey" FOREIGN KEY ("criadoPorId") REFERENCES public.usuarios(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- PostgreSQL database dump complete
--


