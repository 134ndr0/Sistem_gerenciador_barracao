CREATE OR REPLACE PACKAGE BODY pk_titpag IS


procedure pkb_inc ( est_titpag in out nocopy  t_tab_titpag
                  , sv_sistema    out nocopy  varchar2
                  , sv_processo   out nocopy  varchar2
                  , sv_msg_erro   out nocopy  varchar2
                  , sn_cd_erro    out nocopy  number
                  ) is 

BEGIN
   for i in est_titpag.first .. est_titpag.last
   loop
      begin
         insert into tit_pag ( vlr_ttl
                             , pedcompra_id
                             , obs
                             , dt_incl
                             , sit
                             )
                      values ( est_titpag(i).vlr_ttl
                             , est_titpag(i).pedcompra_id
                             , est_titpag(i).obs
                             , est_titpag(i).dt_incl
                             , est_titpag(i).sit
                             );
      
      exception 
      when others then 
         if sn_cd_erro is null then
            sn_cd_erro := 90100;
         end if;
         raise;
         
      end;
   end loop;

EXCEPTION 
   when others then 
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TITPAG.PKB_INC';
      sv_msg_erro := sqlerrm;
      if sn_cd_erro is null then 
         sn_cd_erro := 99999;
      end if;
      
end pkb_inc;

procedure pkb_infopag_parctitpag ( en_titpag_id     in             tit_pag.titpag_id%type
                                 , en_pedcompra_id  in             ped_compra.pedcompra_id%type
                                 , sv_sistema       out nocopy     varchar2
                                 , sv_processo      out nocopy     varchar2
                                 , sv_msg_erro      out nocopy     varchar2
                                 , sn_cd_erro       out nocopy     number
                                 ) is
   vd_dtatual  date;
                                 
BEGIN
   select to_char(sysdate, 'DD/MM/YYYY') dt_atual
     into vd_dtatual
     from dual;
      
   for reg in ( select tp.dt_incl
                     , tp.vlr_ttl
                     , tp.titpag_id numero_tit
                     , pk_coorp_padutil.fkg_dominio('TIT_PAG.SIT', tp.sit) titpag_sit
                     , pc.numero_ped
                     , pk_coorp_padutil.fkg_dominio('PED_COMPRA.TPPAG', pc.tp_pag) tipo_pg
                     , pe.nome
                     , pc.dt_compra
                     , sum(pt.vlr_pag) vlr_pag
                 from tit_pag        tp
                     , parc_tit_pag   pt
                     , ped_compra     pc
                     , produtor_rural pr
                     , pessoa         pe 
                where tp.titpag_id = en_titpag_id
                   and tp.pedcompra_id = pc.pedcompra_id
                   and tp.pedcompra_id = en_pedcompra_id
                   and tp.titpag_id    = pt.titpag_id
                   and pc.pedcompra_id = en_pedcompra_id
                   and pc.prod_id      = pr.prod_id
                   and pr.pessoa_id    = pe.pessoa_id
               group by tp.dt_incl, tp.vlr_ttl, tp.titpag_id, pc.numero_ped, pe.nome, tp.sit, pc.tp_pag, pc.dt_compra)
   loop
      begin
  
        htp.p('<div class="container p-3 my-3 border border-dark bg-light">');
           --TÍTULO EMPRESA.
           htp.p('<div class="row p-3 bg-ligth border border-dark">');
              htp.p('<div class="col text-body">  <strong><span style="font-size: 22px;"> CARLOS ALBERTO FERREIRA E OUTRA </span> </strong> </div>');
              htp.p('<div class="col-2 text-body"><strong><span style="font-size: 22px;"> '||vd_dtatual||'                </span> </strong></div>');
           htp.p('</div>');
           htp.p('<hr>');
        
        
        --INFO TÍTULO 
           htp.p('<div class="row p-3 bg-light">');
              htp.p('<div class="col   text-body"> <strong> <span style="font-size: 20px;"> INFORMAÇÕES DO TÍTULO: </span> </strong> </div>');
              htp.p('<div class="col-2 text-body"> <strong> <span style="font-size: 20px;"> TÍTULO Nº: '||reg.numero_tit||' </span> </strong> </div>');
           htp.p('</div>');
           htp.p('<hr></hr>');        
           htp.p('<br>');
           --INFO DATAS
           htp.p('<div class="row text-body">');
              htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DA COMPRA:    '        ||to_char(reg.dt_compra,'DD/MM/YYYY')   ||' </span> </strong> </div>');
         --     htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DO ÚLTIMO PAGAMENTO:   ' ||to_char(reg.dt_pag,  'DD/MM/YYYY')   ||' </span> </strong> </div>');
           htp.p('</div>');
           htp.p('<br>');
           htp.p('<hr></hr>'); 
            htp.p('<br>');
           --INFO DESTINATÁRIO
           htp.p('<div class="row text-body">');
              htp.p('<div class="col-2"> <strong> <span style="font-size: 18px;"> PAGO PARA: </span> </strong> </div>');
              htp.p('<div class="col-10"> <span style="font-size: 18px;"> '|| UPPER(reg.nome)  ||' </span> </div>');
           htp.p('</div>');
           htp.p('<br>');
           htp.p('<hr></hr>'); 
           --INFO PAGAMENTO
           htp.p('<div class="row text-body">');
              htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> PAGAMENTO:        </span> </strong> </div>');
              htp.p('<div class="col-6"> <strong> <span style="font-size: 18px;"> VALOR DO TÍTULO:  </span> </strong> </div>');
              htp.p('<div class="col-4"> <strong> <span style="font-size: 18px;"> VALOR PAGO:       </span> </strong> </div>');  
           htp.p('</div>');
           htp.p('<div class="row">');
              htp.p('<div class="col">    <span style="font-size: 18px;"> '|| reg.tipo_pg                                    ||' </span> </div>');
              htp.p('<div class="col-6">  <span style="font-size: 18px;"> '|| to_char(reg.vlr_ttl, 'fml999G999G990D00') ||' </span> </div>');
              htp.p('<div class="col-4">  <span style="font-size: 18px;"> '|| to_char(reg.vlr_pag,  'fml999G999G990D00') ||' </span> </div>');
           htp.p('</div>');
           htp.p('<br></br>');
           htp.p('<br>');
           --INFO SITUAÇÃO
           htp.p('<div class="row">');
              htp.p('<div class="col"> <strong> <span style="font-size: 18px; text-body;"> SITUAÇÃO DO TÍTULO: </span>  </strong> </div>');  
           htp.p('</div>');
           htp.p('<div class="row">');
              htp.p('<div class="col">  <span style="font-size: 18px;"> '|| reg.titpag_sit ||' </span> </div>');
           htp.p('</div>');
        htp.p('</div>');
        
        htp.p('<div class="container p-3 my-3 border border-dark bg-light">');
           htp.p('<div class="row">');
              htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> ASSINATURA:  </span> </strong>   </div>');   
           htp.p('</div>');    
        htp.p('</div>');
      
      
      
      htp.p('<br></br>');
      ---RÉPLICA
        htp.p('<div class="container p-3 my-3 border border-dark bg-light">');
           --TÍTULO EMPRESA.
           htp.p('<div class="row p-3 bg-ligth border border-dark">');
              htp.p('<div class="col text-body">  <strong><span style="font-size: 22px;"> CARLOS ALBERTO FERREIRA E OUTRA </span> </strong> </div>');
              htp.p('<div class="col-2 text-body"><strong><span style="font-size: 22px;"> '||vd_dtatual||'                </span> </strong></div>');
           htp.p('</div>');
           htp.p('<hr>');
        
        
        --INFO TÍTULO 
           htp.p('<div class="row p-3 bg-light">');
              htp.p('<div class="col   text-body"> <strong> <span style="font-size: 20px;"> INFORMAÇÕES DO TÍTULO: </span> </strong> </div>');
              htp.p('<div class="col-2 text-body"> <strong> <span style="font-size: 20px;"> TÍTULO Nº: '||reg.numero_tit||' </span> </strong> </div>');
           htp.p('</div>');
           htp.p('<hr></hr>');        
           htp.p('<br>');
           --INFO DATAS
           htp.p('<div class="row text-body">');
              htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DA COMPRA:    '        ||to_char(reg.dt_compra,'DD/MM/YYYY')   ||' </span> </strong> </div>');
         --     htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DO ÚLTIMO PAGAMENTO:   ' ||to_char(reg.dt_pag,  'DD/MM/YYYY')   ||' </span> </strong> </div>');
           htp.p('</div>');
           htp.p('<br>');
           htp.p('<hr></hr>'); 
            htp.p('<br>');
           --INFO DESTINATÁRIO
           htp.p('<div class="row text-body">');
              htp.p('<div class="col-2"> <strong> <span style="font-size: 18px;"> PAGO PARA: </span> </strong> </div>');
              htp.p('<div class="col-10"> <span style="font-size: 18px;"> '|| UPPER(reg.nome)  ||' </span> </div>');
           htp.p('</div>');
           htp.p('<br>');
           htp.p('<hr></hr>'); 
           --INFO PAGAMENTO
           htp.p('<div class="row text-body">');
              htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> PAGAMENTO:        </span> </strong> </div>');
              htp.p('<div class="col-6"> <strong> <span style="font-size: 18px;"> VALOR DO TÍTULO:  </span> </strong> </div>');
              htp.p('<div class="col-4"> <strong> <span style="font-size: 18px;"> VALOR PAGO:       </span> </strong> </div>');  
           htp.p('</div>');
           htp.p('<div class="row">');
              htp.p('<div class="col">    <span style="font-size: 18px;"> '|| reg.tipo_pg                                    ||' </span> </div>');
              htp.p('<div class="col-6">  <span style="font-size: 18px;"> '|| to_char(reg.vlr_ttl, '999G999G999G999G990D00') ||' </span> </div>');
              htp.p('<div class="col-4">  <span style="font-size: 18px;"> '|| to_char(reg.vlr_pag,  '999G999G999G999G990D00') ||' </span> </div>');
           htp.p('</div>');
           htp.p('<br></br>');
           htp.p('<br>');
           --INFO SITUAÇÃO
           htp.p('<div class="row">');
              htp.p('<div class="col"> <strong> <span style="font-size: 18px; text-body;"> SITUAÇÃO DO TÍTULO: </span>  </strong> </div>');  
           htp.p('</div>');
           htp.p('<div class="row">');
              htp.p('<div class="col">  <span style="font-size: 18px;"> '|| reg.titpag_sit ||' </span> </div>');
           htp.p('</div>');
        htp.p('</div>');
        
         htp.p('<div class="container p-3 my-3 border border-dark bg-light">');
            htp.p('<div class="row">');
               htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> ASSINATURA:  </span> </strong>   </div>');   
            htp.p('</div>');    
         htp.p('</div>');
         
      end;
   end loop;

EXCEPTION
   when others then   
      sv_sistema     := 'CA-FRUTAS';
      sv_processo    := 'PK_TITPAG.PKB_INFOPAG_PARCTITPAG';
      sv_msg_erro    := sqlerrm;
      if sn_cd_erro is null then
         sn_cd_erro  := 99999;
      end if;


END pkb_infopag_parctitpag;

procedure pkb_alt_sit( en_titpag_id in   tit_pag.titpag_id%type
                     , en_sit       in   tit_pag.sit%type
                     , sv_sistema   out  varchar2
                     , sv_processo  out  varchar2
                     , sv_msg_erro  out  varchar2
                     , sn_cd_erro   out  number
                     ) IS
BEGIN                                 
   update tit_pag tp
      set tp.sit       = en_sit
    where tp.titpag_id = en_titpag_id;                                 
EXCEPTION
   when others then 
      sv_processo := 'PK_TITPAG.PKB_ALT_SIT';
      sv_sistema  := 'SGB-FRUTAS';
      sv_msg_erro := sqlerrm;
      if sn_cd_erro is null then 
         sn_cd_erro := 99999;
      end if;

END pkb_alt_sit;
                            
END pk_titpag;
              
              
              
              
       
/
