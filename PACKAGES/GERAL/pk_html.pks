CREATE OR REPLACE PACKAGE pk_html IS

-- Layout HTML padrão: documentos impressos (pedido de compra, venda, frete e comprovantes)
-- e avisos de tela (página inicial). Todo o HTML e o CSS ficam aqui: as rotinas pkb_html_*
-- só buscam os dados e chamam estas peças. Textos recebidos são escapados aqui; quem chama passa texto puro.
--
-- Montagem de um documento:
--    pkb_doc_ini;
--    pkb_via_ini( 'Pedido de compra', vn_numero );        -- repete por via
--       pkb_campos_ini;  pkb_campo( 'Cliente', vv_nome, 2 );  pkb_campos_fim;
--       pkb_tabela_ini( t_tab_celula( 'Produto', 'Qtde' ), 'ED' );
--          pkb_tabela_linha( t_tab_celula( reg.descr, reg.qtde ) );
--       pkb_tabela_fim;
--       pkb_total( 'Total', vn_total );
--       pkb_assinatura( 'Assinatura do cliente' );
--    pkb_via_fim;
--    pkb_doc_fim;
--
-- Aviso de tela (classes do tema do APEX):
--    pkb_alerta_ini( 'perigo', 'Títulos a receber atrasados' );   -- sucesso, atencao, perigo, info
--       pkb_tabela_ini( ... );  pkb_tabela_linha( ... );  pkb_tabela_fim;
--       pkb_alerta_total( 'Total', vn_total );
--    pkb_alerta_fim;

type t_tab_celula is table of varchar2(4000);

function fkg_vlr( en_vlr  in  number ) return varchar2;

function fkg_qtde( en_qtde  in  number ) return varchar2;

function fkg_data( ed_data  in  date ) return varchar2;

function fkg_nome_empr return varchar2;

function fkg_doc_pessoa( en_pessoa_id  in  pessoa.pessoa_id%type ) return varchar2;

procedure pkb_doc_ini;

procedure pkb_doc_fim;

procedure pkb_via_ini( ev_titulo   in  varchar2
                     , ev_numero   in  varchar2
                     , ev_via      in  varchar2  default null
                     , eb_simples  in  boolean   default false
                     );

procedure pkb_via_fim;

procedure pkb_campos_ini;

procedure pkb_campo( ev_rotulo   in  varchar2
                   , ev_valor    in  varchar2
                   , en_largura  in  number    default 1
                   );

procedure pkb_campos_fim;

procedure pkb_tabela_ini( et_colunas  in  t_tab_celula
                        , ev_alinha   in  varchar2  default null
                        );

procedure pkb_tabela_linha( et_celulas  in  t_tab_celula );

procedure pkb_tabela_fim;

procedure pkb_totais_ini;

procedure pkb_total( ev_rotulo    in  varchar2
                   , en_valor     in  number
                   , eb_destaque  in  boolean  default false
                   );

procedure pkb_totais_fim;

procedure pkb_pix;

procedure pkb_contato;

procedure pkb_obs( ev_obs  in  varchar2 );

procedure pkb_assinatura( ev_rotulo  in  varchar2 );

procedure pkb_aviso( ev_msg  in  varchar2 );

procedure pkb_alerta_ini( ev_tipo    in  varchar2
                        , ev_titulo  in  varchar2
                        );

procedure pkb_alerta_total( ev_rotulo  in  varchar2
                          , en_valor   in  number
                          );

procedure pkb_alerta_fim;

procedure pkb_erro( ev_sistema   in  varchar2
                  , ev_processo  in  varchar2
                  , ev_msg_erro  in  varchar2
                  , en_cd_erro   in  number
                  );

END pk_html;
/
