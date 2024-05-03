CREATE OR REPLACE PACKAGE pk_titrecvenc IS

  -- Author  : leandro.coelho
  -- Created : 31/07/2023 15:18:49
  -- Purpose : 
 
procedure pkb_html_titrecvenc ( sv_sistema   out nocopy varchar2
                              , sv_processo  out nocopy varchar2
                              , sv_msg_erro  out nocopy varchar2
                              , sn_cd_erro   out nocopy number
                              );

  
  
  
  
END pk_titrecvenc;
/
