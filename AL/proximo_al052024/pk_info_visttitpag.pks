CREATE OR REPLACE PACKAGE pk_info_visttitpag IS

procedure pkb_mostrainfo ( en_titpag_id in  tit_pag.titpag_id%type 
                         , sv_sistema   out nocopy varchar2
                         , sv_processo  out nocopy varchar2
                         , sv_msg_erro  out nocopy varchar2
                         , sn_cd_erro   out nocopy number
                         );
                         

END pk_info_visttitpag;
/
