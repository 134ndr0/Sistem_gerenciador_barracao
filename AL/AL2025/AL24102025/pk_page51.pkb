CREATE OR REPLACE PACKAGE BODY pk_page51 IS

procedure pkb_relat_html( ed_dt_inic    in  date
                        , ed_dt_fim     in  date
                        , en_clie_id    in  clie.clie_id%type
                        , sv_sistema    out varchar2
                        , sv_processo   out varchar2
                        , sv_msg_erro   out varchar2
                        , sn_cd_erro    out number
                        ) is
                         
BEGIN
   htp.p('<div class="container">'); --abre container
      
      htp.p('<div class="card">'); --abre card
         
         htp.p('<div class="card-header">'); --abre card-header
            
            
         
         htp.p('</div>'); --fecha card-header
      
      htp.p('</div>'); --fecha card   
   
   htp.p('</div>'); -- fecha container



EXCEPTION
   when others then 
      sv_processo := 'PK_PAGE51.PKB_RELAT_HTML'; 
      sv_sistema  := 'CA-FRUTAS';
      sv_msg_erro := sqlerrm;
      if sn_cd_erro is null then 
         sn_cd_erro := 99999;
      end if;

END pkb_relat_html;

END pk_page51;
/
