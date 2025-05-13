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
         htp.p('<div class="container-fluid p-3 my-3">');
            htp.p('<div class="card">');
               htp.p('<div class="card-header">');
                  --TÍTULO EMPRESA.
                  htp.p('<div class="row p-3 bg-ligth">');
                     htp.p('<div class="col-sm text-body"><strong><span style="font-size: 22px;"> CARLOS ALBERTO FERREIRA E OUTRA </span> </strong> </div>');
                     htp.p('<div class="col-2  text-body"><strong><span style="font-size: 22px;"> '||vd_dtatual||'                </span> </strong></div>');
                  htp.p('</div>');
                  htp.p('<hr>');
                  --INFO TÍTULO 
                  htp.p('<div class="row" style="font-size: 18px;">');
                     htp.p('<div class="col"> <strong> TÍTULO Nº: '||reg.numero_tit||' </strong> </div>');
                  htp.p('</div>');      
                  htp.p('<br>');
                   --INFO DATAS
                  htp.p('<div class="row" style="font-size: 18px">');
                     htp.p('<div class="col"><strong>DATA DA COMPRA:      </strong>' ||to_date(reg.dt_compra,'DD/MM/YYYY')    ||' </div>');
                     htp.p('<div class="col"><strong>DATA DO PAGAMENTO:   </strong>' ||to_date(reg.dt_pg,  'DD/MM/YYYY')     ||' </div>');
                  htp.p('</div>');
                  htp.p('<hr>');
                  htp.p('<div class="row" style="font-size: 18px">');
                     htp.p('<div class="col"><strong>COMPRADO DE:         </strong>'|| UPPER(reg.nome)  ||'</div>');
                     htp.p('<div class="col"><strong>SITUAÇÃO DO TÍTULO:  </strong>'|| reg.titpag_sit ||'</div>');
                  htp.p('</div>');
                  htp.p('<br>');
               htp.p('</div>'); --Fecha card-header
               htp.p('<div class="card-body">'); --abre card-body
                   --INFO PAGAMENTO
                  htp.p('<div class="row text-body" style="font-size: 18px;">');
                     htp.p('<div class="col-sm"> <strong>  PAGAMENTO         </strong> </div>');
                     htp.p('<div class="col-sm"> <strong>  VALOR DO TÍTULO   </strong> </div>');
                     htp.p('<div class="col-sm"> <strong>  VALOR PAGO        </strong> </div>');
                     htp.p('<div class="col-sm"> <strong>  OBS               </strong> </div>');  
                  htp.p('</div>');
                  htp.p('<div class="row" style="font-size: 18px;">');
                     htp.p('<div class="col-sm"> '|| reg.tipo_pg                               ||'  </div>');
                     htp.p('<div class="col-sm"> '|| to_char(reg.vlr_ttl, 'fml999G999G990D00') ||'  </div>');
                     htp.p('<div class="col-sm"> '|| to_char(reg.vlr_pg,  'fml999G999G990D00') ||'  </div>');
                     htp.p('<div class="col-sm"> '|| reg.obs                                   ||'  </div>');
                  htp.p('</div>');
                  htp.p('<br></br>');
                  htp.p('<br>');
               htp.p('</div>'); --fecha card-body
               htp.p('<div class="card-footer">');--abre card-footer
                  htp.p('<div class="row" style="font-size: 18px;">');
                     htp.p('<div class="col-sm"> <strong> ASSINATURA:____________________________________________________  </strong>   </div>');   
                  htp.p('</div>');    
               htp.p('</div>');--fecha card-footer
            htp.p('</div>'); --fecha card
         htp.p('</div>'); --fecha container
         
         --RÉPLICA
         htp.p('<div class="container-fluid p-3 my-3">');
            htp.p('<div class="card">');
               htp.p('<div class="card-header">');
                  --TÍTULO EMPRESA.
                  htp.p('<div class="row p-3 bg-ligth">');
                     htp.p('<div class="col-sm text-body"><strong><span style="font-size: 22px;"> CARLOS ALBERTO FERREIRA E OUTRA </span> </strong> </div>');
                     htp.p('<div class="col-2  text-body"><strong><span style="font-size: 22px;"> '||vd_dtatual||'                </span> </strong></div>');
                  htp.p('</div>');
                  htp.p('<hr>');
                  --INFO TÍTULO 
                  htp.p('<div class="row" style="font-size: 18px;">');
                     htp.p('<div class="col"> <strong> TÍTULO Nº: '||reg.numero_tit||' </strong> </div>');
                  htp.p('</div>');      
                  htp.p('<br>');
                   --INFO DATAS
                  htp.p('<div class="row" style="font-size: 18px">');
                     htp.p('<div class="col"><strong>DATA DA COMPRA:      </strong>' ||to_date(reg.dt_compra,'DD/MM/YYYY')    ||' </div>');
                     htp.p('<div class="col"><strong>DATA DO PAGAMENTO:   </strong>' ||to_date(reg.dt_pg,  'DD/MM/YYYY')     ||' </div>');
                  htp.p('</div>');
                  htp.p('<hr>');
                  htp.p('<div class="row" style="font-size: 18px">');
                     htp.p('<div class="col"><strong>COMPRADO DE:         </strong>'|| UPPER(reg.nome)  ||'</div>');
                     htp.p('<div class="col"><strong>SITUAÇÃO DO TÍTULO:  </strong>'|| reg.titpag_sit ||'</div>');
                  htp.p('</div>');
                  htp.p('<br>');
               htp.p('</div>'); --Fecha card-header
               htp.p('<div class="card-body">'); --abre card-body
                   --INFO PAGAMENTO
                  htp.p('<div class="row text-body" style="font-size: 18px;">');
                     htp.p('<div class="col-sm"> <strong>  PAGAMENTO         </strong> </div>');
                     htp.p('<div class="col-sm"> <strong>  VALOR DO TÍTULO   </strong> </div>');
                     htp.p('<div class="col-sm"> <strong>  VALOR PAGO        </strong> </div>');
                     htp.p('<div class="col-sm"> <strong>  OBS               </strong> </div>');  
                  htp.p('</div>');
                  htp.p('<div class="row" style="font-size: 18px;">');
                     htp.p('<div class="col-sm"> '|| reg.tipo_pg                               ||'  </div>');
                     htp.p('<div class="col-sm"> '|| to_char(reg.vlr_ttl, 'fml999G999G990D00') ||'  </div>');
                     htp.p('<div class="col-sm"> '|| to_char(reg.vlr_pg,  'fml999G999G990D00') ||'  </div>');
                     htp.p('<div class="col-sm"> '|| reg.obs                                   ||'  </div>');
                  htp.p('</div>');
                  htp.p('<br></br>');
                  htp.p('<br>');
               htp.p('</div>'); --fecha card-body
               htp.p('<div class="card-footer">');--abre card-footer
                  htp.p('<div class="row" style="font-size: 18px;">');
                     htp.p('<div class="col-sm"> <strong> ASSINATURA:____________________________________________________  </strong>   </div>');   
                  htp.p('</div>');    
               htp.p('</div>');--fecha card-footer
            htp.p('</div>'); --fecha card
         htp.p('</div>'); --fecha container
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
