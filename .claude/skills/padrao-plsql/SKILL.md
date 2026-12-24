---
name: padrao-plsql
description: Padrão de código PL/SQL do sistema barracão (schema CAFRUTAS). Use ao escrever, alterar ou revisar package, function, procedure ou script SQL deste repositório.
---

# Padrão PL/SQL do sistema barracão

Código novo ou alterado segue o estilo já usado nos packages do schema CAFRUTAS. Na dúvida, abra um package vizinho que faça algo parecido e imite-o. Comentários, mensagens e textos de tela são em português do Brasil, com acentuação correta.

## Nomenclatura

| Elemento | Padrão | Exemplo |
|---|---|---|
| Package | `pk_<assunto>` | `pk_venda`, `pk_tit_rec` |
| Procedure | `pkb_<ação>` | `pkb_inc`, `pkb_canc`, `pkb_html_titrecvenc` |
| Function | `fkg_<o que retorna>` | `fkg_pessoa_id`, `fkg_qtde_finaliz` |
| Parâmetro de entrada | `en_` number, `ev_` varchar2, `ed_` date | `en_clie_id`, `ev_cd_usu_bd`, `ed_dt_inic` |
| Parâmetro de saída | `sv_` varchar2, `sn_` number | `sv_msg_erro`, `sn_cd_erro` |
| Parâmetro in out (coleção) | `est_` | `est_venda` |
| Variável local | `vn_` number, `vv_` varchar2, `vd_` date | `vn_totalrec`, `vv_salt` |
| Tipo coleção | `t_tab_<tabela>` | `t_tab_venda is table of venda%rowtype index by binary_integer` |
| Registro de cursor FOR | `reg`, `reg1`, `reg2` | `for reg in (select ...) loop` |
| Alias de tabela | 2–3 letras | `iv` item_venda, `ve` venda, `tr` tit_rec, `pt` parc_tit_rec, `pe` pessoa, `cl` clie, `emb` embala, `pr` produto, `us` usuario |

Tipos de parâmetro e variável que espelham coluna usam `%type` (`en_clie_id in clie.clie_id%type`). Parâmetros `out` levam `nocopy`.

## Layout

- SQL em minúsculas, com vírgula à esquerda e colunas/condições alinhadas:
  ```sql
  select pt.dt_venc
       , pe.nome
    from parc_tit_rec  pt
       , pessoa        pe
   where pt.titrec_id = tr.titrec_id
     and pt.vlr_pg    is null;
  ```
- `BEGIN`, `EXCEPTION` e `END <nome>;` em maiúsculas no corpo das rotinas; `END` sempre repete o nome da rotina.
- Assinaturas com um parâmetro por linha, vírgula à esquerda.

## Tratamento de erro

**Procedures de negócio** devolvem o erro em quatro parâmetros `out`, nesta ordem, sem levantar exceção para a tela:

```sql
, sv_sistema   out nocopy varchar2   -- sempre 'CA-FRUTAS'
, sv_processo  out nocopy varchar2   -- 'PK_X.PKB_Y'
, sv_msg_erro  out nocopy varchar2   -- mensagem para o usuário
, sn_cd_erro   out nocopy number     -- código do erro
```

No bloco `EXCEPTION`: `no_data_found` → `sn_cd_erro := 20000`; `others` → `sn_cd_erro := 99999`, `sv_msg_erro := '...: '||sqlerrm`. Mensagens de validação para o usuário terminam com `Verifique!`.

**Functions** retornam `null` em `no_data_found` e, em `others`, fazem `raise_application_error( -20000, 'PK_X.FKG_Y. Erro.: '||sqlerrm )`.

## Domínios (situações e códigos)

Situações são números na coluna `sit`; a descrição fica na tabela `DOMINIO (dominio, vlr, descr)`, com chave no formato `TABELA.COLUNA` (`'TITREC.SIT'`, `'PED_COMPRA.SIT'`). Para exibir, use `pk_coorp_padutil.fkg_dominio( en_dominio => 'TITREC.SIT', en_vlr => tr.sit )`. Ao comparar `sit` no código, comente o significado ao lado (`and tr.sit not in (2, 4) --diferente de pago e cancelado`). Domínio novo entra como `insert into dominio` em script avulso (skill `entrega-sgbfrutas`).

## Telas (HTML via PL/SQL)

Regiões APEX do tipo PL/SQL Dynamic Content chamam procedures `pkb_html_*`, que montam HTML com `htp.p` usando classes Bootstrap (`container`, `card`, `card-header`, `card-body`, `row`, `col`) e ícones Font Awesome (`fa fa-warning`). Valores em reais: `to_char(valor, 'fml999G999G990D00')`; datas: `to_char(data, 'DD/MM/YYYY')`.

## Arquivos de fonte

- Um arquivo por objeto, nome em minúsculas: `pk_venda.pks` (spec) e `pk_venda.pkb` (body).
- Fonte vigente em `PACKAGES/<TABELA>/` quando a package leva o nome de uma tabela (`pk_tit_rec` → `PACKAGES/TIT_REC/`); relatórios, impressões, dashboards e utilitários em `PACKAGES/GERAL/`. Package nova entra pela mesma regra.
- Conteúdo começa com `CREATE OR REPLACE PACKAGE [BODY] ...` e termina com `/`.
- Codificação **Windows-1252** (ANSI), nunca UTF-8. Ao gerar ou editar um fonte, grave em 1252 e confirme que todo caractere tem equivalente; ao ler, decodifique como 1252. A compilação está na skill `entrega-sgbfrutas`.
