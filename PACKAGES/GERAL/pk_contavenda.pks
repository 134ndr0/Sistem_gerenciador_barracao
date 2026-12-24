CREATE OR REPLACE package          pk_contavenda is

procedure pkb_html_analvendas( en_dt_inic   in         date
                             , en_dt_fim    in         date
                             , en_clie_id   in         clie.clie_id%type
                             , sv_sistema   out nocopy varchar2
                             , sv_processo  out nocopy varchar2
                             , sv_msg_erro  out nocopy varchar2
                             , sn_cd_erro   out nocopy number
                             );
end pk_contavenda;
/
