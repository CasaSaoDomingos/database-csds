// prisma/seed-demo.ts
// DML: dados FICTÍCIOS de demonstração, para ver todas as telas do sistema cheias.
//
// Cria cerca de 50 alunos em 4 turmas, 7 oficinas, uns 5 meses de aulas com chamada e
// estrelas, justificativas, notas, relatos, histórico, responsáveis, medições com alertas
// de IMC, planos alimentares, metas, fechamentos mensais do ranking e auditoria.
//
// Uso (depois de `npm run db:deploy` e `npm run db:seed`):
//   npm run db:seed:demo
// O banco não pode ter alunos: para começar do zero, rode antes `npm run db:limpar -- --confirmar`.
//
// As datas são relativas a hoje (fuso de Fortaleza, o mesmo da API). Dois cenários ficam prontos:
//   - Ranking ao vivo: a chamada do último dia de aula (hoje, se tiver aula) fica em aberto em
//     todas as turmas. Na Manhã A, dois alunos novos estão com 3 de 4 avaliações no mês e entram
//     no ranking quando a chamada é feita.
//   - Alerta de IMC: registrar uma medição com peso menor que a última abre um alerta na hora.
//
// Todos os nomes, CPFs, telefones, e-mails e endereços são inventados.
// Usuários de demonstração: *@demo.csds.local, senha "Teste@123". NÃO rode em produção.

import "dotenv/config"
import { randomUUID } from "node:crypto"
import { Prisma, PrismaClient } from "@prisma/client"
import { PrismaPg } from "@prisma/adapter-pg"

const databaseUrl = process.env.DATABASE_URL
if (!databaseUrl) throw new Error("DATABASE_URL não configurada no .env")
const prisma = new PrismaClient({ adapter: new PrismaPg({ connectionString: databaseUrl, max: 1 }) })

// Hash bcrypt de "Teste@123" (custo 12), o mesmo de sql/dml/dados-teste.sql.
const SENHA_TESTE_HASH = "$2b$12$DjLVmiopQnh9BDExDNp5le5RO1OZQxA8R7XNeVFZ7mAb4O6AZ5NeS"
const MIN_AVALIACOES_MES = 4 // padrão de RANKING_MIN_AVALIACOES_MES na API
const LIMITE_FECHAMENTO = 10 // o fechamento guarda o top 10 de cada turma, como a API

// ---------------------------------------------------------------------------
// Sorteio com semente fixa: os mesmos alunos e perfis a cada execução.
// ---------------------------------------------------------------------------
let estado = 20_261_219
function sorte() {
  estado = (estado + 0x6d2b79f5) >>> 0
  let t = estado
  t = Math.imul(t ^ (t >>> 15), t | 1)
  t ^= t + Math.imul(t ^ (t >>> 7), t | 61)
  return ((t ^ (t >>> 14)) >>> 0) / 4_294_967_296
}
const entre = (min: number, max: number) => min + sorte() * (max - min)
const inteiro = (min: number, max: number) => Math.floor(entre(min, max + 1))
const chance = (p: number) => sorte() < p
const um = <T>(lista: readonly T[]): T => lista[Math.floor(sorte() * lista.length)]
const embaralhar = <T>(lista: T[]): T[] => {
  const copia = [...lista]
  for (let i = copia.length - 1; i > 0; i--) {
    const j = Math.floor(sorte() * (i + 1))
    ;[copia[i], copia[j]] = [copia[j], copia[i]]
  }
  return copia
}

// ---------------------------------------------------------------------------
// Datas (só dia, em UTC à meia-noite, como as colunas @db.Date)
// ---------------------------------------------------------------------------
const DIA_MS = 86_400_000
const hoje = (() => {
  const iso = new Intl.DateTimeFormat("en-CA", {
    timeZone: "America/Fortaleza",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).format(new Date())
  return new Date(`${iso}T00:00:00.000Z`)
})()
const somarDias = (d: Date, n: number) => new Date(d.getTime() + n * DIA_MS)
const iso = (d: Date) => d.toISOString().slice(0, 10)
const dataBr = (d: Date) => iso(d).split("-").reverse().join("/")
const diaDoMes = (ano: number, mes0: number, dia: number) => new Date(Date.UTC(ano, mes0, dia))
// Instante de um horário local de Fortaleza (UTC-3 fixo) naquele dia.
const noHorario = (d: Date, hora: string) => new Date(`${iso(d)}T${hora}:00.000-03:00`)
// Nada fica no futuro: um instante de hoje depois de agora volta para alguns minutos atrás.
const AGORA = new Date()
const noPassado = (instante: Date) => (instante < AGORA ? instante : new Date(AGORA.getTime() - 5 * 60_000))
const anosEntre = (de: Date, ate: Date) => (ate.getTime() - de.getTime()) / (365.25 * DIA_MS)

// Janela de aulas: do 1º dia de 5 meses atrás até 3 semanas à frente.
const INICIO = diaDoMes(hoje.getUTCFullYear(), hoje.getUTCMonth() - 5, 1)
const FIM = somarDias(hoje, 21)

// ---------------------------------------------------------------------------
// Números no formato da API (vírgula decimal)
// ---------------------------------------------------------------------------
const numero = (valor: number, casas: number) =>
  valor.toLocaleString("pt-BR", { minimumFractionDigits: casas, maximumFractionDigits: casas })
const calcularImc = (pesoKg: number, alturaM: number) => Math.round((pesoKg / (alturaM * alturaM)) * 10) / 10

// CPF fictício com dígitos verificadores válidos (a API confere os dígitos ao editar a ficha).
function cpfFicticio(sequencia: number) {
  const base = `9${String(sequencia).padStart(8, "0")}`.split("").map(Number)
  for (const tamanho of [9, 10]) {
    let soma = 0
    for (let i = 0; i < tamanho; i++) soma += base[i] * (tamanho + 1 - i)
    const resto = (soma * 10) % 11
    base.push(resto === 10 ? 0 : resto)
  }
  return base.join("")
}
const celular = () => `4799${String(inteiro(1_000_000, 9_999_999))}`

// ---------------------------------------------------------------------------
// Catálogos fictícios
// ---------------------------------------------------------------------------
const NOMES_F = [
  "Alice", "Ana Clara", "Beatriz", "Camila", "Clara", "Eduarda", "Emanuelly", "Gabriela", "Giovana", "Helena",
  "Isabela", "Júlia", "Kauane", "Larissa", "Laura", "Lívia", "Lorena", "Manuela", "Maria Eduarda", "Mariana",
  "Melissa", "Nicole", "Rafaela", "Sofia", "Valentina", "Vitória", "Yasmin",
]
const NOMES_M = [
  "Arthur", "Benjamin", "Bernardo", "Bruno", "Caio", "Davi", "Enzo", "Felipe", "Gabriel", "Gustavo", "Heitor",
  "Henrique", "João Pedro", "Kauã", "Lorenzo", "Lucas", "Matheus", "Miguel", "Murilo", "Nicolas", "Otávio",
  "Pedro", "Rafael", "Ryan", "Samuel", "Theo", "Vinícius",
]
const SOBRENOMES = [
  "Souza", "Silva", "Santos", "Oliveira", "Pereira", "Lima", "Costa", "Rodrigues", "Almeida", "Nascimento",
  "Ferreira", "Carvalho", "Gomes", "Martins", "Rocha", "Ribeiro", "Alves", "Barbosa", "Moreira", "Teixeira",
  "Cardoso", "Mendes", "Freitas", "Nunes", "Pinto", "Vieira", "Monteiro", "Correia", "Batista", "Ramos",
  "Fonseca", "Machado", "Campos", "Duarte", "Farias", "Cavalcanti", "Prado", "Siqueira", "Xavier", "Andrade",
  "Brito", "Castro", "Dias", "Lopes",
]
const MAES = [
  "Adriana", "Aline", "Andreia", "Cláudia", "Cristiane", "Daniela", "Elaine", "Fabiana", "Francielle", "Jéssica",
  "Joana", "Juliana", "Kelly", "Luciana", "Márcia", "Michele", "Patrícia", "Priscila", "Rosana", "Sandra",
  "Simone", "Tatiane", "Vanessa", "Rose",
]
const PAIS = [
  "Alexandre", "Anderson", "Carlos", "Cleber", "Diego", "Edson", "Fábio", "Jefferson", "José", "Leandro",
  "Marcelo", "Marcos", "Paulo", "Roberto", "Rodrigo", "Sérgio", "Thiago", "Wagner",
]
const AVOS = ["Rita", "Tereza", "Maria José", "Neusa", "Lurdes", "Iracema"]
const PROFISSOES_MAE = [
  "Diarista", "Auxiliar de limpeza", "Costureira", "Atendente", "Operadora de caixa", "Cozinheira", "Do lar",
  "Recepcionista", "Manicure", "Auxiliar de produção", "Cuidadora de idosos", "Vendedora",
]
const PROFISSOES_PAI = [
  "Pedreiro", "Motorista", "Pescador", "Servente de obras", "Mecânico", "Auxiliar de produção", "Porteiro",
  "Entregador", "Eletricista", "Vigilante", "Catador de recicláveis",
]
const LOCAIS_TRABALHO = [
  "Residências no Centro", "Supermercado do bairro", "Indústria de pescados", "Porto", "Obra no Fazenda",
  "Restaurante na Beira-Rio", "Loja no Centro", "Condomínio na Praia Brava",
]
const BAIRROS: [string, string][] = [
  ["São Vicente", "88309"], ["Cordeiros", "88311"], ["Cidade Nova", "88308"], ["Fazenda", "88306"],
  ["Dom Bosco", "88307"], ["Ressacada", "88307"], ["São Judas", "88303"], ["Centro", "88301"],
]
const RUAS = [
  "Rua das Flores", "Rua Brusque", "Rua Uruguai", "Rua Itália", "Rua Chile", "Servidão Esperança",
  "Rua dos Pescadores", "Rua Blumenau", "Rua Guarani", "Travessa Boa Vista", "Rua Lauro Müller", "Rua do Porto",
]
const ESCOLAS = [
  "EEB Professora Hilda Demo", "EM Jardim das Flores", "EBM Vila Esperança", "EEB Rio Novo", "EM Maré Alta",
]
const AUTORIZADOS = ["Mãe", "Mãe e avó", "Pai e mãe", "Mãe e tia", "Avó", "Mãe, pai e irmão mais velho"]

// ---------------------------------------------------------------------------
// Equipe, turmas e oficinas
// ---------------------------------------------------------------------------
type Usuario = { id: string; nome: string; email: string; role: "COORDENADOR" | "PROFESSOR"; ativo: boolean }
const usuario = (nome: string, email: string, role: Usuario["role"], ativo = true): Usuario => ({
  id: randomUUID(),
  nome,
  email: `${email}@demo.csds.local`,
  role,
  ativo,
})
const COORD = usuario("Marta Albuquerque", "coordenacao", "COORDENADOR")
const COORD2 = usuario("Paulo Henrique Vidal", "coordenacao2", "COORDENADOR")
const PROF = {
  judo: usuario("Ricardo Tanaka", "judo", "PROFESSOR"),
  reforco: usuario("Aline Ferraz", "reforco", "PROFESSOR"),
  reforco2: usuario("Bianca Nogueira", "reforco2", "PROFESSOR"),
  musica: usuario("Diego Martins", "musica", "PROFESSOR"),
  artes: usuario("Camila Rocha", "artes", "PROFESSOR"),
  esporte: usuario("Leonardo Prado", "esportes", "PROFESSOR"),
  informatica: usuario("Sofia Lemos", "informatica", "PROFESSOR"),
  teatro: usuario("Rafael Antunes", "teatro", "PROFESSOR", false), // desligado junto com a oficina de teatro
}
const USUARIOS = [COORD, COORD2, ...Object.values(PROF)]

type Oficina = { id: string; nome: string; slug: string; descricao: string; local: string; categoria: string; ativa: boolean }
const oficina = (nome: string, slug: string, categoria: string, local: string, descricao: string, ativa = true): Oficina => ({
  id: randomUUID(),
  nome,
  slug,
  categoria,
  local,
  descricao,
  ativa,
})
const OF = {
  judo: oficina("Judô", "judo", "Esporte", "Tatame", "Iniciação ao judô, disciplina e respeito ao colega."),
  futsal: oficina("Futsal", "futsal", "Esporte", "Quadra", "Treino de futsal com foco em trabalho em equipe."),
  reforco: oficina("Reforço Pedagógico", "reforco-pedagogico", "Educação", "Sala 1", "Apoio em leitura, escrita e matemática."),
  musica: oficina("Música", "musica", "Arte e cultura", "Sala 2", "Flauta, percussão e canto coral."),
  artes: oficina("Artes Visuais", "artes-visuais", "Arte e cultura", "Ateliê", "Desenho, pintura e reciclagem criativa."),
  informatica: oficina("Informática", "informatica", "Tecnologia", "Laboratório", "Digitação, internet segura e primeiros passos em programação."),
  teatro: oficina("Teatro", "teatro", "Arte e cultura", "Auditório", "Oficina encerrada; fica no histórico das matrículas.", false),
}
const PROFESSOR_DA_OFICINA: Record<string, Usuario[]> = {
  [OF.judo.id]: [PROF.judo],
  [OF.futsal.id]: [PROF.esporte],
  [OF.reforco.id]: [PROF.reforco, PROF.reforco2],
  [OF.musica.id]: [PROF.musica],
  [OF.artes.id]: [PROF.artes],
  [OF.informatica.id]: [PROF.informatica],
}

type Turma = { id: string; nome: string; idades: [number, number]; grade: [number, Oficina, string, string, Usuario][] }
// Grade semanal: [dia da semana (1 = segunda), oficina, início, fim, professor]
const TURMAS: Turma[] = [
  {
    id: randomUUID(),
    nome: "Manhã A",
    idades: [6, 9],
    grade: [
      [1, OF.judo, "08:00", "09:30", PROF.judo],
      [2, OF.reforco, "08:00", "09:30", PROF.reforco],
      [3, OF.musica, "08:00", "09:30", PROF.musica],
      [4, OF.reforco, "08:00", "09:30", PROF.reforco],
      [5, OF.futsal, "08:00", "09:30", PROF.esporte],
    ],
  },
  {
    id: randomUUID(),
    nome: "Manhã B",
    idades: [8, 11],
    grade: [
      [1, OF.reforco, "09:45", "11:15", PROF.reforco],
      [2, OF.judo, "09:45", "11:15", PROF.judo],
      [3, OF.artes, "09:45", "11:15", PROF.artes],
      [4, OF.informatica, "09:45", "11:15", PROF.informatica],
      [5, OF.futsal, "09:45", "11:15", PROF.esporte],
    ],
  },
  {
    id: randomUUID(),
    nome: "Tarde A",
    idades: [9, 12],
    grade: [
      [1, OF.musica, "13:30", "15:00", PROF.musica],
      [2, OF.informatica, "13:30", "15:00", PROF.informatica],
      [3, OF.reforco, "13:30", "15:00", PROF.reforco2],
      [4, OF.judo, "13:30", "15:00", PROF.judo],
      [5, OF.artes, "13:30", "15:00", PROF.artes],
    ],
  },
  {
    id: randomUUID(),
    nome: "Tarde B",
    idades: [11, 14],
    grade: [
      [1, OF.artes, "15:15", "16:45", PROF.artes],
      [2, OF.reforco, "15:15", "16:45", PROF.reforco2],
      [3, OF.informatica, "15:15", "16:45", PROF.informatica],
      [4, OF.musica, "15:15", "16:45", PROF.musica],
      [5, OF.futsal, "15:15", "16:45", PROF.esporte],
    ],
  },
]
const TURMA = Object.fromEntries(TURMAS.map((t) => [t.nome, t])) as Record<string, Turma>
const oficinasDaTurma = (t: Turma) => [...new Map(t.grade.map(([, o]) => [o.id, o])).values()]

// ---------------------------------------------------------------------------
// Dias não letivos: feriados nacionais, recesso de julho, formação e reunião de pais
// ---------------------------------------------------------------------------
type DiaNaoLetivo = { id: string; data: Date; descricao: string; turmaId: string | null }
const diasNaoLetivos: DiaNaoLetivo[] = []
const FERIADOS: [number, number, string][] = [
  [0, 1, "Confraternização Universal"], [3, 21, "Tiradentes"], [4, 1, "Dia do Trabalho"],
  [8, 7, "Independência do Brasil"], [9, 12, "Nossa Senhora Aparecida"], [10, 2, "Finados"],
  [10, 15, "Proclamação da República"], [10, 20, "Dia da Consciência Negra"], [11, 25, "Natal"],
]
for (let ano = INICIO.getUTCFullYear(); ano <= FIM.getUTCFullYear(); ano++) {
  for (const [mes0, dia, descricao] of FERIADOS) {
    const data = diaDoMes(ano, mes0, dia)
    if (data >= INICIO && data <= FIM) diasNaoLetivos.push({ id: randomUUID(), data, descricao, turmaId: null })
  }
  for (let dia = 14; dia <= 25; dia++) {
    const data = diaDoMes(ano, 6, dia)
    if (data >= INICIO && data <= FIM && data.getUTCDay() % 6 !== 0) {
      diasNaoLetivos.push({ id: randomUUID(), data, descricao: "Recesso escolar de julho", turmaId: null })
    }
  }
}
const diaUtilPerto = (d: Date) => {
  let data = d
  while (data.getUTCDay() % 6 === 0 || diasNaoLetivos.some((x) => +x.data === +data)) data = somarDias(data, 1)
  return data
}
diasNaoLetivos.push({ id: randomUUID(), data: diaUtilPerto(somarDias(hoje, -45)), descricao: "Formação da equipe pedagógica", turmaId: null })
diasNaoLetivos.push({
  id: randomUUID(),
  data: diaUtilPerto(somarDias(hoje, -24)),
  descricao: "Reunião de pais da turma",
  turmaId: TURMA["Manhã A"].id,
})
diasNaoLetivos.push({ id: randomUUID(), data: diaUtilPerto(somarDias(hoje, 12)), descricao: "Passeio de encerramento", turmaId: null })
// Quando a coordenação cancelou ou remarcou: dois dias antes da aula, mas nunca depois de ontem.
const alteradaEm = (s: { data: Date; dataOriginal?: Date }) => {
  const dia = somarDias(s.dataOriginal ?? s.data, -2)
  return noHorario(dia < hoje ? dia : somarDias(hoje, -1), "17:00")
}
const naoLetivo = (data: Date, turmaId: string) =>
  diasNaoLetivos.some((d) => +d.data === +data && (d.turmaId === null || d.turmaId === turmaId))

// ---------------------------------------------------------------------------
// Horários semanais e aulas
// ---------------------------------------------------------------------------
type Horario = { id: string; turma: Turma; oficina: Oficina; diaSemana: number; inicio: string; fim: string; professor: Usuario }
type Sessao = {
  id: string
  horario: Horario
  data: Date
  status: "AGENDADA" | "REALIZADA" | "CANCELADA"
  professores: Usuario[]
  aberta: boolean // chamada ainda não feita (último dia de aula e uma atrasada)
  justificativaAlteracao?: string
  dataOriginal?: Date
}
const horarios: Horario[] = TURMAS.flatMap((turma) =>
  turma.grade.map(([diaSemana, of, inicio, fim, professor]) => ({ id: randomUUID(), turma, oficina: of, diaSemana, inicio, fim, professor })),
)
const sessoes: Sessao[] = []
for (let data = INICIO; data <= FIM; data = somarDias(data, 1)) {
  for (const h of horarios) {
    if (h.diaSemana !== data.getUTCDay() || naoLetivo(data, h.turma.id)) continue
    sessoes.push({
      id: randomUUID(),
      horario: h,
      data,
      status: data <= hoje ? "REALIZADA" : "AGENDADA",
      professores: [h.professor],
      aberta: false,
    })
  }
}
// Chamada em aberto: o último dia com aula até hoje, em todas as turmas (o cenário do ranking
// ao vivo), e uma aula atrasada da Tarde B, para aparecer como pendente.
const ultimoDiaDeAula = new Date(Math.max(...sessoes.filter((s) => s.data <= hoje).map((s) => +s.data)))
for (const s of sessoes) if (+s.data === +ultimoDiaDeAula) Object.assign(s, { aberta: true, status: "AGENDADA" })
const atrasada = sessoes.filter((s) => s.horario.turma.nome === "Tarde B" && s.data < ultimoDiaDeAula).at(-1)
if (atrasada) Object.assign(atrasada, { aberta: true, status: "AGENDADA" })

// Três aulas canceladas no passado e uma remarcada no futuro.
const MOTIVOS_CANCELAMENTO = [
  "Chuva forte alagou a quadra e a rua de acesso.",
  "Professor em formação da prefeitura.",
  "Falta de energia no prédio durante a manhã.",
]
const passadas = sessoes.filter((s) => s.status === "REALIZADA" && s.data < somarDias(hoje, -7))
for (const [i, s] of embaralhar(passadas).slice(0, 3).entries()) {
  Object.assign(s, { status: "CANCELADA", justificativaAlteracao: MOTIVOS_CANCELAMENTO[i] })
}
const remarcar = sessoes.find((s) => s.status === "AGENDADA" && !s.aberta && s.data > somarDias(hoje, 3) && s.data.getUTCDay() < 5)
if (remarcar) {
  const nova = somarDias(remarcar.data, 1)
  if (!naoLetivo(nova, remarcar.horario.turma.id)) {
    Object.assign(remarcar, { dataOriginal: remarcar.data, data: nova, justificativaAlteracao: "Quadra reservada para o evento do bairro." })
  }
}
// Substituições no reforço: as duas professoras cobrem uma à outra de vez em quando.
for (const s of sessoes) {
  if (s.horario.oficina.id === OF.reforco.id && chance(0.08)) {
    s.professores = [s.horario.professor === PROF.reforco ? PROF.reforco2 : PROF.reforco]
  }
}

// ---------------------------------------------------------------------------
// Famílias e alunos
// ---------------------------------------------------------------------------
type Familia = {
  sobrenome: string
  mae: string
  maeEscolaridade: string
  maeProfissao: string
  pai: string | null
  paiEscolaridade: string | null
  paiProfissao: string | null
  avo: string | null
  telefone: string
  rua: string
  numero: string
  bairro: string
  cep: string
  pessoas: number
  moradia: string
  bolsaFamilia: boolean
  nacionalidade: string
  paisOrigem: string | null
  responsaveis: { id: string; nome: string; celular: string; email: string | null; parentesco: "MAE" | "PAI" | "AVOZINHA" }[]
}
const sobrenomesUsados = new Set<string>()
function novaFamilia(): Familia {
  let sobrenome = um(SOBRENOMES)
  while (sobrenomesUsados.has(sobrenome)) sobrenome = um(SOBRENOMES)
  sobrenomesUsados.add(sobrenome)
  const estrangeira = chance(0.07)
  const temPai = chance(0.55)
  const [bairro, prefixoCep] = um(BAIRROS)
  const mae = `${um(MAES)} ${sobrenome}`
  const pai = temPai ? `${um(PAIS)} ${sobrenome}` : null
  const avo = chance(0.35) ? `${um(AVOS)} ${um(SOBRENOMES)}` : null
  const pessoas = inteiro(2, 8)
  const familia: Familia = {
    sobrenome,
    mae,
    maeEscolaridade: um(["Não estudou", "Fundamental incompleto", "Fundamental incompleto", "Fundamental completo", "Ensino médio", "Ensino médio", "Ensino superior"]),
    maeProfissao: um(PROFISSOES_MAE),
    pai,
    paiEscolaridade: temPai ? um(["Não estudou", "Fundamental incompleto", "Fundamental completo", "Ensino médio"]) : null,
    paiProfissao: temPai ? um(PROFISSOES_PAI) : null,
    avo,
    telefone: celular(),
    rua: um(RUAS),
    numero: String(inteiro(10, 980)),
    bairro,
    cep: `${prefixoCep}${String(inteiro(0, 999)).padStart(3, "0")}`,
    pessoas,
    moradia: um(["Própria", "Alugada", "Alugada", "Cedida", "Financiada", "Improvisada ou precária"]),
    bolsaFamilia: chance(0.55),
    nacionalidade: estrangeira ? um(["Venezuelana", "Haitiana"]) : "Brasileira",
    paisOrigem: null,
    responsaveis: [],
  }
  if (estrangeira) familia.paisOrigem = familia.nacionalidade === "Venezuelana" ? "Venezuela" : "Haiti"
  familia.responsaveis.push({
    id: randomUUID(),
    nome: mae,
    celular: familia.telefone,
    email: chance(0.3) ? `${mae.split(" ")[0].toLowerCase().normalize("NFD").replace(/[^a-z]/g, "")}.${sobrenome.toLowerCase().normalize("NFD").replace(/[^a-z]/g, "")}@email-ficticio.com` : null,
    parentesco: "MAE",
  })
  if (pai && chance(0.6)) familia.responsaveis.push({ id: randomUUID(), nome: pai, celular: celular(), email: null, parentesco: "PAI" })
  if (avo) familia.responsaveis.push({ id: randomUUID(), nome: avo, celular: celular(), email: null, parentesco: "AVOZINHA" })
  return familia
}

type Matricula = { id: string; oficina: Oficina; status: "ATIVA" | "PAUSADA" | "ENCERRADA"; inicio: Date; fim: Date | null }
type Aluno = {
  id: string
  nome: string
  sexo: "M" | "F"
  nascimento: Date
  turma: Turma | null
  ingresso: Date
  desligamento: Date | null
  familia: Familia
  matriculas: Matricula[]
  assiduidade: number // chance de estar presente
  comportamento: number // média de estrelas
  tendencia: number // quanto a média sobe (ou cai) ao longo da janela
  novato: boolean
  sequencia: number
}
const alunos: Aluno[] = []
const nomesUsados = new Set<string>()
function novoAluno(turma: Turma | null, familia: Familia, idades: [number, number], extra: Partial<Aluno> = {}): Aluno {
  const sexo = chance(0.5) ? "F" : "M"
  let nome = `${um(sexo === "F" ? NOMES_F : NOMES_M)} ${familia.sobrenome}`
  while (nomesUsados.has(nome)) nome = `${um(sexo === "F" ? NOMES_F : NOMES_M)} ${um(SOBRENOMES)} ${familia.sobrenome}`
  nomesUsados.add(nome)
  const idade = entre(idades[0], idades[1] + 0.9)
  const nascimento = diaDoMes(hoje.getUTCFullYear(), hoje.getUTCMonth(), hoje.getUTCDate() - Math.round(idade * 365.25))
  const aluno: Aluno = {
    id: randomUUID(),
    nome,
    sexo,
    nascimento,
    turma,
    ingresso: somarDias(hoje, -inteiro(220, 1100)),
    desligamento: null,
    familia,
    matriculas: [],
    assiduidade: entre(0.62, 0.98),
    comportamento: entre(2.4, 4.9),
    tendencia: entre(-0.8, 0.9),
    novato: false,
    sequencia: alunos.length + 1,
    ...extra,
  }
  alunos.push(aluno)
  return aluno
}

// 12 alunos por turma; alguns irmãos dividem a família (e os responsáveis).
const familias: Familia[] = []
for (const turma of TURMAS) {
  for (let i = 0; i < 12; i++) {
    const irmao = familias.length > 4 && chance(0.18)
    const familia = irmao ? um(familias) : novaFamilia()
    if (!irmao) familias.push(familia)
    novoAluno(turma, familia, turma.idades)
  }
}
// Os dois últimos da Manhã A são novatos: entram há pouco e estão a uma aula do mínimo do ranking.
for (const a of alunos.filter((x) => x.turma?.nome === "Manhã A").slice(-2)) {
  Object.assign(a, { novato: true, assiduidade: 1, comportamento: a === alunos[11] ? 4.9 : 4.4, tendencia: 0 })
}
// Três alunos desligados (com aulas antes do desligamento) e dois cadastros novos, ainda sem turma.
const MOTIVOS_DESLIGAMENTO = [
  "Família mudou de cidade.",
  "Passou a estudar em período integral na escola.",
  "Completou a idade máxima atendida pelo projeto.",
]
for (const [i, nomeTurma] of ["Manhã B", "Tarde A", "Tarde B"].entries()) {
  const a = novoAluno(TURMA[nomeTurma], novaFamilia(), TURMA[nomeTurma].idades)
  a.desligamento = somarDias(hoje, -inteiro(20, 100))
  ;(a as Aluno & { motivoDesligamento?: string }).motivoDesligamento = MOTIVOS_DESLIGAMENTO[i]
}
for (let i = 0; i < 2; i++) novoAluno(null, novaFamilia(), [7, 12], { ingresso: somarDias(hoje, -inteiro(1, 9)) })

// Matrículas: 3 ou 4 oficinas da grade da turma (máximo de 4 ativas, como nas parametrizações).
for (const a of alunos) {
  if (!a.turma) continue
  const opcoes = embaralhar(oficinasDaTurma(a.turma))
  const escolhidas = a.novato ? opcoes : opcoes.slice(0, inteiro(3, Math.min(4, opcoes.length)))
  for (const of of escolhidas) {
    a.matriculas.push({ id: randomUUID(), oficina: of, status: a.desligamento ? "ENCERRADA" : "ATIVA", inicio: a.ingresso, fim: a.desligamento })
  }
}
const ativosComTurma = () => alunos.filter((a) => a.turma && !a.desligamento && !a.novato)
for (const a of embaralhar(ativosComTurma()).slice(0, 3)) {
  const m = a.matriculas[0]
  Object.assign(m, { status: "ENCERRADA", fim: somarDias(hoje, -inteiro(40, 80)) })
}
for (const a of embaralhar(ativosComTurma()).slice(0, 2)) {
  const m = a.matriculas.find((x) => x.status === "ATIVA")
  if (m) Object.assign(m, { status: "PAUSADA", fim: somarDias(hoje, -inteiro(15, 30)) })
}
// Matrículas antigas no Teatro, encerradas junto com a oficina.
for (const a of embaralhar(ativosComTurma().filter((x) => x.ingresso < somarDias(INICIO, -60))).slice(0, 5)) {
  a.matriculas.push({ id: randomUUID(), oficina: OF.teatro, status: "ENCERRADA", inicio: a.ingresso, fim: somarDias(INICIO, -inteiro(10, 50)) })
}

// Novatos: a matrícula começa na terceira aula antes da chamada em aberto. Assim eles chegam
// ao último dia de aula com 3 avaliações (o mínimo do mês é 4).
for (const a of alunos.filter((x) => x.novato)) {
  const anteriores = sessoes
    .filter((s) => s.horario.turma === a.turma && s.status === "REALIZADA" && s.data < ultimoDiaDeAula)
    .sort((x, y) => +y.data - +x.data)
  const inicio = anteriores[2]?.data ?? somarDias(hoje, -7)
  a.ingresso = inicio
  for (const m of a.matriculas) m.inicio = inicio
}

// ---------------------------------------------------------------------------
// Chamadas: presenças, estrelas, justificativas, notas e relatos
// ---------------------------------------------------------------------------
type Presenca = {
  id: string
  sessao: Sessao
  aluno: Aluno
  status: "PRESENTE" | "FALTOU"
  comportamento: number | null
}
const presencas: Presenca[] = []
const naChamada = (a: Aluno, s: Sessao) =>
  a.turma === s.horario.turma &&
  a.ingresso <= s.data &&
  (!a.desligamento || s.data <= a.desligamento) &&
  a.matriculas.some((m) => m.oficina === s.horario.oficina && m.inicio <= s.data && (!m.fim || s.data <= m.fim))

for (const s of sessoes) {
  if (s.status !== "REALIZADA") continue
  const progresso = (s.data.getTime() - INICIO.getTime()) / (hoje.getTime() - INICIO.getTime())
  for (const a of alunos) {
    if (!naChamada(a, s)) continue
    const presente = chance(a.assiduidade)
    const valor = a.comportamento + a.tendencia * (progresso - 0.5) + entre(-0.9, 0.9) + entre(-0.4, 0.4)
    presencas.push({
      id: randomUUID(),
      sessao: s,
      aluno: a,
      status: presente ? "PRESENTE" : "FALTOU",
      comportamento: presente ? Math.min(5, Math.max(1, Math.round(valor))) : null,
    })
  }
}

const MOTIVOS_FALTA = [
  "Consulta médica no posto de saúde.",
  "Estava com febre e ficou em casa.",
  "Viagem da família para o interior.",
  "Acompanhou a mãe em uma audiência no fórum.",
  "Chuva forte e sem transporte.",
  "Prova de recuperação na escola no mesmo horário.",
  "Esqueceu da aula.",
  "Dor de dente; atestado entregue à coordenação.",
]
type Justificativa = { id: string; presenca: Presenca; motivo: string; status: "PENDENTE" | "APROVADA" | "REJEITADA" }
const justificativas: Justificativa[] = []
for (const p of presencas) {
  if (p.status !== "FALTOU" || p.sessao.data < somarDias(hoje, -60) || !chance(0.4)) continue
  const recente = p.sessao.data >= somarDias(hoje, -10)
  const motivo = um(MOTIVOS_FALTA)
  const status = recente ? "PENDENTE" : motivo === "Esqueceu da aula." || chance(0.15) ? "REJEITADA" : "APROVADA"
  justificativas.push({ id: randomUUID(), presenca: p, motivo, status })
}

const OBS_REFORCO_BOA = [
  "Leu o texto com fluência e ajudou os colegas.",
  "Resolveu os problemas de multiplicação sem ajuda.",
  "Ótima evolução na produção de texto.",
  "Concentrado e participativo durante toda a aula.",
]
const OBS_REFORCO_ATENCAO = [
  "Ainda troca letras na escrita; continuar com ditado.",
  "Teve dificuldade com divisão; revisar na próxima aula.",
  "Distraiu-se bastante; sentar mais perto da professora.",
  "Não trouxe o caderno de novo.",
]
const OBS_GERAIS = [
  "Participou bem da atividade em grupo.",
  "Mostrou liderança e respeitou as regras.",
  "Chegou atrasado, mas acompanhou a turma.",
  "Precisa de incentivo para participar.",
  "Ajudou a organizar o material no fim da aula.",
]
type RegistroAula = { id: string; presenca: Presenca; nota: string | null; observacao: string }
const registrosAula: RegistroAula[] = []
for (const p of presencas) {
  if (p.status !== "PRESENTE" || p.sessao.data < somarDias(hoje, -70)) continue
  if (p.sessao.horario.oficina === OF.reforco && chance(0.35)) {
    const nota = Math.min(10, Math.max(4, Math.round((p.aluno.comportamento * 1.7 + entre(-1.5, 1.5)) * 2) / 2))
    registrosAula.push({ id: randomUUID(), presenca: p, nota: nota.toFixed(1), observacao: um(nota >= 7 ? OBS_REFORCO_BOA : OBS_REFORCO_ATENCAO) })
  } else if (chance(0.05)) {
    registrosAula.push({ id: randomUUID(), presenca: p, nota: null, observacao: um(OBS_GERAIS) })
  }
}

const TEXTOS_RELATO = [
  "Empurrou um colega durante a atividade e se recusou a pedir desculpas.",
  "Saiu da sala sem avisar e ficou no pátio por quase vinte minutos.",
  "Discutiu com a professora e jogou o material no chão.",
  "Chegou muito quieto, chorou durante a aula e não quis contar o motivo.",
  "Brigou com um colega no intervalo por causa da bola; os dois foram separados.",
  "Usou palavras ofensivas com uma colega na roda de conversa.",
  "Disse que não tinha tomado café da manhã e estava com dor de cabeça.",
  "Rabiscou o trabalho dos colegas e riu quando foi chamado a atenção.",
]
const OBS_CONTATO = [
  "Falamos com a mãe por telefone. Ela contou que a família passa por um momento difícil e vai conversar com a criança.",
  "A avó veio à Casa e combinamos acompanhar juntas as próximas semanas.",
  "Mãe informada pelo WhatsApp; pediu para avisarmos se acontecer de novo.",
  "Conversa presencial com o pai, que se comprometeu a reforçar as combinações em casa.",
]
type Relato = { id: string; presenca: Presenca; texto: string; status: "NOVO" | "LIDO" | "CONTATO_REALIZADO"; observacao: string | null }
const relatos: Relato[] = []
const candidatos = embaralhar(presencas.filter((p) => p.status === "PRESENTE" && (p.comportamento ?? 5) <= 2))
const alunosComRelato = new Map<string, number>()
for (const p of candidatos) {
  if (relatos.length >= 16) break
  if ((alunosComRelato.get(p.aluno.id) ?? 0) >= 2) continue
  alunosComRelato.set(p.aluno.id, (alunosComRelato.get(p.aluno.id) ?? 0) + 1)
  const dias = (hoje.getTime() - p.sessao.data.getTime()) / DIA_MS
  const status = dias <= 7 ? "NOVO" : dias <= 30 && chance(0.6) ? "LIDO" : "CONTATO_REALIZADO"
  relatos.push({ id: randomUUID(), presenca: p, texto: um(TEXTOS_RELATO), status, observacao: status === "CONTATO_REALIZADO" ? um(OBS_CONTATO) : null })
}
// Ao menos dois relatos novos, para a coordenação ter o que ler.
const recentes = presencas.filter((p) => p.status === "PRESENTE" && p.sessao.data >= somarDias(hoje, -6) && (p.comportamento ?? 5) <= 3)
for (const p of recentes.slice(0, Math.max(0, 2 - relatos.filter((r) => r.status === "NOVO").length))) {
  relatos.push({ id: randomUUID(), presenca: p, texto: um(TEXTOS_RELATO), status: "NOVO", observacao: null })
}

// ---------------------------------------------------------------------------
// Nutrição: medições a cada 3 meses, com quedas de IMC que abriram alertas
// ---------------------------------------------------------------------------
// Altura mediana aproximada (m) por idade; cada criança tem um desvio próprio.
const alturaMediana = (idade: number) => 0.76 + 0.0635 * idade - 0.0004 * idade * idade
type Medicao = { id: string; aluno: Aluno; data: Date; pesoKg: number; alturaM: number }
type Alerta = { id: string; aluno: Aluno; descricao: string; criadoEm: Date; resolvidoEm: Date | null }
const medicoes: Medicao[] = []
const alertas: Alerta[] = []
const elegiveisNutricao = alunos.filter((a) => !a.desligamento && a.turma && !a.novato)
const comQueda = new Map<string, "ultima" | "meio" | "crescimento">()
for (const [i, a] of embaralhar(elegiveisNutricao).slice(0, 6).entries()) {
  comQueda.set(a.id, i < 3 ? "ultima" : i < 5 ? "meio" : "crescimento")
}
for (const a of [...elegiveisNutricao, ...alunos.filter((x) => x.novato)]) {
  // Novato: só a medição da entrada. Os outros: até 6 medições, uma a cada 3 meses, a última
  // entre 1 e 5 semanas atrás (nunca no futuro).
  const datas: Date[] = []
  if (a.novato) datas.push(a.ingresso)
  else {
    const ultima = somarDias(hoje, -inteiro(7, 35))
    for (let k = 5; k >= 0; k--) {
      const data = diaUtilPerto(somarDias(ultima, -k * 91 + (k > 0 ? inteiro(-6, 6) : 0)))
      if (data >= a.ingresso && data < hoje) datas.push(data)
    }
  }
  const desvioAltura = entre(-0.06, 0.06)
  let imcAlvo = entre(14.3, 21.5)
  const queda = comQueda.get(a.id)
  const indiceQueda = queda === "meio" ? Math.max(1, datas.length - 3) : datas.length - 1
  let anterior: Medicao | null = null
  for (const [k, data] of datas.entries()) {
    const idade = anosEntre(a.nascimento, data)
    const alturaM = Math.round((alturaMediana(idade) + desvioAltura) * 100) / 100
    imcAlvo += entre(0.05, 0.3)
    let pesoKg = Math.round(imcAlvo * alturaM * alturaM * 10) / 10
    const caiAqui = queda && k === indiceQueda && anterior
    if (caiAqui && queda === "crescimento") {
      pesoKg = anterior!.pesoKg // cresceu sem ganhar peso
    } else if (caiAqui) {
      pesoKg = Math.round((anterior!.pesoKg - entre(1.2, 2.8)) * 10) / 10
      imcAlvo = pesoKg / (alturaM * alturaM)
    } else if (anterior) {
      // Sem queda: o IMC nunca fica menor que o da medição anterior (senão a API abriria um alerta).
      while (calcularImc(pesoKg, alturaM) < calcularImc(anterior.pesoKg, anterior.alturaM)) pesoKg = Math.round((pesoKg + 0.1) * 10) / 10
    }
    const medicao: Medicao = { id: randomUUID(), aluno: a, data, pesoKg, alturaM }
    medicoes.push(medicao)
    if (anterior) {
      const imcAnterior = calcularImc(anterior.pesoKg, anterior.alturaM)
      const imcAtual = calcularImc(pesoKg, alturaM)
      if (imcAtual < imcAnterior) {
        const percentual = Math.round(((imcAnterior - imcAtual) / imcAnterior) * 1000) / 10
        const ehUltima = k === datas.length - 1
        alertas.push({
          id: randomUUID(),
          aluno: a,
          criadoEm: noHorario(data, "10:30"),
          resolvidoEm: ehUltima ? null : noHorario(somarDias(data, inteiro(10, 25)), "15:00"),
          descricao:
            `Queda do IMC: ${numero(imcAnterior, 1)} em ${dataBr(anterior.data)} e ` +
            `${numero(imcAtual, 1)} em ${dataBr(data)} (${percentual.toLocaleString("pt-BR")}% a menos). ` +
            `Peso de ${numero(anterior.pesoKg, 2)} kg para ${numero(pesoKg, 2)} kg e altura de ` +
            `${numero(anterior.alturaM, 2)} m para ${numero(alturaM, 2)} m. Alerta aberto automaticamente pelo sistema.`,
        })
      }
    }
    anterior = medicao
  }
}
// Um alerta aberto à mão pela coordenação, já resolvido.
{
  const a = um(elegiveisNutricao)
  const criadoEm = noHorario(somarDias(hoje, -50), "09:15")
  alertas.push({
    id: randomUUID(),
    aluno: a,
    criadoEm,
    resolvidoEm: noHorario(somarDias(hoje, -36), "16:00"),
    descricao: "A criança contou que costuma vir sem café da manhã. Família orientada e encaminhada ao CRAS.",
  })
}
const ultimaMedicao = (a: Aluno) => medicoes.filter((m) => m.aluno === a).at(-1)

// ---------------------------------------------------------------------------
// Fechamentos mensais do ranking (mesma conta da API), com uma reabertura
// ---------------------------------------------------------------------------
type ItemFechamento = { turma: Turma; posicao: number; aluno: Aluno; media: number; avaliacoes: number; taxa: number | null }
function rankingDoMes(ano: number, mes0: number): ItemFechamento[] {
  const inicio = diaDoMes(ano, mes0, 1)
  const fim = diaDoMes(ano, mes0 + 1, 0)
  const acumulado = new Map<string, { turma: Turma; aluno: Aluno; soma: number; avaliacoes: number; presentes: number; faltas: number }>()
  for (const p of presencas) {
    if (p.sessao.data < inicio || p.sessao.data > fim) continue
    const chave = `${p.sessao.horario.turma.id}:${p.aluno.id}`
    const acc = acumulado.get(chave) ?? { turma: p.sessao.horario.turma, aluno: p.aluno, soma: 0, avaliacoes: 0, presentes: 0, faltas: 0 }
    acumulado.set(chave, acc)
    if (p.status === "PRESENTE") {
      acc.presentes += 1
      if (p.comportamento !== null) {
        acc.soma += p.comportamento
        acc.avaliacoes += 1
      }
    } else acc.faltas += 1
  }
  const itens: ItemFechamento[] = []
  for (const turma of TURMAS) {
    const ordenados = [...acumulado.values()]
      .filter((a) => a.turma === turma && a.avaliacoes >= MIN_AVALIACOES_MES)
      .map((a) => ({
        aluno: a.aluno,
        avaliacoes: a.avaliacoes,
        media: Math.round((a.soma / a.avaliacoes) * 100) / 100,
        taxa: a.presentes + a.faltas === 0 ? null : Math.round((a.presentes / (a.presentes + a.faltas)) * 1000) / 10,
      }))
      .sort((a, b) => b.media - a.media || b.avaliacoes - a.avaliacoes || (b.taxa ?? 0) - (a.taxa ?? 0))
    let posicao = 0
    ordenados.forEach((item, i) => {
      const anterior = ordenados[i - 1]
      if (!anterior || anterior.media !== item.media || anterior.avaliacoes !== item.avaliacoes || anterior.taxa !== item.taxa) posicao = i + 1
      if (posicao <= LIMITE_FECHAMENTO) itens.push({ turma, posicao, ...item })
    })
  }
  return itens
}

// ---------------------------------------------------------------------------
// Gravação
// ---------------------------------------------------------------------------
async function main() {
  const [criancas, escolaridades, admin] = await Promise.all([
    prisma.crianca.count(),
    prisma.escolaridade.findMany(),
    prisma.usuario.findFirst({ where: { role: "ADMIN", ativo: true }, orderBy: { createdAt: "asc" } }),
  ])
  if (criancas > 0) {
    throw new Error(
      `O banco já tem ${criancas} aluno(s). A demonstração só roda num banco sem alunos: ` +
        "rode antes `npm run db:limpar -- --confirmar` (apaga tudo e deixa só os domínios e o admin).",
    )
  }
  if (escolaridades.length === 0 || !admin) {
    throw new Error("Faltam os domínios ou o usuário ADMIN: rode antes `npm run db:seed`.")
  }
  const moradias = await prisma.tipoMoradia.findMany()
  const restricoes = await prisma.restricaoAlimentar.findMany()
  const escolaridadeId = (nome: string | null) => (nome ? escolaridades.find((e) => e.nome === nome)?.id ?? null : null)
  const moradiaId = (nome: string) => moradias.find((m) => m.nome === nome)?.id ?? null

  await prisma.$transaction(
    async (tx) => {
      // Equipe
      await tx.usuario.createMany({
        data: USUARIOS.map((u) => ({
          id: u.id,
          nome: u.nome,
          email: u.email,
          telefone: celular(),
          senhaHash: SENHA_TESTE_HASH,
          role: u.role,
          ativo: u.ativo,
          criadoPorId: admin.id,
          ultimoLoginEm: u.ativo ? noPassado(noHorario(somarDias(hoje, -inteiro(0, 4)), `0${inteiro(7, 9)}:${inteiro(10, 59)}`)) : null,
        })),
      })

      await tx.parametrosSistema.upsert({
        where: { id: 1 },
        update: {},
        create: {
          id: 1,
          limiteFaltasPercentual: 25,
          categoriasOficina: ["Esporte", "Educação", "Arte e cultura", "Tecnologia"],
          idadeMinimaMatricula: 6,
          idadeMaximaMatricula: 15,
          maxOficinasPorCrianca: 4,
          atualizadoPorId: COORD.id,
        },
      })

      await tx.turma.createMany({ data: TURMAS.map((t) => ({ id: t.id, nome: t.nome })) })
      await tx.oficina.createMany({
        data: Object.values(OF).map((o) => ({ id: o.id, nome: o.nome, slug: o.slug, descricao: o.descricao, local: o.local, categoria: o.categoria, ativa: o.ativa })),
      })
      await tx.diaNaoLetivo.createMany({ data: diasNaoLetivos.map((d) => ({ id: d.id, data: d.data, descricao: d.descricao, turmaId: d.turmaId })) })

      // Calendário
      await tx.horarioRecorrente.createMany({
        data: horarios.map((h) => ({
          id: h.id,
          diaSemana: h.diaSemana,
          horaInicio: h.inicio,
          horaFim: h.fim,
          vigenteDe: INICIO,
          oficinaId: h.oficina.id,
          turmaId: h.turma.id,
        })),
      })
      await tx.horarioProfessor.createMany({ data: horarios.map((h) => ({ horarioId: h.id, professorId: h.professor.id })) })
      await tx.sessaoOficina.createMany({
        data: sessoes.map((s) => ({
          id: s.id,
          data: s.data,
          horaInicio: s.horario.inicio,
          horaFim: s.horario.fim,
          status: s.status,
          oficinaId: s.horario.oficina.id,
          turmaId: s.horario.turma.id,
          horarioRecorrenteId: s.horario.id,
          criadaPorId: COORD.id,
          dataOriginal: s.dataOriginal ?? null,
          horaInicioOriginal: s.dataOriginal ? s.horario.inicio : null,
          horaFimOriginal: s.dataOriginal ? s.horario.fim : null,
          justificativaAlteracao: s.justificativaAlteracao ?? null,
          alteradaPorId: s.justificativaAlteracao ? COORD.id : null,
          alteradaEm: s.justificativaAlteracao ? alteradaEm(s) : null,
          observacao: s.horario.oficina === OF.judo && chance(0.1) ? "Lembrar de trazer o quimono." : null,
        })),
      })
      await tx.sessaoProfessor.createMany({
        data: sessoes.flatMap((s) => s.professores.map((p) => ({ sessaoId: s.id, professorId: p.id }))),
      })

      // Alunos, responsáveis e restrições
      const familiasGravadas = new Set<Familia>()
      for (const f of alunos.map((a) => a.familia)) {
        if (familiasGravadas.has(f)) continue
        familiasGravadas.add(f)
        await tx.responsavel.createMany({
          data: f.responsaveis.map((r) => ({
            id: r.id,
            nome: r.nome,
            celular: r.celular,
            email: r.email,
            endereco: `${f.rua}, ${f.numero} - ${f.bairro}`,
          })),
        })
      }
      await tx.crianca.createMany({
        data: alunos.map((a) => {
          const f = a.familia
          const idade = anosEntre(a.nascimento, hoje)
          const deficiencia = chance(0.06)
          const asma = chance(0.1)
          const medicamento = chance(0.06)
          return {
            id: a.id,
            nome: a.nome,
            dataNascimento: a.nascimento,
            ativo: !a.desligamento,
            dataIngresso: a.ingresso,
            dataDesligamento: a.desligamento,
            consentimentoLgpd: true,
            consentimentoLgpdData: noHorario(a.ingresso, "09:00"),
            cpf: chance(0.85) ? cpfFicticio(a.sequencia) : null,
            sexo: a.sexo,
            corRaca: um(["Parda", "Parda", "Parda", "Branca", "Branca", "Preta", "Preta", "Indígena", "Não declarado"]),
            nacionalidade: f.nacionalidade,
            paisOrigem: f.paisOrigem,
            municipioNascimento: f.paisOrigem ? null : um(["Itajaí", "Itajaí", "Itajaí", "Navegantes", "Balneário Camboriú", "Blumenau"]),
            ufNascimento: f.paisOrigem ? null : "SC",
            recebeBolsaFamilia: f.bolsaFamilia,
            possuiDeficiencia: deficiencia,
            descricaoDeficiencia: deficiencia ? um(["TDAH, com acompanhamento no CAPSi.", "Deficiência auditiva leve; usa aparelho.", "Transtorno do espectro autista, nível 1."]) : null,
            nomeMae: f.mae,
            escolaridadeMaeId: escolaridadeId(f.maeEscolaridade),
            profissaoMae: f.maeProfissao,
            localTrabalhoMae: f.maeProfissao === "Do lar" ? null : um(LOCAIS_TRABALHO),
            nomePai: f.pai,
            escolaridadePaiId: escolaridadeId(f.paiEscolaridade),
            profissaoPai: f.paiProfissao,
            localTrabalhoPai: f.pai ? um(LOCAIS_TRABALHO) : null,
            resideCom: f.pai ? um(["Pai, mãe e irmãos", "Pai e mãe"]) : um(["Mãe e irmãos", "Mãe e avó", "Mãe, padrasto e irmãos"]),
            totalPessoasCasa: f.pessoas,
            tipoMoradiaId: moradiaId(f.moradia),
            rua: f.rua,
            numero: f.numero,
            bairro: f.bairro,
            cidade: "Itajaí",
            uf: "SC",
            cep: f.cep,
            telefoneCelular: f.telefone,
            escolaOrigem: um(ESCOLAS),
            cidadeEscola: "Itajaí",
            serie: `${Math.max(1, Math.min(9, Math.floor(idade) - 5))}º ano`,
            precisaTransporteEscolar: chance(0.25),
            pessoasAutorizadasBuscar: um(AUTORIZADOS),
            autorizaUsoImagem: chance(0.8),
            autorizaDeslocamento: chance(0.85),
            emergenciaNome: f.avo ?? `${um(MAES)} ${um(SOBRENOMES)}`,
            emergenciaParentesco: f.avo ? "Avó" : um(["Tia", "Vizinha", "Madrinha"]),
            emergenciaTelefones: f.responsaveis.at(-1)!.celular.replace(/^(\d{2})(\d{5})(\d{4})$/, "($1) $2-$3"),
            convenioMedico: chance(0.1) ? "Unimed" : null,
            asma,
            tratamentoMedico: asma ? "Bombinha para asma em crises." : null,
            providenciasTratamento: asma ? "Em crise, usar a bombinha e avisar a família." : null,
            usoMedicamentosControlados: medicamento,
            medicamentoControlado: medicamento ? "Metilfenidato" : null,
            medicamentoDosagem: medicamento ? "10 mg" : null,
            medicamentoHorario: medicamento ? "7h, antes da escola" : null,
            turmaId: a.turma?.id ?? null,
            criadoPorId: COORD.id,
            atualizadoPorId: COORD.id,
            createdAt: noHorario(a.ingresso, "09:00"),
          }
        }),
      })
      await tx.criancaResponsavel.createMany({
        data: alunos.flatMap((a) =>
          a.familia.responsaveis.map((r, i) => ({
            criancaId: a.id,
            responsavelId: r.id,
            parentesco: r.parentesco,
            principal: i === 0,
            contatoEmergencia: i === 0 || r.parentesco === "AVOZINHA",
            autorizadoBuscar: r.parentesco !== "PAI" || chance(0.7),
          })),
        ),
      })
      const comRestricao = embaralhar(alunos).slice(0, 7)
      await tx.criancaRestricaoAlimentar.createMany({
        data: comRestricao.map((a) => ({ criancaId: a.id, restricaoId: um(restricoes).id })),
        skipDuplicates: true,
      })

      // Matrículas e transferências
      await tx.matriculaOficina.createMany({
        data: alunos.flatMap((a) =>
          a.matriculas.map((m) => ({
            id: m.id,
            criancaId: a.id,
            oficinaId: m.oficina.id,
            status: m.status,
            inicioEm: m.inicio,
            encerradaEm: m.status === "ENCERRADA" ? m.fim : null,
            alteradoPorId: COORD.id,
          })),
        ),
      })
      const transferidos = embaralhar(ativosComTurma().filter((a) => a.ingresso < somarDias(INICIO, -40))).slice(0, 4)
      await tx.transferenciaTurma.createMany({
        data: transferidos.map((a) => ({
          criancaId: a.id,
          deTurmaId: um(TURMAS.filter((t) => t !== a.turma)).id,
          paraTurmaId: a.turma!.id,
          motivo: um([
            "Mudou de turno na escola.",
            "Pedido da família por causa do horário de trabalho da mãe.",
            "Ajuste de faixa etária.",
          ]),
          alteradoPorId: COORD.id,
          createdAt: noHorario(somarDias(INICIO, -inteiro(5, 35)), "14:00"),
        })),
      })

      // Chamadas
      await tx.presenca.createMany({
        data: presencas.map((p) => ({
          id: p.id,
          sessaoId: p.sessao.id,
          criancaId: p.aluno.id,
          status: p.status,
          comportamento: p.comportamento,
          registradaPorId: p.sessao.professores[0].id,
          registradaEm: noHorario(p.sessao.data, p.sessao.horario.fim),
          createdAt: noHorario(p.sessao.data, p.sessao.horario.inicio),
        })),
      })
      await tx.justificativa.createMany({
        data: justificativas.map((j) => ({
          id: j.id,
          presencaId: j.presenca.id,
          motivo: j.motivo,
          status: j.status,
          registradaPorId: j.presenca.sessao.professores[0].id, // o professor justifica na chamada
          avaliadaPorId: j.status === "PENDENTE" ? null : COORD.id,
          avaliadaEm: j.status === "PENDENTE" ? null : noHorario(somarDias(j.presenca.sessao.data, 3), "11:00"),
          createdAt: noPassado(noHorario(somarDias(j.presenca.sessao.data, 1), "08:30")),
        })),
      })
      await tx.registroAula.createMany({
        data: registrosAula.map((r) => ({
          id: r.id,
          data: r.presenca.sessao.data,
          nota: r.nota,
          observacao: r.observacao,
          criancaId: r.presenca.aluno.id,
          oficinaId: r.presenca.sessao.horario.oficina.id,
          sessaoId: r.presenca.sessao.id,
          professorId: r.presenca.sessao.professores[0].id,
          createdAt: noHorario(r.presenca.sessao.data, r.presenca.sessao.horario.fim),
        })),
      })
      await tx.relatorioComportamento.createMany({
        data: relatos.map((r) => {
          const s = r.presenca.sessao
          const criadoEm = noHorario(s.data, s.horario.fim)
          return {
            id: r.id,
            texto: r.texto,
            status: r.status,
            observacaoCoordenacao: r.observacao,
            criancaId: r.presenca.aluno.id,
            sessaoId: s.id,
            professorId: s.professores[0].id,
            lidoPorId: r.status === "NOVO" ? null : COORD.id,
            lidoEm: r.status === "NOVO" ? null : noHorario(somarDias(s.data, 1), "08:40"),
            contatoPorId: r.status === "CONTATO_REALIZADO" ? COORD.id : null,
            contatoEm: r.status === "CONTATO_REALIZADO" ? noHorario(somarDias(s.data, 2), "10:00") : null,
            createdAt: criadoEm,
          }
        }),
      })

      // Histórico do aluno (o que a API grava sozinha e o que a equipe registra)
      const historico: Prisma.HistoricoAlunoCreateManyInput[] = []
      for (const a of alunos) {
        historico.push({
          criancaId: a.id,
          tipo: "Entrada no projeto",
          descricao: "Aluno cadastrado no sistema.",
          dataEvento: a.ingresso,
          automatico: true,
          registradoPorId: COORD.id,
          createdAt: noHorario(a.ingresso, "09:00"),
        })
        if (a.desligamento) {
          historico.push({
            criancaId: a.id,
            tipo: "Desligamento do projeto",
            descricao: "Aluno desligado do projeto.", // o mesmo texto que a API grava
            dataEvento: a.desligamento,
            automatico: true,
            registradoPorId: COORD.id,
            createdAt: noHorario(a.desligamento, "16:00"),
          })
        }
        const motivo = (a as Aluno & { motivoDesligamento?: string }).motivoDesligamento
        if (a.desligamento && motivo) {
          historico.push({
            criancaId: a.id,
            tipo: "Observação de coordenação",
            descricao: `Motivo do desligamento: ${motivo}`,
            dataEvento: a.desligamento,
            registradoPorId: COORD.id,
            createdAt: noHorario(a.desligamento, "16:05"),
          })
        }
        if (a.novato || !a.turma) continue
        const eventos: [string, string][] = [
          ["Acompanhamento pedagógico", "Reunião com a escola: a criança melhorou nas notas de português neste bimestre."],
          ["Participação em atividade", "Apresentou-se no sarau de música e artes da Casa."],
          ["Observação de professor", "Tem se mostrado mais confiante e ajuda os colegas mais novos."],
          ["Acompanhamento social", "Família encaminhada ao CRAS para atualizar o CadÚnico."],
          ["Mudança de série", "Passou de ano na escola."],
          ["Ocorrência relevante", "Machucou o joelho no futsal; recebeu os primeiros socorros e a mãe foi avisada."],
          ["Observação de coordenação", "Combinado com a família o horário de saída com a avó às sextas."],
        ]
        for (const [tipo, descricao] of embaralhar(eventos).slice(0, inteiro(1, 3))) {
          const data = somarDias(hoje, -inteiro(5, 160))
          if (data < a.ingresso) continue
          historico.push({ criancaId: a.id, tipo, descricao, dataEvento: data, registradoPorId: um([COORD.id, COORD2.id]), createdAt: noHorario(data, "15:30") })
        }
      }
      for (const r of relatos.filter((x) => x.status === "CONTATO_REALIZADO")) {
        const s = r.presenca.sessao
        const data = somarDias(s.data, 2)
        historico.push({
          criancaId: r.presenca.aluno.id,
          tipo: "Acompanhamento social",
          descricao: `Contato com a família sobre o relato de comportamento de ${dataBr(s.data)} (${s.horario.oficina.nome}): ${r.observacao}`,
          dataEvento: data,
          automatico: true,
          registradoPorId: COORD.id,
          createdAt: noHorario(data, "10:00"),
        })
      }
      await tx.historicoAluno.createMany({ data: historico })

      // Nutrição
      await tx.registroNutricional.createMany({
        data: medicoes.map((m) => ({
          id: m.id,
          data: m.data,
          pesoKg: m.pesoKg.toFixed(2),
          alturaM: m.alturaM.toFixed(2),
          criancaId: m.aluno.id,
          registradoPorId: COORD.id,
          createdAt: noHorario(m.data, "10:30"),
        })),
      })
      await tx.alertaNutricional.createMany({
        data: alertas.map((al) => ({
          id: al.id,
          descricao: al.descricao,
          criancaId: al.aluno.id,
          resolvido: al.resolvidoEm !== null,
          resolvidoEm: al.resolvidoEm,
          resolvidoPorId: al.resolvidoEm ? COORD.id : null,
          createdAt: al.criadoEm,
        })),
      })
      const comAlerta = [...new Set(alertas.map((al) => al.aluno))]
      const paraPlano = [...comAlerta, ...embaralhar(elegiveisNutricao.filter((a) => !comAlerta.includes(a))).slice(0, 3)].slice(0, 7)
      const ORIENTACOES = [
        "Reforçar o lanche da manhã com fruta e pão integral. Água à vontade durante as oficinas.",
        "Evitar refrigerante e salgadinho; trocar por suco natural e fruta. Incentivar o futsal.",
        "Garantir o café da manhã antes da aula; a Casa oferece mingau às segundas e quartas.",
        "Aumentar o consumo de feijão e verduras no almoço; acompanhar o peso a cada mês.",
      ]
      await tx.planoAlimentar.createMany({
        data: paraPlano.map((a, i) => {
          const encerrado = i >= 5
          const vigenteDe = somarDias(hoje, encerrado ? -inteiro(90, 150) : -inteiro(30, 120))
          return {
            criancaId: a.id,
            orientacoes: um(ORIENTACOES),
            restricoes: chance(0.3) ? "Sem lactose." : null,
            vigenteDe,
            vigenteAte: encerrado ? somarDias(vigenteDe, 60) : null,
            ativo: !encerrado,
            criadoPorId: COORD.id,
            encerradoEm: encerrado ? noHorario(somarDias(vigenteDe, 60), "17:00") : null,
            encerradoPorId: encerrado ? COORD.id : null,
            createdAt: noHorario(vigenteDe, "14:00"),
          }
        }),
      })
      const SITUACOES = ["EM_ANDAMENTO", "EM_ANDAMENTO", "EM_ANDAMENTO", "ATINGIDA", "NAO_ATINGIDA", "CANCELADA"] as const
      await tx.metaNutricional.createMany({
        data: paraPlano.slice(0, SITUACOES.length).flatMap((a, i) => {
          const m = ultimaMedicao(a)
          if (!m) return []
          const situacao = SITUACOES[i]
          const tipo = i % 2 === 0 ? "PESO" : "IMC"
          const inicial = tipo === "PESO" ? m.pesoKg : calcularImc(m.pesoKg, m.alturaM)
          const alvo = inicial + (tipo === "PESO" ? entre(1.5, 3) : entre(0.6, 1.2))
          const encerrada = situacao !== "EM_ANDAMENTO"
          return [
            {
              criancaId: a.id,
              tipo,
              valorInicial: inicial.toFixed(2),
              valorAlvo: alvo.toFixed(2),
              prazo: encerrada ? somarDias(hoje, -inteiro(3, 20)) : somarDias(hoje, inteiro(30, 90)),
              situacao,
              observacao: encerrada ? "Revisado na reunião de acompanhamento." : "Acompanhar na próxima medição.",
              criadoPorId: COORD.id,
              encerradaEm: encerrada ? noHorario(somarDias(hoje, -inteiro(1, 3)), "11:00") : null,
              encerradaPorId: encerrada ? COORD.id : null,
              createdAt: noHorario(m.data, "11:00"),
            },
          ]
        }),
      })

      // Fechamentos mensais: todos os meses completos da janela. Um foi reaberto e fechado de novo.
      const meses: [number, number][] = []
      for (let d = INICIO; d < diaDoMes(hoje.getUTCFullYear(), hoje.getUTCMonth(), 1); d = diaDoMes(d.getUTCFullYear(), d.getUTCMonth() + 1, 1)) {
        meses.push([d.getUTCFullYear(), d.getUTCMonth()])
      }
      const auditoria: Prisma.AuditoriaCreateManyInput[] = []
      for (const [i, [ano, mes0]] of meses.entries()) {
        const itens = rankingDoMes(ano, mes0)
        const fechadoEm = noPassado(noHorario(diaUtilPerto(diaDoMes(ano, mes0 + 1, 3)), "10:00"))
        const reaberto = i === meses.length - 2
        const criar = async (createdAt: Date, extra: Partial<Prisma.FechamentoRankingCreateManyInput> = {}) => {
          const id = randomUUID()
          await tx.fechamentoRanking.createMany({
            data: [{ id, tipo: "MENSAL", ano, mes: mes0 + 1, minimoAvaliacoes: MIN_AVALIACOES_MES, criadoPorId: COORD.id, createdAt, ...extra }],
          })
          await tx.fechamentoRankingItem.createMany({
            data: itens.map((it) => ({
              fechamentoId: id,
              turmaId: it.turma.id,
              turmaNome: it.turma.nome,
              posicao: it.posicao,
              criancaId: it.aluno.id,
              media: it.media,
              avaliacoes: it.avaliacoes,
              taxaPresenca: it.taxa,
            })),
          })
          auditoria.push({
            acao: "FECHAR",
            entidade: "fechamento_ranking",
            entidadeId: id,
            descricao: `Fechamento mensal ${String(mes0 + 1).padStart(2, "0")}/${ano}`,
            usuarioId: COORD.id,
            createdAt,
          })
          return id
        }
        if (reaberto) {
          const reabertoEm = new Date(fechadoEm.getTime() + 2 * DIA_MS)
          const motivo = "Estrelas da turma Tarde A lançadas na aula errada; a professora corrigiu."
          const id = await criar(fechadoEm, { reabertoEm, reabertoPorId: admin.id, motivoReabertura: motivo })
          auditoria.push({ acao: "REABRIR", entidade: "fechamento_ranking", entidadeId: id, descricao: motivo, usuarioId: admin.id, createdAt: reabertoEm })
          await criar(new Date(reabertoEm.getTime() + DIA_MS))
        } else {
          await criar(fechadoEm)
        }
      }

      // Auditoria: amostra das ações do dia a dia
      for (const u of USUARIOS.filter((x) => x.ativo)) {
        for (let d = 0; d < 6; d++) {
          auditoria.push({ acao: "LOGIN", entidade: "usuario", entidadeId: u.id, usuarioId: u.id, createdAt: noPassado(noHorario(somarDias(hoje, -d * inteiro(1, 3)), `0${inteiro(7, 9)}:${inteiro(10, 59)}`)) })
        }
      }
      auditoria.push({ acao: "LOGIN_FALHOU", entidade: "usuario", entidadeId: PROF.judo.id, usuarioId: PROF.judo.id, descricao: "Senha incorreta.", createdAt: noHorario(somarDias(hoje, -2), "07:52") })
      auditoria.push({ acao: "LOGIN_FALHOU", entidade: "usuario", descricao: "E-mail não cadastrado.", createdAt: noHorario(somarDias(hoje, -9), "13:20") })
      for (const a of alunos.filter((x) => x.ingresso >= INICIO)) {
        auditoria.push({ acao: "CRIAR", entidade: "crianca", entidadeId: a.id, descricao: `Ficha de ${a.nome} cadastrada.`, usuarioId: COORD.id, createdAt: noHorario(a.ingresso, "09:00") })
      }
      for (const a of alunos.filter((x) => x.desligamento)) {
        auditoria.push({ acao: "DESATIVAR", entidade: "crianca", entidadeId: a.id, descricao: `${a.nome} desligado(a) do projeto.`, usuarioId: COORD.id, createdAt: noHorario(a.desligamento!, "16:00") })
      }
      for (const a of embaralhar(ativosComTurma()).slice(0, 6)) {
        auditoria.push({
          acao: "EDITAR",
          entidade: "crianca",
          entidadeId: a.id,
          alteracoes: { asma: { sensivel: true }, serie: { de: "3º ano", para: "4º ano" } },
          usuarioId: um([COORD.id, COORD2.id]),
          createdAt: noHorario(somarDias(hoje, -inteiro(2, 60)), "14:10"),
        })
      }
      for (const s of sessoes.filter((x) => x.justificativaAlteracao)) {
        auditoria.push({
          acao: s.status === "CANCELADA" ? "CANCELAR" : "REMARCAR",
          entidade: "sessao",
          entidadeId: s.id,
          descricao: s.justificativaAlteracao,
          usuarioId: COORD.id,
          createdAt: alteradaEm(s),
        })
      }
      for (const s of sessoes.filter((x) => x.status === "REALIZADA" && x.data >= somarDias(hoje, -14))) {
        auditoria.push({
          acao: "REGISTRAR_PRESENCA",
          entidade: "sessao",
          entidadeId: s.id,
          descricao: (() => {
            const daAula = presencas.filter((p) => p.sessao === s)
            const presentes = daAula.filter((p) => p.status === "PRESENTE").length
            return `${daAula.length} marcação(ões): ${presentes} presente(s), ${daAula.length - presentes} falta(s), 0 desfeita(s).`
          })(),
          usuarioId: s.professores[0].id,
          createdAt: noHorario(s.data, s.horario.fim),
        })
      }
      auditoria.push({
        acao: "EDITAR",
        entidade: "parametros",
        descricao: "Parametrizações do sistema alteradas.",
        alteracoes: { maxOficinasPorCrianca: { de: null, para: 4 } },
        usuarioId: COORD.id,
        createdAt: noHorario(INICIO, "10:00"),
      })
      await tx.auditoria.createMany({ data: auditoria })
    },
    { timeout: 180_000, maxWait: 20_000 },
  )

  // Resumo
  const novatos = alunos.filter((a) => a.novato)
  const exemploImc = elegiveisNutricao.find((a) => !comQueda.has(a.id) && ultimaMedicao(a))!
  const m = ultimaMedicao(exemploImc)!
  console.log("Dados de demonstração criados:")
  console.log(`  ${USUARIOS.length} usuários (senha Teste@123), ${TURMAS.length} turmas, ${Object.keys(OF).length} oficinas`)
  console.log(`  ${alunos.length} alunos, ${sessoes.length} aulas de ${dataBr(INICIO)} a ${dataBr(FIM)}, ${presencas.length} presenças`)
  console.log(`  ${justificativas.length} justificativas, ${registrosAula.length} notas e observações, ${relatos.length} relatos`)
  console.log(`  ${medicoes.length} medições, ${alertas.length} alertas nutricionais (${alertas.filter((a) => !a.resolvidoEm).length} abertos)`)
  console.log("")
  console.log(`Ranking ao vivo: a chamada de ${dataBr(ultimoDiaDeAula)} está em aberto em todas as turmas.`)
  console.log(`  Na Manhã A, ${novatos.map((a) => a.nome).join(" e ")} estão com 3 de ${MIN_AVALIACOES_MES} avaliações e entram no ranking com essa chamada.`)
  console.log(`Alerta de IMC: a última medição de ${exemploImc.nome} é ${numero(m.pesoKg, 2)} kg e ${numero(m.alturaM, 2)} m.`)
  console.log("  Registre uma medição com peso menor e o alerta abre na hora.")
}

main()
  .catch((e) => {
    console.error(e instanceof Error ? e.message : e)
    process.exitCode = 1
  })
  .finally(() => prisma.$disconnect())
