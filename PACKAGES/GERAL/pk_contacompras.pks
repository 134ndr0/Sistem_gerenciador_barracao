CREATE OR REPLACE PACKAGE          pk_contacompras IS

procedure pkb_html_analcompras( en_dt_inic              date
                              , en_dt_fim               date
                              , en_prod_id              produtor_rural.prod_id%type
                              , sv_sistema   out nocopy varchar2
                              , sv_processo  out nocopy varchar2
                              , sv_msg_erro  out nocopy varchar2
                              , sn_cd_erro   out nocopy number
                              );


END pk_contacompras;
/
