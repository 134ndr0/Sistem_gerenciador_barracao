CREATE OR REPLACE PACKAGE BODY pk_info_visttitpag IS

procedure pkb_mostrainfo ( en_titpag_id in  tit_pag.titpag_id%type 
                         , sv_sistema   out nocopy varchar2
                         , sv_processo  out nocopy varchar2
                         , sv_msg_erro  out nocopy varchar2
                         , sn_cd_erro   out nocopy number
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
                     , pc.dt_compra
                     , pk_coorp_padutil.fkg_dominio('PED_COMPRA.TPPAG', pc.tp_pag) tipo_pg
                     , pe.nome
                     , vtt.vlr_pg
                     , vtt.dt_pg 
                     , vtt.obs
                  from tit_pag        tp
                     , ped_compra     pc
                     , pessoa         pe 
                     , produtor_rural pr
                     , vist_tit_pag   vtt
                 where tp.titpag_id    = en_titpag_id
                   and tp.titpag_id    = vtt.titpag_id
                   and vtt.titpag_id   = en_titpag_id
                   and tp.pedcompra_id = pc.pedcompra_id
                   and pc.prod_id      = pr.prod_id
                   and pr.pessoa_id    = pe.pessoa_id)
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
            htp.p('<div class="row p-3 bg-ligth border-bottom border-dark">');
               htp.p('<div class="col   text-body"> <strong> <span style="font-size: 20px;"> INFORMAÇÕES DO TÍTULO: </span> </strong> </div>');
               htp.p('<div class="col-2 text-body"> <strong> <span style="font-size: 20px;"> TÍTULO Nº: '||reg.numero_tit||' </span> </strong> </div>');
            htp.p('</div>');      
            htp.p('<br>');
           --INFO DATAS
            htp.p('<div class="row text-body">');
               htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DA COMPRA:    ' ||to_date(reg.dt_compra,'DD/MM/YYYY')   ||' </span> </strong> </div>');
               htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DO PAGAMENTO: ' ||to_date(reg.dt_pg,  'DD/MM/YYYY')   ||' </span> </strong> </div>');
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
              htp.p('<div class="col-2"> <strong> <span style="font-size: 12px;"> PAGAMENTO:        </span> </strong> </div>');
              htp.p('<div class="col-4"> <strong> <span style="font-size: 12px;"> VALOR DO TÍTULO:  </span> </strong> </div>');
              htp.p('<div class="col-6"> <strong> <span style="font-size: 12px;"> VALOR PAGO:       </span> </strong> </div>');
              htp.p('<div class="col-8"> <strong> <span style="font-size: 12px;"> OBS:              </span> </strong> </div>');  
           htp.p('</div>');
           htp.p('<div class="row">');
              htp.p('<div class="col-2">  <span style="font-size: 12px;"> '|| reg.tipo_pg                               ||' </span> </div>');
              htp.p('<div class="col-4">  <span style="font-size: 12px;"> '|| to_char(reg.vlr_ttl, 'fml999G999G990D00') ||' </span> </div>');
              htp.p('<div class="col-6">  <span style="font-size: 12px;"> '|| to_char(reg.vlr_pg,  'fml999G999G990D00') ||' </span> </div>');
              htp.p('<div class="col-8">  <span style="font-size: 12px;"> '|| reg.obs                                   ||' </span> </div>');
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
        --ASSINATURA
         htp.p('<div class="container p-3 my-3 border border-dark bg-light">');
            htp.p('<div class="row">');
               htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> ASSINATURA:____________________________________________________  </span> </strong>   </div>');   
            htp.p('</div>');    
         htp.p('</div>');
      
         htp.p('<br></br>'); 
            
      --réplica
       
         htp.p('<div class="container p-3 my-3 border border-dark bg-light">');
           --TÍTULO EMPRESA.
           htp.p('<div class="row p-3 bg-ligth border border-dark">');
              htp.p('<div class="col text-body">  <strong><span style="font-size: 22px;"> CARLOS ALBERTO FERREIRA E OUTRA </span> </strong> </div>');
              htp.p('<div class="col-2 text-body"><strong><span style="font-size: 22px;"> '||vd_dtatual||'                </span> </strong></div>');
           htp.p('</div>');
           htp.p('<hr>');
        
        
        --INFO TÍTULO 
           htp.p('<div class="row p-3 bg-ligth border-bottom border-dark">');
              htp.p('<div class="col   text-body"> <strong> <span style="font-size: 20px;"> INFORMAÇÕES DO TÍTULO: </span> </strong> </div>');
              htp.p('<div class="col-2 text-body"> <strong> <span style="font-size: 20px;"> TÍTULO Nº: '||reg.numero_tit||' </span> </strong> </div>');
           htp.p('</div>');      
           htp.p('<br>');
           --INFO DATAS
           htp.p('<div class="row text-body">');
              htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DA COMPRA:    ' ||to_date(reg.dt_compra,'DD/MM/YYYY')   ||' </span> </strong> </div>');
              htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DO PAGAMENTO:   ' ||to_date(reg.dt_pg,  'DD/MM/YYYY')   ||' </span> </strong> </div>');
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
              htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> VALOR DO TÍTULO:  </span> </strong> </div>');
              htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> VALOR PAGO:       </span> </strong> </div>');
              htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> OBS:              </span> </strong> </div>');  
          htp.p('</div>');
          htp.p('<div class="row">');
             htp.p('<div class="col">  <span style="font-size: 18px;"> '|| reg.tipo_pg                               ||' </span> </div>');
             htp.p('<div class="col">  <span style="font-size: 18px;"> '|| to_char(reg.vlr_ttl, 'fml999G999G990D00') ||' </span> </div>');
             htp.p('<div class="col">  <span style="font-size: 18px;"> '|| to_char(reg.vlr_pg,  'fml999G999G990D00') ||' </span> </div>');
             htp.p('<div class="col">  <span style="font-size: 18px;"> '|| reg.obs                                   ||' </span> </div>');
          htp.p('</div>');
          htp.p('<br>');
           --INFO SITUAÇÃO
           htp.p('<div class="row">');
              htp.p('<div class="col"> <strong> <span style="font-size: 18px; text-body;"> SITUAÇÃO DO TÍTULO: </span>  </strong> </div>');  
           htp.p('</div>');
           htp.p('<div class="row">');
              htp.p('<div class="col">  <span style="font-size: 18px;"> '|| reg.titpag_sit ||' </span> </div>');
           htp.p('</div>');
        htp.p('</div>');
        --ASSINATURA
        htp.p('<div class="container p-3 my-3 border border-dark bg-light">');
           htp.p('<div class="row">');
              htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> ASSINATURA:____________________________________________________  </span> </strong>   </div>');   
           htp.p('</div>');    
        htp.p('</div>');
     
      exception
         when others then 
            if sn_cd_erro is null then 
               sn_cd_erro := 90000;
               raise;
            end if;
            
      end;
   end loop;
EXCEPTION 
   when others then 
      sv_sistema     := 'CA-FRUTAS';
      sv_processo    := 'PK_INFO_VISTTITPAG.PKB_MOSTRAINFO';
      sv_msg_erro    := sqlerrm;
      if sn_cd_erro is null then 
         sn_cd_erro := 99999;
      end if;
      
end pkb_mostrainfo;
                      
                         
END pk_info_visttitpag;
/
