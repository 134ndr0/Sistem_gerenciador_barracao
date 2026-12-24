CREATE OR REPLACE PACKAGE          pk_titpagvenc IS

procedure pkb_html_titpagvenc ( sv_sistema   out nocopy varchar2
                              , sv_processo  out nocopy varchar2
                              , sv_msg_erro  out nocopy varchar2
                              , sn_cd_erro   out nocopy number
                              );

END pk_titpagvenc;
/
