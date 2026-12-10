# Agenda Saúde

Agendamento de consultas com médicos e dentistas, com triagem por inteligência artificial.

- `backend/` - API em Java 21 + Spring Boot, banco PostgreSQL (migrações Flyway).
- `frontend/` - React + TypeScript (Vite): área do paciente, portal do profissional e conferência de registros.

> Estado atual: backend e frontend compilam, e o fluxo completo (pedido, triagem por regras, agendamento, aprovação,
> atualizações) foi testado com PostgreSQL 18. Ainda sem teste: a triagem e o apoio clínico por IA (faltou a chave),
> o envio de e-mail e a consulta ao web service do CFM.

## Como funciona

1. **Paciente** (`/`): informa nome, CPF, e-mail, telefone, nascimento, o problema, alergias e medicamentos.
2. **Triagem por IA**: classifica em atendimento médico ou odontológico, especialidade e urgência, e gera um resumo
   para o profissional. Sem chave de IA, uma triagem simples por palavras-chave assume.
3. **Escolha**: o paciente vê os profissionais verificados daquele tipo (os da especialidade indicada primeiro),
   com valor, clínica e horários livres, e pede um horário.
4. **Portal do profissional** (`/portal`): cadastro com CRM ou CRO, áreas de atuação, valor, clínicas e horários.
   Cada pedido aparece para **aprovar ou recusar**, com o caso completo.
5. **Apoio clínico**: no caso, o profissional gera um material com resumo, hipóteses, prescrições e condutas
   habituais e alertas de alergia/interação, com fontes pesquisadas na web.
6. **Atualizações**: o paciente acompanha tudo em `/acompanhar/CODIGO` (atualiza sozinho) e por e-mail, se o SMTP
   estiver configurado.

## Pré-requisitos

- Java 21 (o Maven vem pelo `mvnw` do projeto)
- Node.js 20+
- PostgreSQL (já instalado nesta máquina)

## Executar

O jeito mais simples no Windows é dar dois cliques em `iniciar.bat`: ele confere Java, Node e a conexão com o
PostgreSQL, cria o banco `agenda` se faltar, instala as dependências do front, abre backend e frontend em duas
janelas e abre o site no navegador. A senha do banco vem da variável `DB_PASSWORD` (ou é pedida na hora).

Para fazer manualmente, crie o banco (uma vez):

```bash
psql -U postgres -c "CREATE DATABASE agenda"
```

Backend (as tabelas são criadas na primeira subida), dentro de `backend/`:

```bash
.\mvnw.cmd spring-boot:run
```

Frontend, dentro de `frontend/`:

```bash
npm install
```

```bash
npm run dev
```

Abra http://localhost:5173.

## Configuração (variáveis de ambiente do backend)

| Variável | Para quê | Padrão |
|---|---|---|
| `DB_URL`, `DB_USER`, `DB_PASSWORD` | Conexão com o PostgreSQL | `jdbc:postgresql://localhost:5432/agenda`, `postgres`, `postgres` |
| `ANTHROPIC_API_KEY` | Liga a triagem por IA e o apoio clínico | vazio (triagem por regras) |
| `IA_MODELO` | Modelo usado | `claude-opus-5-5` |
| `APP_SEGREDO` | Assina os logins. **Troque em produção** | valor de desenvolvimento |
| `ADMIN_TOKEN` | Senha da tela `/admin` | vazio (tela desligada) |
| `VERIFICACAO_MODO` | `manual`, `cfm` ou `simulado` (ver abaixo) | `manual` |
| `CFM_CHAVE` | Chave do web service do CFM | vazio |
| `MAIL_HOST`, `MAIL_PORT`, `MAIL_USER`, `MAIL_PASSWORD`, `MAIL_FROM` | E-mail para o paciente | desligado |
| `SITE_URL` | Endereço do site usado nos e-mails | `http://localhost:5173` |

## Verificação de CRM e CRO

Os portais públicos de busca do CFM e do CFO têm CAPTCHA e não podem ser consultados por robô. Por isso:

- **`manual`** (padrão): o cadastro fica pendente e some para os pacientes até alguém conferir na consulta oficial e
  aprovar em `/admin` (a tela traz o link do conselho).
- **`cfm`**: o CRM é consultado no web service oficial do CFM, que exige convênio e chave (`CFM_CHAVE`). A chamada
  está em `VerificacaoConselhoService` e **ainda não foi validada com uma chave real**. O CRO continua manual, pois
  o CFO não oferece serviço equivalente.
- **`simulado`**: aprova qualquer registro com formato válido. Só para desenvolvimento.

## Pontos de atenção

- **Dados de saúde (LGPD)**: são dados sensíveis. Para a IA seguem apenas idade, relato, alergias e medicamentos;
  nome, CPF e contato não são enviados. Antes de produção faltam termo de consentimento, política de retenção e HTTPS.
- **Apoio clínico**: é apoio à decisão para profissional habilitado e pode conter erros. Não é mostrado ao paciente.
- **Acesso do paciente**: é pelo código de acompanhamento (12 caracteres aleatórios), sem senha.
- **Fuso horário**: os horários usam o relógio do servidor.
