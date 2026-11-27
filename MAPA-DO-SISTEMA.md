# De Carlo Beauty — Mapa do sistema

Gerado em 27/11/2026, depois que a pasta original do projeto foi perdida.

**Fontes usadas** (nenhuma delas é o código-fonte atual):

1. `Sistema De Carlo/` no GitHub: código-fonte de uma versão **anterior**. Compilado, ele gera um build idêntico ao `dist` antigo (534.419 bytes no bundle principal).
2. `dist/`: cópia fiel do que está publicado hoje em `decarlobeauty.pages.dev` (Cloudflare Pages, upload direto, último deploy em 25/11/2026).
3. Comparação do build do `src/` antigo com o `dist/` publicado, que revela o que foi acrescentado depois.

Legenda: ✅ confirmado no código · 🆕 existe só no site publicado (detectado pelos textos do bundle; a lógica exata ainda não foi lida) · ❓ não verificado.

---

## 1. Arquitetura

- **Front-end:** React 19 + Vite 8 + react-router (HashRouter, URLs como `/#/painel`). Sem Tailwind: o CSS é próprio (`styles.css`, `v2.css`, `theme-tokens.css`).
- **Bibliotecas:** supabase-js, jsPDF + autotable (PDFs), xlsx (importar e exportar planilhas), qrcode, html2canvas, lucide-react.
- **PWA:** `sw.js`, `manifest.webmanifest`, ícones, push no celular.
- **Hospedagem:** Cloudflare Pages, projeto `decarlobeauty`, conta Decarlobeauty. Não há Git ligado. Cada deploy é um upload manual da pasta `dist`.
- **Backend:** Supabase, projeto de ref `fpbdfttdkalvjnkileik` (visto no bundle publicado).
  - Lógica de negócio em funções SQL (RPCs) com RLS.
  - Edge Function `smart-responder` (a antiga `send-push`) para push e para criar login de profissional.
  - Storage com 3 buckets: `portfolio`, `fotos-privadas`, `anexos`.
- **Dois modos** (`src/data/index.js`):
  - Sem variáveis `VITE_SUPABASE_URL` / `VITE_SUPABASE_ANON_KEY`, o app abre em **demonstração**, com dados no navegador, PIN da dona 1234 e PINs das profissionais 1111 a 4444. Esse modo é só para apresentação.
  - Com as variáveis, funciona em produção. **O site publicado é o de produção**: no bundle não há os dados de demonstração.
- **Marca:** azul-marinho `#1F3E66`, rosé `#E3A59C`, pérola `#FAF6F4`. Fontes: Plus Jakarta Sans, Instrument Serif, Great Vibes, Cormorant Garamond, Montserrat, Inter e, 🆕 no publicado, Bricolage Grotesque.

### O que está PERDIDO e precisa ser recuperado
| Item | Situação |
|---|---|
| Código-fonte atual (`src/`) | Perdido. Só existe a versão antiga no GitHub e o build publicado. |
| `supabase/schema.sql` (tabelas, RLS, funções) | Citado no README, **não está no repositório**. |
| `ATIVAR-PUSH.sql`, `FINANCEIRO-AJUSTES.sql`, `RECEPCAO.sql`, `RECEPCAO-PERMISSOES.sql`, `UNIDADE-PRODUTOS.sql` | Citados no código, ausentes do repositório. |
| `supabase/functions/send-push/index.ts` (hoje `smart-responder`) | Ausente. |
| `CHAVES-PUSH.txt` (VAPID e segredos) | Ausente. Fica só no Supabase e com o Christian. |
| Acesso ao Supabase do De Carlo | A conexão do Claude **não enxerga** esse projeto (só vê um projeto de outra conta). É preciso exportar o schema ou dar acesso. |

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
- 🆕 **Reabrir agendamento** (concluído volta a aberto). Se já foi cobrado, a mensagem manda estornar a venda no Caixa primeiro.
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
- 🆕 **Juntar fichas** (duplicadas).
- 🆕 **Inativar / Excluir cadastro.** Se a cliente tem histórico, a exclusão é bloqueada com a mensagem "não pode ser apagada sem perder esse histórico".
- 🆕 **Apagar dados pessoais** (LGPD): "Dados pessoais apagados".
- 🆕 **Autorização de uso de imagem** (`imageUse`, `imageUseDate`), com o aviso "NÃO autoriza uso de imagem".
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
- **Push no celular:** (VAPID) via Edge Function `smart-responder`.
- 🆕 Texto "Ativar neste aparelho".

### Ajustes (`/painel/config`) ✅
Dados da clínica; horários por dia, pausa e passo da agenda; 11 mensagens de WhatsApp editáveis (agendamento, confirmação, lembrete, avaliação, chamar cliente, campanha de volta, aniversário, lista de espera, Clube, fechamento de comissão e mais); página de agendamento; notificações; privacidade e recepção; financeiro (maquininhas, repasse, imposto, fiado, contas fixas); backup e importação; tema claro/escuro.
- 🆕 O código antigo tinha campos de pausa (`breakTime`) e `imposto` na tela. No publicado, ao comparar o código, esses trechos saíram da tela de Ajustes ou foram reorganizados. ❓ A confirmar abrindo o sistema.

### Modo TV (`/tv`) ✅
Tela da recepção com quem está atendendo e os próximos.

---

## 4. Contrato com o banco (o que o schema precisa ter)

**Tabelas:** `settings` (pública), `finance_config` (privada, dados financeiros), `services`, `products`, `barbers`, `barbers_public` (view sem telefone), `clients`, `appointments`, `sales`, `payouts`, `cash`, `plans`, `subscriptions`, `waitlist`, `blocks`, `reviews`, `promos`, `photos`, `expenses`, `announcements`, `staff`, `packages`, `client_files`, `recebimentos`, `push_subscriptions` (nome provável).

**RPCs** (pelo código):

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

🆕 O site publicado usa funções que **não existem no código antigo** (para juntar fichas, apagar dados pessoais, reabrir agendamento, excluir e inativar cadastro). Os nomes exatos estão no bundle publicado e ainda não foram extraídos.

**Segurança descrita no README:** RLS sempre ligado; cliente só vê serviços e profissionais sem telefone e horários ocupados sem nome; profissional não acessa as tabelas de clientes e agendamentos direto, só pelas funções `pro_*`; estoque, venda e conclusão numa única operação; só a gestão estorna.

---

## 5. Próximos passos para reconstruir o código atual

1. **Recuperar o banco:** pedir ao Christian o acesso ao Supabase `fpbdfttdkalvjnkileik` (conectar a conta que o possui) ou exportar o schema, com tabelas, políticas e funções. Isso fecha a parte 🆕 do banco.
2. **Extrair do bundle publicado** o código das funcionalidades 🆕 (agenda/aniversariantes, reabrir, cadastro/juntar/excluir/LGPD, comissões a pagar, relatórios) e reescrevê-las no `src/` para que o build volte a bater com o publicado.
3. **Conferir abrindo o sistema** no navegador (precisa de um login de teste) para validar o que o código sozinho não mostra.
4. **Só depois** atacar o problema da cliente, sobre uma base que já reproduz o site no ar.
5. Enquanto isso, **não publicar nada a partir do `src/` atual**, para não desatualizar o site.
