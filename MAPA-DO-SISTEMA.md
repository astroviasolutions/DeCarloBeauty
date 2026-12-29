# De Carlo Beauty — Mapa do sistema

Gerado em 27/11/2026, depois que a pasta original do projeto foi perdida.

**Fontes usadas** (nenhuma delas é o código-fonte atual):

1. `Sistema De Carlo/` no GitHub: código-fonte de uma versão **anterior**. Compilado, ele gera um build idêntico ao `dist` antigo (534.419 bytes no bundle principal).
2. `dist/`: cópia fiel do que está publicado hoje em `decarlobeauty.pages.dev` (Cloudflare Pages, upload direto, último deploy em 25/11/2026).
3. Comparação do build do `src/` antigo com o `dist/` publicado, que revela o que foi acrescentado depois.
4. `supabase/schema.sql`: estrutura do banco em produção, extraída em 27/11/2026 só com SELECT no catálogo (sem dados).

Legenda: ✅ confirmado no código ou no banco · 🆕 existe só no site publicado (lógica confirmada no bundle e/ou no banco, mas ainda não está no `src/`) · ❓ não verificado.

---

## 1. Arquitetura

- **Front-end:** React 19 + Vite 8 + react-router (HashRouter, URLs como `/#/painel`). Sem Tailwind: o CSS é próprio (`styles.css`, `v2.css`, `theme-tokens.css`).
- **Bibliotecas:** supabase-js, jsPDF + autotable (PDFs), xlsx (importar e exportar planilhas), qrcode, html2canvas, lucide-react.
- **PWA:** `sw.js`, `manifest.webmanifest`, ícones, push no celular.
- **Hospedagem:** Cloudflare Pages, projeto `decarlobeauty`, conta Decarlobeauty. Não há Git ligado. Cada deploy é um upload manual da pasta `dist`.
- **Backend:** Supabase, projeto de ref `fpbdfttdkalvjnkileik` (visto no bundle publicado).
  - Lógica de negócio em 61 funções SQL (RPCs e triggers) com RLS ligado nas 27 tabelas. ✅ (`supabase/schema.sql`)
  - Edge Function **`send-push`** (única do projeto; o nome `smart-responder` não existe no painel), em `supabase/functions/send-push/index.ts`. ✅ Atende os tipos `test`, `manual`, `create_staff` (cria o login da profissional com `auth.admin.createUser`), `appointment`, `announcement`, `reminder`, `client_reminder`, `change`, `sale`, `review`, `waitlist`, `stock` e `summary`.
    - Secrets próprios: `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY`, `VAPID_SUBJECT`, `PUSH_SECRET`. Usa também os padrão `SUPABASE_URL` e `SUPABASE_SERVICE_ROLE_KEY`. Os valores ficam só no Supabase.
    - O `PUSH_SECRET` precisa ser igual ao `push_secret` da tabela `private_config`, que o banco manda no header `x-push-secret`.
  - Push disparado pelo banco: os triggers `trg_push_*` chamam `push_dispatch`, que faz `net.http_post` (extensão `pg_net`) para a URL e o segredo guardados na tabela `private_config` (chaves `push_function_url` e `push_secret`, header `x-push-secret`). ✅
  - `pg_cron`: um único job, `decarlo-lembretes`, a cada 5 minutos, roda `push_reminders()`, que chama `push_client_reminders()` e `push_daily_summary()` por dentro. ✅
  - Storage com 3 buckets: `portfolio` (público), `fotos-privadas` e `anexos` (privados), com 9 políticas em `storage.objects`. ✅
- **Dois modos** (`src/data/index.js`):
  - Sem variáveis `VITE_SUPABASE_URL` / `VITE_SUPABASE_ANON_KEY`, o app abre em **demonstração**, com dados no navegador, PIN da dona 1234 e PINs das profissionais 1111 a 4444. Esse modo é só para apresentação.
  - Com as variáveis, funciona em produção. **O site publicado é o de produção**: no bundle não há os dados de demonstração.
- **Marca:** azul-marinho `#1F3E66`, rosé `#E3A59C`, pérola `#FAF6F4`. Fontes: Plus Jakarta Sans, Instrument Serif, Great Vibes, Cormorant Garamond, Montserrat, Inter e, 🆕 no publicado, Bricolage Grotesque.

### O que está PERDIDO e precisa ser recuperado
| Item | Situação |
|---|---|
| Código-fonte atual (`src/`) | Perdido. Só existe a versão antiga no GitHub e o build publicado. |
| `supabase/schema.sql` (tabelas, RLS, funções) | ✅ **Recuperado** do banco em produção (27/11/2026). |
| `ATIVAR-PUSH.sql`, `FINANCEIRO-AJUSTES.sql`, `RECEPCAO.sql`, `RECEPCAO-PERMISSOES.sql`, `UNIDADE-PRODUTOS.sql` | Os arquivos não existem, mas o efeito deles já está no banco e portanto no `schema.sql`. |
| `supabase/functions/send-push/index.ts` | ✅ **Recuperado** do painel (o slug continua `send-push`). |
| `CHAVES-PUSH.txt` (VAPID e segredos) | Ausente. Fica só nos secrets da Edge Function, na tabela `private_config` e com o Christian. Não deve ir para o repositório. |
| Acesso ao Supabase do De Carlo | Feito pelo painel no Chrome (SQL Editor, só leitura). |

---

## 2. Perfis e permissões ✅

| Perfil | Como entra | O que acessa |
|---|---|---|
| **Cliente** | Sem login | Site de agendamento (`/`), "Meus horários" (`/meus`), avaliar (`/avaliar/:id`), confirmar presença (`/confirmar/:id`) |
| **Admin (dona)** | E-mail e senha (Supabase Auth) | Tudo: início, agenda, caixa, comissões, clientes, avisos, clube, financeiro, catálogo, equipe, relatórios, ajustes |
| **Recepção** | E-mail e senha (vinculada pela gestão) | Agenda de todas, clientes, caixa. Extras ligáveis em Ajustes → Recepção: bloquear horários, abrir/fechar caixa, ver totais, estornar, corrigir venda, Modo TV |
| **Profissional (barber)** | E-mail e senha, vinculada a uma profissional em Equipe | Só a agenda dela, extrato, avisos. Não vê telefone da cliente se a privacidade estiver ligada (regra no banco). Cobrar e agendar são liberáveis ou bloqueáveis por profissional |

Rotas:
- **Públicas:** `/`, `/meus`, `/avaliar/:id`, `/confirmar/:id`, `/tv`
- **Painel:** `/painel` (login), `/painel/inicio`, `agenda`, `caixa`, `comissoes`, `clientes`, `avisos`, `clube`, `financeiro`, `catalogo`, `equipe`, `relatorios`, `config`, `mais`
- **Só profissional:** `/painel/profissional`, `extrato`, `minha-agenda`, `meus-avisos`

---

## 3. Funcionalidades

### Site da cliente
- ✅ **Agendamento em 3 passos:** serviços, depois profissional e horário, depois dados. Dá para combinar vários serviços num atendimento, somando duração e preço.
  - Só aparecem profissionais que fazem todos os serviços escolhidos.
  - "Sem preferência" escolhe quem está livre e tem menos atendimentos no dia.
  - "Próximo horário livre" e "o de sempre" (reagendar o último).
  - Se o dia já não tem vaga, o site pula para o próximo dia com vaga.
- ✅ **Horários livres:** `freeSlots` usa o expediente por dia da semana (`settings.hours`), o passo (`slotStep`, padrão 30 min), a pausa/almoço (da profissional ou geral), os bloqueios e os agendamentos já feitos (`get_busy`, que não mostra nomes).
  - A duração é a do procedimento **com aquela profissional** (`serviceOverrides`).
  - O limite de dias à frente é `bookingDaysAhead` (padrão 21).
- ✅ O agendamento passa por `book_appointment` (RPC). O preço e a duração saem do banco e a função impede dois agendamentos no mesmo horário.
- ✅ Reconhece a cliente pelo celular (`booking_profile`): saudação, fidelidade, clube e aniversário.
- ✅ **Promoções** por dia da semana e faixa de horário (`promos`).
- ✅ **Desconto de aniversário** (`birthdayDiscount`, padrão 15%) no mês do aniversário.
- ✅ **Lista de espera** (`join_waitlist`), por data, profissional e período.
- ✅ Planos do Clube ("Quero assinar" abre o WhatsApp), portfólio, avaliações e aviso no topo.
- ✅ Botão "adicionar ao calendário" (`.ics`), instalação como app e push da cliente.

### Portal "Meus horários" (`/meus`)
- ✅ Entra pelo **link pessoal** (token) ou por **WhatsApp + aniversário (dd/mm)**. Erros tratados: link inválido, dados não conferem, cadastro sem aniversário, bloqueio por tentativas demais (1 hora).
- ✅ Vê os próximos horários, cancela (`client_cancel_v2`), vê o cartão fidelidade e o clube, e é levada a avaliar o último atendimento.

### Agenda (`/painel/agenda`)
- ✅ Visões dia, semana, mês e período. Filtros por profissional e por status.
- ✅ Agendar clicando no horário vazio, no "+ Agendar" do dia ou no "+" do mês.
- ✅ **Encaixe da gestão:** grava direto, sem a trava de horário ocupado.
- ✅ Status: agendado, confirmado, concluído, faltou, cancelado.
- ✅ Pedir confirmação por WhatsApp com link (`/confirmar`), lembrete, bloqueios (folga, almoço), portfólio no agendamento.
- 🆕 Aba de **aniversariantes** na agenda.
- 🆕 **Reabrir agendamento** (concluído volta a aberto). Não há função no banco: o app grava direto `status = 'confirmado'` em `appointments` (permitido à gestão pela política `appts_admin`). Se já tem venda (`sale_id`), o botão some e aparece "Para reabrir, estorne a venda no Caixa primeiro."
- 🆕 Aviso "encosta em outro atendimento" ao agendar.
- 🆕 "Os atendimentos ainda não fechados aparecem aqui, inclusive os de dias anteriores."

### Caixa e vendas (`/painel/caixa`, Checkout e Comanda)
- ✅ Abre e fecha o caixa, com conferência da gaveta.
- ✅ **Comanda** com serviços, produtos, adicionais, pacotes, crédito em haver e vale-presente.
- ✅ **Formas de pagamento:** pix, dinheiro, débito, crédito (até 12x), saldo da cliente, pacote, permuta e fiado ("a pagar"). Aceita pagamento dividido.
- ✅ **Taxa da maquininha:** várias maquininhas, taxa de débito e de crédito por parcela, prazo de recebimento, antecipação.
  - **Repasse de juros** opcional a partir de N parcelas: bruto = líquido ÷ (1 − taxa).
  - Imposto % sobre o faturamento (descontado no lucro real).
- ✅ Finalizar a venda faz tudo numa única operação no banco (`create_sale`): grava a venda, baixa o estoque e conclui o agendamento.
- ✅ Estorno (`delete_sale`), edição (`edit_sale`) e ajuste de desconto (`adjust_sale`).
- ✅ Recibo e comprovante, pedido de avaliação pelo WhatsApp depois de cobrar.
- ✅ **Fiado:** prazo padrão e chave Pix na mensagem de cobrança.
- ✅ **Crédito em haver:** o que a cliente paga adiantado primeiro quita o fiado e o resto vira crédito, que entra no caixa uma vez.
- ✅ Estorno desfaz o efeito no saldo: o fiado some, o crédito volta, e o crédito ou vale-presente vendido sai do saldo de quem recebeu.
- 🆕 "Ficou a pagar", "Dívida abatida" e `recebimentos` (registro dos recebimentos de fiado).

### Comissões ✅
Regra, da mais específica para a geral:
1. % definido para **aquele procedimento com aquela profissional**;
2. % geral da profissional (serviços ou produtos);
3. % cadastrado no serviço ou produto.

- A comissão é calculada sobre o valor efetivamente cobrado: o desconto é rateado proporcionalmente.
- A taxa do cartão reduz a comissão, que passa a ser sobre o líquido.
- Opção: o custo de material do procedimento reduz a base.
- Pacote, crédito e acréscimo de juros não geram comissão. A sessão de pacote cobra R$ 0, mas a comissão sai sobre o valor da sessão.
- Pagamento de comissão e adiantamento (`payouts`).
- 🆕 Botão **Pagar** e "a pagar" por profissional; o "Adiantamento excluído" foi removido; o texto passou a ser "Pagamento de X registrado".

### Clientes (`/painel/clientes`)
- ✅ Ficha com cadastro, **anamnese** (pele, fototipo, alergias, medicamentos, gestação, ácidos, sol) e alertas, histórico, saldo (crédito ou fiado), portfólio, anexos (bucket `anexos`) e fotos privadas.
- ✅ Campanha de volta (clientes sumidas), "chamar cliente", aniversariantes do mês, importação por planilha e busca global.
- 🆕 **Cadastrar cliente** manualmente (sem passar por agendamento).
- 🆕 **Juntar fichas** (duplicadas): RPC `admin_merge_clients(p_from, p_to)`, só gestão. Move agendamentos, vendas, assinaturas, pacotes, fotos, anexos e `recebimentos` para a ficha que fica, soma o saldo (`credit`) e as observações, completa aniversário, anamnese e `debt_due` vazios, e apaga a ficha de origem.
- 🆕 **Excluir cadastro**: RPC `admin_delete_client(p_id)`, só gestão. Bloqueado se a cliente tem vendas, agendamentos ou Clube ("Use Apagar dados pessoais"). Apaga fotos e a ficha (pacotes, anexos e histórico importado saem em cascata) e devolve as URLs/paths das fotos e anexos para o app limpar o Storage.
- 🆕 **Apagar dados pessoais** (LGPD): RPC `admin_forget_client(p_id)`, só gestão. A ficha fica com o nome "Cliente removida", telefone `removida-<id>`, sem aniversário, observações e anamnese; troca o `portal_token`; apaga fotos, anexos e lista de espera; anonimiza agendamentos, vendas e avaliações.
- ✅ Não existe "inativar" cliente (a tabela `clients` não tem coluna de ativo). **Inativar** é da **Equipe**: profissional com histórico não pode ser excluída e vira `barbers.active = false` (some da agenda e do site, o histórico continua). Serviços e produtos também têm `active`.
- 🆕 **Autorização de uso de imagem**: guardada dentro de `clients.anamnese` (jsonb, campos `imageUse` e `imageUseDate`), com o aviso "NÃO autoriza uso de imagem".
- 🆕 Validações: "WhatsApp incompleto: use DDD + número" e "Data de nascimento inválida: use dd/mm ou dd/mm/aaaa".

### Fidelidade, Clube e Pacotes ✅
- **Fidelidade:** cada visita com serviço vale 1 ponto, e a cada `goal` visitas (padrão 10) a cliente ganha 1 serviço (`rewardServiceId`).
- **Níveis:** Pérola (0), Ouro (5), Platina (15), Diamante (30).
- **Clube:** planos de assinatura com limite de usos por mês e controle de mensalidade (`paidMonths`), com cobrança pelo WhatsApp.
- **Pacotes** de sessões pagos adiantado.
- **Vale-presente.**

### Catálogo e Equipe ✅
- **Catálogo:** serviços (preço, duração, comissão, custo de material e insumos para baixa automática de estoque), produtos (estoque, custo, unidade), planos e promoções.
- **Equipe:** cor, meta mensal, dias de folga, almoço próprio, bio e foto, lista de serviços que faz, tempo e comissão por procedimento, vínculo de login e recepção.

### Financeiro e Relatórios ✅
- **Financeiro:** despesas (categorias e contas fixas recorrentes), lucro real (receita − comissões − taxas − material − imposto − despesas), recebíveis de cartão (quando cai na conta) e meta.
- **Relatórios:** gráficos, mapa de calor, PDF gerencial, extratos por profissional em PDF, exportação CSV/XLSX e busca de períodos antigos (`salesRange`, porque o app só carrega ~120 dias).
- 🆕 Relatórios com "pago", "material", "taxas cartão" e separação de fiado por cliente, mais "Dívida … excluída".

### Avisos e notificações ✅
- **Avisos da gestão:** para todos ou para uma profissional, com validade e quem já leu ("Ciente").
- **Pop-ups:** novo agendamento, lembrete antes do atendimento (padrão 15 min), resumo do dia.
- **Push no celular:** (VAPID) via Edge Function `send-push`.
- 🆕 Texto "Ativar neste aparelho".

### Ajustes (`/painel/config`) ✅
Dados da clínica; horários por dia, pausa e passo da agenda; 11 mensagens de WhatsApp editáveis (agendamento, confirmação, lembrete, avaliação, chamar cliente, campanha de volta, aniversário, lista de espera, Clube, fechamento de comissão e mais); página de agendamento; notificações; privacidade e recepção; financeiro (maquininhas, repasse, imposto, fiado, contas fixas); backup e importação; tema claro/escuro.
- 🆕 O código antigo tinha campos de pausa (`breakTime`) e `imposto` na tela. No publicado, ao comparar o código, esses trechos saíram da tela de Ajustes ou foram reorganizados. ❓ A confirmar abrindo o sistema.

### Modo TV (`/tv`) ✅
Tela da recepção com quem está atendendo e os próximos.

---

## 4. Banco de dados ✅ (detalhes em `supabase/schema.sql`)

**Tabelas (27, todas com RLS):** `announcements`, `appointments`, `barbers`, `blocks`, `cash`, `client_files`, `client_push` (push das clientes), `clients`, `expenses`, `finance_config`, `packages`, `payouts`, `photos`, `plans`, `portal_attempts` (controle de tentativas do portal "Meus horários"), `private_config` (segredos do push, chave/valor), `products`, `promos`, `push_subscriptions` (push da equipe), `recebimentos`, `reviews`, `sales`, `services`, `settings`, `staff` (`user_id`, `role`, `name`, `barber_id`, `email`), `subscriptions`, `waitlist`. **View:** `barbers_public`.

**Triggers (12):** `updated_at` em `appointments` e `clients`; `online_limits` (antes de inserir agendamento) e `waitlist_limits`; `client_reminded_init`; e os de push: novo agendamento, mudança de agendamento (status, data, hora ou profissional), venda, avaliação, lista de espera, aviso e estoque baixo.

**Funções auxiliares:** `is_admin`, `is_staff`, `is_desk` (recepção), `desk_can(chave)` (permissões da recepção), `my_barber_id`, `overlap_cap`, `pkg_apply`, `client_stages_passed`, `_portal_payload`, `client_portal`, `client_cancel` (antiga), `push_dispatch` e `push_*`.

**RPCs** (usadas pelo site publicado):

| Grupo | Funções |
|---|---|
| Agendar e agenda | `book_appointment`, `staff_book_client`, `get_busy`, `server_now`, `client_confirm`, `confirm_info`, `join_waitlist` |
| Cliente (portal) | `client_access`, `booking_profile`, `client_cancel_v2`, `review_target`, `submit_review` |
| Vendas | `create_sale`, `edit_sale`, `adjust_sale`, `delete_sale` |
| Profissional | `pro_data`, `pro_update_appointment`, `pro_update_client`, `staff_set_credit` |
| Clientes e produtos | `staff_upsert_client`, `staff_set_client_phone`, `staff_set_product_unit` |
| Equipe e acesso | `link_staff`, `link_reception`, `unlink_reception` |
| Avisos e push | `mark_announcement_read`, `save_push_subscription`, `save_client_push_v2` (e a `save_client_push` antiga), `delete_push_subscription` |
| Fotos | `delete_photo` |
| 🆕 Gestão de clientes | `admin_merge_clients`, `admin_delete_client`, `admin_forget_client` (só existem no banco e no bundle publicado, não no `src/` antigo) |

Reabrir agendamento e inativar profissional não têm função própria: são `update` direto nas tabelas, liberados pelo RLS.

**Segurança descrita no README:** RLS sempre ligado; cliente só vê serviços e profissionais sem telefone e horários ocupados sem nome; profissional não acessa as tabelas de clientes e agendamentos direto, só pelas funções `pro_*`; estoque, venda e conclusão numa única operação; só a gestão estorna.

---

## 5. Correções feitas direto no build publicado (`dist/`)

Como o `src/` atual está perdido, as correções são feitas no build e precisam ser **refeitas no código-fonte** quando ele for reconstruído.

| Data | Arquivo | O que mudou |
|---|---|---|
| 27/11/2026 | `dist/assets/index-DFcHKDj4.js` | **Bloqueios na atualização automática.** Antes, a atualização a cada 60 s (e ao voltar para o app) só trazia agendamentos, clientes, vendas e avisos; um bloqueio criado em um aparelho só aparecia nos outros depois de recarregar ou de 30 min. Agora `loadChanges` também busca `blocks` (mesma janela de 120 dias da carga completa; se falhar, mantém a lista anterior) e a junção dos dados troca a lista de bloqueios pela nova (assim também somem os apagados). +185 caracteres; os outros 39 arquivos ficaram idênticos ao publicado. |
| 27/11/2026 | `dist/assets/Agenda-DTLJATW8.js` | **"Sala ocupada" na agenda de celular da profissional.** A profissional só recebe os próprios agendamentos (`pro_data`), então a agenda de celular (`je`) nunca mostrava a sala ocupada pela colega. Agora, quando o login não é gestão/recepção, ela usa `get_busy` (como a agenda de computador `Ee` já fazia): sobra o que não é atendimento nem bloqueio dela. O nome da colega aparece quando só uma outra profissional ativa divide a sala. Gestão e recepção continuam iguais. Banco não alterado. +992 caracteres. |
| 04/12/2026 | `dist/assets/index-DFcHKDj4.js` | **Sessão expirada.** O app guarda o login na tela; quando o Supabase encerrava a sessão por trás (renovação do token falhou), a tela continuava "logada" e toda gravação ia como `anon`, falhando com "new row violates row-level security policy" (caso real: foto do portfólio, edição de cliente e de serviços). Agora: (1) a API ganhou `onSignedOut` (escuta `SIGNED_OUT` do Supabase, ignorando o "Sair" normal) e `hasAuth`; (2) o app, ao receber esse aviso, volta para a tela de login com "Sua sessão expirou. Entre de novo para continuar."; (3) no wrapper de ações (`b`), erro de RLS sem sessão faz o mesmo, e com sessão vira "Este login não tem permissão para salvar isso.". Outros erros continuam iguais. Banco não alterado. +660 caracteres. |
| 08/12/2026 | `dist/assets/index-DFcHKDj4.js` | **Trabalhos da profissional no agendamento.** Na etapa 2 ("Com quem e quando?"), ao escolher uma profissional que tem foto pública, aparece abaixo dos horários a fileira "Trabalhos de [nome]" (até 12 fotos, "Ver todos" abre a galeria) e o link acima vira o aviso "Role a tela para baixo e veja os trabalhos de [nome]". Sem foto pública, a tela fica como antes. +863 caracteres. |
| 08/12/2026 | `dist/assets/index-DFcHKDj4.js` | **Portfólio na ficha vai para o site por padrão.** Na aba Portfólio da ficha da cliente, "Mostrar esta foto no site" já vem marcado (dá para desmarcar). Se a anamnese estiver com "Não autoriza" uso de imagem, a caixa fica travada e a foto é salva só na ficha. Fotos já salvas não mudam. +182 caracteres. |
| 14/12/2026 | `dist/assets/index-BHaCn14i.css` | **Bloqueios em destaque na agenda.** Regras no fim do arquivo para `.mt-blk` (celular) e `.cal-block` (computador): fundo preto, letra branca e maior. Só visual; vale para todos os logins. |
| 14/12/2026 | `Barber-wxPy1HmQ.js`, `Agenda-DTLJATW8.js`, `index-BHaCn14i.css` | **Bloqueios em "Meu dia" e "Semana".** Essas telas não desenhavam bloqueios (mostravam "Nenhum horário"/"Livre"). Agora aparecem em preto (`.home-blk`, `.week-blk`), na ordem do horário; na Semana tocar abre a edição e o cabeçalho do dia mostra "Folga"/"Com bloqueio". A visão Mês segue sem bloqueios. |
| 29/12/2026 | `dist/assets/index-DFcHKDj4.js` | **Nome da Edge Function.** O build chamava `smart-responder` (não existe no projeto, 404) em 3 pontos: criar acesso da equipe, teste de notificação e notificação manual do agendamento. Trocado para `send-push`. Banco e função não alterados. |

---

## 6. Próximos passos para reconstruir o código atual

1. ✅ **Recuperar o banco:** feito em `supabase/schema.sql` (com o job do `pg_cron`) e `supabase/functions/send-push/index.ts`.
2. **Extrair do bundle publicado** o código das funcionalidades 🆕 (agenda/aniversariantes, reabrir, cadastro/juntar/excluir/LGPD, comissões a pagar, relatórios) e reescrevê-las no `src/` para que o build volte a bater com o publicado.
3. **Conferir abrindo o sistema** no navegador (precisa de um login de teste) para validar o que o código sozinho não mostra.
4. **Só depois** atacar o problema da cliente, sobre uma base que já reproduz o site no ar.
5. Enquanto isso, **não publicar nada a partir do `src/` atual**, para não desatualizar o site.
