# Sistema Barracão

Sistema web de gestão para um barracão atacadista de frutas: fretes, vendas, pedidos de compra, contas a receber e a pagar, impressões e indicadores. Feito em Oracle APEX, com as regras de negócio em PL/SQL.

## Funcionalidades

| Módulo | O que faz |
|---|---|
| **Fretes** | Cadastro do frete e dos itens (quantidade, embalagem, produtor, valor de envio). Ao concluir, gera o título a receber. Impressão em duas vias com chave PIX e contato. |
| **Vendas** | Cadastro da venda e dos itens, com recebimento à vista ou parcelado (semanal, quinzenal ou mensal). |
| **Pedidos de compra** | Cadastro do pedido e dos itens, com pagamento à vista ou parcelado. Gera o título a pagar. |
| **Contas a receber e a pagar** | Títulos gerados a partir de fretes, vendas e pedidos, sem duplicidade. Parcelas com resto na última, baixa de pagamentos e comprovantes para impressão. |
| **Avisos** | Na tela inicial, os títulos a receber e a pagar vencidos ou a vencer. |
| **Análise do barracão** | Dashboard com faturado, recebido, a receber e atrasado, faturamento dos últimos 12 meses, maiores clientes, a receber por tempo de atraso e maiores devedores. Filtro por mês, mês anterior, últimos 3 meses e ano. |
| **Acesso** | Login próprio pela tabela `USUARIO`, com senha guardada como hash SHA-512 com salt. |

## Tecnologias

- **Oracle APEX 26.2** (Universal Theme) para as telas.
- **PL/SQL** para regras de negócio, impressões em HTML e o dashboard (SVG gerado no navegador, sem biblioteca externa).
- **Oracle Database 19c** (Autonomous Database).
- **Oracle SQL Developer Data Modeler** para o modelo de dados.
- **SQLcl** para compilar e exportar.

## Estrutura do repositório

```
APEX/
  f109.sql                  Export da aplicação APEX (atualizado a cada alteração de página)
BDmodelagem_sistema/        Modelo de dados (abrir o .dmd no Data Modeler)
PACKAGES/
  <TABELA>/                 Package com o nome da tabela que ela trata (ex.: TIT_REC/pk_tit_rec)
  GERAL/                    Impressões, relatórios, dashboard e utilitários
  BACKUP/                   Backup local antes de alterar uma package (fora do git)
.claude/skills/             Padrão de código e roteiro de entrega
```

Cada package tem dois arquivos: `.pks` (especificação) e `.pkb` (corpo).

## Implantação

1. **Tabelas.** Gere o DDL pelo Data Modeler a partir de `BDmodelagem_sistema/` e rode no schema da aplicação.
2. **Packages.** Compile todas as especificações (`.pks`) e depois todos os corpos (`.pkb`), no schema da aplicação. Para corrigir a ordem de dependência, recompile no final:
   ```sql
   exec dbms_utility.compile_schema( schema => user, compile_all => false );
   select object_name, object_type from user_objects where status <> 'VALID';
   ```
3. **Aplicação.** Importe `APEX/f109.sql` pelo App Builder (Import) ou pelo SQLcl conectado como dono do schema.

## Alterando o sistema

1. Extraia do banco o fonte atual da package e grave uma cópia em `PACKAGES/BACKUP/`.
2. Altere o arquivo em `PACKAGES/<pasta>/`, compile e confira se o objeto ficou `VALID`.
3. Se alterou alguma página, exporte a aplicação de novo para `APEX/f109.sql`:
   ```
   apex export -applicationid 109 -dir APEX
   ```
4. Faça o commit. Depois do envio, os backups em `PACKAGES/BACKUP/` podem ser apagados.

## Convenções

- **Codificação:** os fontes PL/SQL são **Windows-1252**. Compile com `set encoding windows-1252` no SQLcl; ler como UTF-8 grava caracteres trocados no banco.
- **Nomes:** packages `pk_<assunto>`, procedures `pkb_<ação>`, functions `fkg_<retorno>`; parâmetros `en_`/`ev_`/`ed_` (entrada) e `sn_`/`sv_` (saída); variáveis `vn_`/`vv_`/`vd_`.
- **Erros:** procedures de negócio devolvem `sv_sistema`, `sv_processo`, `sv_msg_erro` e `sn_cd_erro` em vez de levantar exceção para a tela.
- **Situações:** a coluna `sit` é numérica e a descrição fica na tabela `DOMINIO` (chave `TABELA.COLUNA`).

| Domínio | Valores |
|---|---|
| Título a receber / a pagar | 0 pendente · 1 pago parcial · 2 pago · 3 em atraso · 4 cancelado |
| Frete | 0 em andamento · 1 concluído · 2 cancelado |
| Venda | 0 em andamento · 1 concluída · 2 encerrada · 3 cancelada |
| Pedido de compra | 0 em andamento · 1 concluído · 2 cancelado |

O padrão completo está em [.claude/skills/padrao-plsql/SKILL.md](.claude/skills/padrao-plsql/SKILL.md).
