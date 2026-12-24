CREATE OR REPLACE PACKAGE          pk_venda IS

function fkg_qtde_emand( ed_dt_inic   in  date
                       , ed_dt_fim    in  date
                       , en_clie_id   in  clie.clie_id%type
                       ) return number;

function fkg_qtde_finaliz( ed_dt_inic   in  date
                         , ed_dt_fim    in  date
                         , en_clie_id   in  clie.clie_id%type
                         ) return number;

function fkg_qtde_prodvend_clie ( en_dt_inic    in date
                                , en_dt_fim     in date
                                , en_clie_id    in clie.clie_id%type
                                , en_produto_id in produto.produto_id%type
                                , en_embala_id  in embala.embala_id%type
                                ) return number;

type t_tab_venda is table of venda%rowtype index by binary_integer;
procedure pkb_inc ( est_venda      in out nocopy t_tab_venda
                  , sv_sistema        out nocopy varchar2
                  , sv_processo       out nocopy varchar2
                  , sv_msg_erro       out nocopy varchar2
                  , sn_cd_erro        out nocopy number
                  );


procedure pkb_canc( en_venda_id  in   venda.venda_id%type
                  , sv_sistema   out  varchar2
                  , sv_processo  out  varchar2
                  , sv_msg_erro  out  varchar2
                  , sn_cd_erro   out  number
                  );

END pk_venda;
/
