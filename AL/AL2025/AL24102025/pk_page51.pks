CREATE OR REPLACE PACKAGE pk_page51 IS

  -- Author  : LEANDRO COELHO
  -- Created : 28/10/2025 23:28:40
  -- Purpose : 
  
procedure pkb_relat_html( ed_dt_inic    in  date
                        , ed_dt_fim     in  date
                        , en_clie_id    in  clie.clie_id%type
                        , sv_sistema    out varchar2
                        , sv_processo   out varchar2
                        , sv_msg_erro   out varchar2
                        , sn_cd_erro    out number
                        );
END pk_page51;
/
