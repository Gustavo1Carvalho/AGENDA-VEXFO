# Agenda VEXFO Fibra — Atualização 01/12/2026

Novos recursos: **Indicações por vendedores** (com cadastro de vendedores), **origem do cliente** no
agendamento de instalação e **lista mensal** em Negociações.

## ⚠️ Ordem de implantação (importante — diferente da última vez)

1. **Primeiro aplique a migration** no SQL Editor do Supabase/Lovable Cloud (faça backup antes):
   `supabase/migrations/20261201120000_vendedores_origem_cliente.sql`
2. **Depois publique o site** (Netlify).

O site atual continua funcionando com a migration aplicada, porque ela só cria a tabela de vendedores e
colunas novas. Já o site novo precisa dessas estruturas para agendar instalações e abrir Indicações.

A migration pode ser executada mais de uma vez.
Reversão: `supabase/rollbacks/20261201120000_vendedores_origem_cliente_down.sql`. Ela apaga os vendedores,
as indicações de vendedores e a origem registrada nas OS.

### O que o banco ganha

| Estrutura | Conteúdo |
|---|---|
| `sellers` | Cadastro de vendedores: nome (único), telefone e ativo/inativo. Não há exclusão, para preservar o histórico. Acesso só para administradores. |
| `referrals.seller_id` | Indicação feita por um vendedor. O cliente indicador (`referrer_client_id`) passa a ser opcional, e o banco exige **exatamente um** indicador: cliente **ou** vendedor. As indicações existentes não mudam. |
| `service_orders.lead_source` / `lead_source_detail` | Como o cliente chegou até a VEXFO (*Indicação*, *Redes sociais*, *Outro*) e um complemento opcional, como quem indicou ou qual rede social. |

## Funcionalidades

**Indicações** (menu → Indicações) agora tem duas abas:
- **Por clientes:** igual a antes.
- **Por vendedores:** mesmos indicadores, gráficos, filtros e PDF, com o vendedor no lugar do cliente indicador.
  - **Vendedores:** o botão abre o cadastro, onde se pode cadastrar, editar, desativar e reativar vendedores. Também mostra quantas indicações cada vendedor fez e quantas contrataram.
  - **Vendedor desativado:** sai do formulário, mas continua no filtro e no histórico.
- **PDF de indicações:** o botão abre duas opções.
  - **Somente esta aba:** só clientes ou só vendedores, com os filtros da aba.
  - **Clientes e vendedores juntos:** um relatório único do mesmo mês/ano, com resumo geral, comparação por origem, planos, quantidade por agente e por vendedor, e o detalhamento só das indicações que contrataram (clientes e vendedores). Quem não contratou aparece apenas nos totais.

**Agendar serviço**
- Quando o tipo é *Instalação*, aparece o campo obrigatório **"Como o cliente chegou até nós?"**, com um complemento opcional.
- A origem aparece no detalhe da OS.

**Negociações**
- Cada mês tem a sua **lista própria** de clientes em negociação. A tela abre no mês atual, com navegação ◀ ▶, seletor de mês e "Ver todos os meses".
- **Mês da lista:** o cliente entra no mês da **"Data que ficou em negociação"**. Se ela estiver vazia, vale a data do cadastro. No cadastro novo, essa data vem preenchida com hoje.
- Os indicadores (em negociação, bloqueados, aguardando retorno) consideram apenas o mês selecionado.
- Os filtros "Cadastro de/até" foram substituídos pela lista do mês.

**Upgrades**
- Funciona do mesmo jeito: cada mês tem a sua lista, pela **data do upgrade**, com a mesma navegação por mês.
- Os indicadores (upgrades, aumento de receita e plano mais vendido) consideram o mês selecionado. O card "Total registrado" continua mostrando todos os meses.
- Os filtros "Upgrade de/até" foram substituídos pela lista do mês.
