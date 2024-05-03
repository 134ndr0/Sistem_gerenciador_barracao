create or replace package body pk_tit_rec is

procedure pkb_incvenda ( en_venda_id venda.venda_id%type 
                       , sv_sistema   out nocopy varchar2
                       , sv_processo  out nocopy varchar2
                       , sv_msg_erro  out nocopy varchar2
                       , sn_cd_erro   out nocopy number
                       ) is

   
   vv_obs         venda.obs%type;
   vd_data_atual  date;
   vn_vlrttl      number(10,2);
   
   
BEGIN
   vd_data_atual := to_date(sysdate, 'DD-MM-YYYY');
    
     
   if en_venda_id is not null then   
   
      select ve.obs
           , sum(iv.qtde * iv.vlr) vlr_ttl
        into vv_obs
           , vn_vlrttl
        from venda  ve 
           , item_venda iv
      where ve.venda_id = en_venda_id
        and ve.venda_id = iv.venda_id
      group by ve.obs;
      
       
         --insere info venda na tabela tit_rec
         insert into tit_rec (titrec_id, venda_id, obs, sit, dt_incl, vlr_ttl) 
                      values (titrec_seq.nextval, en_venda_id, vv_obs, 0, vd_data_atual, vn_vlrttl );   
                      
         
   end if;
   
EXCEPTION
         
   when no_data_found then 
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TIT_REC.FKG_INC_TITREC';
      sv_msg_erro := 'Nenhuma informação encontrada';
      if sn_cd_erro is null then 
         sn_cd_erro  := 29999;
      end if;      
 
   when too_many_rows then
      sv_sistema  := 'CA-FRUTAS';  
      sv_processo := 'PK_TIT_REC.FKG_INC_TITREC';  
      sv_msg_erro := 'Mais de uma linha retornada. Erro: '|| sqlerrm;
      if sn_cd_erro is null then 
         sn_cd_erro  := 39999;
      end if;
      
   when others then 
      sv_sistema  := 'CA-FRUTAS';   
      sv_processo := 'PK_TIT_REC.FKG_INC_TITREC';
      sv_msg_erro := 'Erro desconhecido. Erro: '|| sqlerrm;
      if sn_cd_erro is null then 
         sn_cd_erro  := 99999;         
      end if;                                                                   
   
end pkb_incvenda;

procedure pkb_incfrete ( en_fretes_id fretes.fretes_id%type 
                       , sv_sistema   out nocopy varchar2
                       , sv_processo  out nocopy varchar2
                       , sv_msg_erro  out nocopy varchar2
                       , sn_cd_erro   out nocopy number
                       ) is
                       
   vv_obs         venda.obs%type;
   vd_data_atual  date;
   vn_vlrttl      number(10,2);
   vn_somavlrttl  number(10,2);
   
                          
BEGIN


   vd_data_atual := to_date(sysdate, 'DD-MM-YYYY');
   
   if en_fretes_id is not null then
         
      select sum(it.vlr * it.qtde) valor_total
        into vn_vlrttl
        from fretes     fr
           , item_frete it
       where fr.fretes_id = en_fretes_id
         and fr.fretes_id = it.fretes_id
         and it.fretes_id = en_fretes_id;
      
     begin 
        insert into tit_rec (fretes_id, vlr_ttl, dt_incl, sit) 
                      values (en_fretes_id, vn_vlrttl, vd_data_atual, 0);
         
        update fretes fr set fr.sit = 1 where fr.fretes_id = en_fretes_id;
        
     exception 
     when others then 
        if sn_cd_erro is null then
           sn_cd_erro := 90000;
           raise;
        end if;
        
     end; 
   end if;
      
     
EXCEPTION
when others then
   sv_sistema   := 'CA-FRUTAS';
   sv_processo  := 'PK_TIT_REC.PKB_INCFRETE';
   sv_msg_erro  := sqlerrm;
   if sn_cd_erro is null then 
      sn_cd_erro := 99999;
   end if;
   
   
END pkb_incfrete;


procedure pkb_infopag_parctitrec ( en_titrec_id     in             tit_rec.titrec_id%type
                                 , en_venda_id      in             venda.venda_id%type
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
      
   for reg in ( select tr.dt_incl
                     , tr.vlr_ttl
                     , tr.titrec_id numero_tit
                     , pk_coorp_padutil.fkg_dominio('TITREC.SIT', tr.sit) titrec_sit
                     , ve.numero_venda
                     , ve.dt_envio
                     , pk_coorp_padutil.fkg_dominio('VENDA_TPREC.SIT', ve.tp_rec) tipo_pg
                     , pe.nome
                     , ve.dt_venda
                     , sum(pt.vlr_pg) vlr_pag
                  from tit_rec        tr
                     , parc_tit_rec   pt
                     , venda          ve
                     , clie           cl
                     , pessoa         pe 
                 where tr.titrec_id    = en_titrec_id
                   and tr.venda_id     = ve.venda_id
                   and tr.venda_id     = en_venda_id
                   and tr.titrec_id    = pt.titrec_id
                   and ve.venda_id     = en_venda_id
                   and ve.clie_id      = cl.clie_id
                   and cl.pessoa_id    = pe.pessoa_id
               group by tr.dt_incl, tr.vlr_ttl, tr.titrec_id, ve.numero_venda, pe.nome, tr.sit, ve.tp_rec, ve.dt_venda, ve.dt_envio)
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
               htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DA VENDA:    '        ||to_char(reg.dt_venda,'DD/MM/YYYY')   ||' </span> </strong> </div>');
               if reg.dt_envio is not null then
               htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DA ENTREGA:   ' ||to_char(reg.dt_envio,  'DD/MM/YYYY')   ||' </span> </strong> </div>');
               end if;
            htp.p('</div>');
            htp.p('<br>');
            htp.p('<hr></hr>'); 
            htp.p('<br>');
            --INFO DESTINATÁRIO
            htp.p('<div class="row text-body">');
               htp.p('<div class="col-2"> <strong> <span style="font-size: 18px;"> RECEBEMOS DE: </span> </strong> </div>');
               htp.p('<div class="col-10"> <span style="font-size: 18px;"> '|| UPPER(reg.nome)  ||' </span> </div>');
            htp.p('</div>');
            htp.p('<br>');
            htp.p('<hr></hr>'); 
           --INFO PAGAMENTO
            htp.p('<div class="row text-body">');
               htp.p('<div class="col"> <strong> <span style="font-size: 18px;">   PAGAMENTO:     </span> </strong> </div>');
               htp.p('<div class="col-6"> <strong> <span style="font-size: 18px;"> VALOR DO TÍTULO:  </span> </strong> </div>');
               htp.p('<div class="col-4"> <strong> <span style="font-size: 18px;"> VALOR PAGO:       </span> </strong> </div>');  
            htp.p('</div>');
            htp.p('<div class="row">');
               htp.p('<div class="col">    <span style="font-size: 18px;"> '|| reg.tipo_pg                                    ||' </span> </div>');
               htp.p('<div class="col-6">  <span style="font-size: 18px;"> '|| to_char(reg.vlr_ttl, 'fml999G999G990D00') ||' </span> </div>');
               htp.p('<div class="col-4">  <span style="font-size: 18px;"> '|| to_char(reg.vlr_pag, 'fml999G999G990D00') ||' </span> </div>');
            htp.p('</div>');
            htp.p('<br></br>');
            htp.p('<br>');
           --INFO SITUAÇÃO
            htp.p('<div class="row">');
               htp.p('<div class="col"> <strong> <span style="font-size: 18px; text-body;"> SITUAÇÃO DO TÍTULO: </span>  </strong> </div>');  
            htp.p('</div>');
            htp.p('<div class="row">');
               htp.p('<div class="col">  <span style="font-size: 18px;"> '|| reg.titrec_sit ||' </span> </div>');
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
               htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DA COMPRA:    '        ||to_char(reg.dt_venda,'DD/MM/YYYY')   ||' </span> </strong> </div>');
               if reg.dt_envio is not null then 
               htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DA ENTREGA:   ' ||to_char(reg.dt_envio,  'DD/MM/YYYY')   ||' </span> </strong> </div>');
               end if;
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
               htp.p('<div class="col"> <strong> <span style="font-size: 18px;">   PAGAMENTO:        </span> </strong> </div>');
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
               htp.p('<div class="col">  <span style="font-size: 18px;"> '|| reg.titrec_sit ||' </span> </div>');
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


END pkb_infopag_parctitrec;

procedure pkb_infopag_visttitrec ( en_titrec_id     in             tit_rec.titrec_id%type
                                 , en_venda_id      in             venda.venda_id%type
                                 , en_fretes_id     in             fretes.fretes_id%type
                                 , sv_sistema       out nocopy     varchar2
                                 , sv_processo      out nocopy     varchar2
                                 , sv_msg_erro      out nocopy     varchar2
                                 , sn_cd_erro       out nocopy     number
                                 ) is 
  
   vd_dtatual date;
                                 
BEGIN
    
   select to_char(sysdate, 'DD/MM/YYYY') dt_atual
     into vd_dtatual
     from dual;
     
   if en_fretes_id is null then 
      
      for reg in ( select tr.dt_incl
                        , tr.vlr_ttl
                        , tr.titrec_id numero_tit
                        , pk_coorp_padutil.fkg_dominio('TITREC.SIT', tr.sit) titrec_sit
                        , ve.numero_venda
                        , ve.dt_venda
                        , pk_coorp_padutil.fkg_dominio('VENDA_TPREC.SIT', ve.tp_rec) tipo_pg
                        , pe.nome
                        , vtr.vlr
                        , vtr.dt_pag 
                        , vtr.obs
                     from tit_rec        tr
                        , venda          ve
                        , pessoa         pe 
                        , clie           cl
                        , vist_tit_rec   vtr
                    where tr.titrec_id    = en_titrec_id
                      and tr.titrec_id    = vtr.titrec_id
                      and vtr.titrec_id   = en_titrec_id
                      and tr.venda_id     = ve.venda_id
                      and ve.clie_id      = cl.clie_id
                      and cl.pessoa_id    = pe.pessoa_id)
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
                  htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DA COMPRA:    ' ||to_date(reg.dt_venda,'DD/MM/YYYY')   ||' </span> </strong> </div>');
                  htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DO PAGAMENTO:   ' ||to_date(reg.dt_pag,  'DD/MM/YYYY')   ||' </span> </strong> </div>');
               htp.p('</div>');
               htp.p('<br>');
               htp.p('<hr></hr>'); 
               htp.p('<br>');
              --INFO DESTINATÁRIO
              htp.p('<div class="row text-body">');
                 htp.p('<div class="col-2"> <strong> <span style="font-size: 18px;"> RECEBEMOS DE: </span> </strong> </div>');
                 htp.p('<div class="col-10"> <span style="font-size: 18px;"> '|| UPPER(reg.nome)  ||' </span> </div>');
              htp.p('</div>');
              htp.p('<br>');
              htp.p('<hr></hr>'); 
              --INFO PAGAMENTO
              htp.p('<div class="row text-body">');
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> PAGAMENTO:        </span> </strong> </div>');
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> VALOR DO TÍTULO:  </span> </strong> </div>');
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> VALOR PAGO:       </span> </strong> </div>'); 
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> OBS:       </span> </strong> </div>'); 
              htp.p('</div>');
              htp.p('<div class="row">');
                 htp.p('<div class="col">    <span style="font-size: 18px;"> '|| reg.tipo_pg                                ||' </span> </div>');
                 htp.p('<div class="col">  <span style="font-size: 18px;"> '|| to_char(reg.vlr_ttl, 'fml999G999G990D00')  ||' </span> </div>');
                 htp.p('<div class="col">  <span style="font-size: 18px;"> '|| to_char(reg.vlr,  'fml999G999G990D00')     ||' </span> </div>');
                 htp.p('<div class="col">    <span style="font-size: 18px;"> '|| reg.obs                                    ||' </span> </div>');
              htp.p('</div>');
              htp.p('<br></br>');
              htp.p('<br>');
              --INFO SITUAÇÃO
              htp.p('<div class="row">');
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px; text-body;"> SITUAÇÃO DO TÍTULO: </span>  </strong> </div>');  
              htp.p('</div>');
              htp.p('<div class="row">');
                 htp.p('<div class="col">  <span style="font-size: 18px;"> '|| reg.titrec_sit ||' </span> </div>');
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
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DA COMPRA:    ' ||to_date(reg.dt_venda,'DD/MM/YYYY')   ||' </span> </strong> </div>');
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DO PAGAMENTO:   ' ||to_date(reg.dt_pag,  'DD/MM/YYYY')   ||' </span> </strong> </div>');
              htp.p('</div>');
              htp.p('<br>');
              htp.p('<hr></hr>'); 
               htp.p('<br>');
              --INFO DESTINATÁRIO
              htp.p('<div class="row text-body">');
                 htp.p('<div class="col-2"> <strong> <span style="font-size: 18px;"> RECEBEMOS DE: </span> </strong> </div>');
                 htp.p('<div class="col-10"> <span style="font-size: 18px;"> '|| UPPER(reg.nome)  ||' </span> </div>');
              htp.p('</div>');
              htp.p('<br>');
              htp.p('<hr></hr>'); 
              --INFO PAGAMENTO
              htp.p('<div class="row text-body">');
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> PAGAMENTO:        </span> </strong> </div>');
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> VALOR DO TÍTULO:  </span> </strong> </div>');
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> VALOR PAGO:       </span> </strong> </div>'); 
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> OBS:       </span> </strong> </div>'); 
              htp.p('</div>');
              htp.p('<div class="row">');
                 htp.p('<div class="col">    <span style="font-size: 18px;"> Á VISTA </span> </div>');
                 htp.p('<div class="col">  <span style="font-size: 18px;">   '|| to_char(reg.vlr_ttl, 'fml999G999G990D00')  ||' </span> </div>');
                 htp.p('<div class="col">  <span style="font-size: 18px;">   '|| to_char(reg.vlr,  'fml999G999G990D00')     ||' </span> </div>');
                 htp.p('<div class="col">    <span style="font-size: 18px;"> '|| reg.obs                                    ||' </span> </div>');
              htp.p('</div>');
              htp.p('<br></br>');
              htp.p('<br>');
              --INFO SITUAÇÃO
              htp.p('<div class="row">');
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px; text-body;"> SITUAÇÃO DO TÍTULO: </span>  </strong> </div>');  
              htp.p('</div>');
              htp.p('<div class="row">');
                 htp.p('<div class="col">  <span style="font-size: 18px;"> '|| reg.titrec_sit ||' </span> </div>');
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
      
   else
      for reg2 in ( select tr.dt_incl
                        , tr.vlr_ttl
                        , tr.titrec_id numero_tit
                        , pk_coorp_padutil.fkg_dominio('TITREC.SIT', tr.sit) titrec_sit
                        , fr.fretes_id
                        , fr.dt_incl   dtincl_fretes
                        , pe.nome
                        , vtr.vlr
                        , vtr.dt_pag
                        , vtr.obs
                     from tit_rec        tr
                        , fretes         fr
                        , pessoa         pe 
                        , clie           cl
                        , vist_tit_rec   vtr
                    where tr.titrec_id    = en_titrec_id
                      and tr.titrec_id    = vtr.titrec_id
                      and vtr.titrec_id   = en_titrec_id
                      and tr.fretes_id    = fr.fretes_id
                      and fr.fretes_id    = en_fretes_id
                      and fr.clie_id      = cl.clie_id
                      and cl.pessoa_id    = pe.pessoa_id)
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
                  htp.p('<div class="col-2 text-body"> <strong> <span style="font-size: 20px;"> TÍTULO Nº: '||reg2.numero_tit||' </span> </strong> </div>');
               htp.p('</div>');      
               htp.p('<br>');
              --INFO DATAS
               htp.p('<div class="row text-body">');
                  htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DO FRETE:    ' ||to_date(reg2.dtincl_fretes,'DD/MM/YYYY')   ||' </span> </strong> </div>');
                  htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DO PAGAMENTO:   ' ||to_date(reg2.dt_pag,  'DD/MM/YYYY')   ||' </span> </strong> </div>');
               htp.p('</div>');
               htp.p('<br>');
               htp.p('<hr></hr>'); 
               htp.p('<br>');
              --INFO DESTINATÁRIO
              htp.p('<div class="row text-body">');
                 htp.p('<div class="col-2"> <strong> <span style="font-size: 18px;"> RECEBEMOS DE: </span> </strong> </div>');
                 htp.p('<div class="col-10"> <span style="font-size: 18px;"> '|| UPPER(reg2.nome)  ||' </span> </div>');
              htp.p('</div>');
              htp.p('<br>');
              htp.p('<hr></hr>'); 
              --INFO PAGAMENTO
              htp.p('<div class="row text-body">');
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> PAGAMENTO:        </span> </strong> </div>');
                 htp.p('<div class="col-6"> <strong> <span style="font-size: 18px;"> VALOR DO TÍTULO:  </span> </strong> </div>');
                 htp.p('<div class="col-4"> <strong> <span style="font-size: 18px;"> VALOR PAGO:       </span> </strong> </div>'); 
                 htp.p('<div class="col-4"> <strong> <span style="font-size: 18px;"> OBS:       </span> </strong> </div>'); 
              htp.p('</div>');
              htp.p('<div class="row">');
                 htp.p('<div class="col">    <span style="font-size: 18px;"> Á VISTA </span> </div>');
                 htp.p('<div class="col-6">  <span style="font-size: 18px;"> '|| to_char(reg2.vlr_ttl, 'fml999G999G990D00')  ||' </span> </div>');
                 htp.p('<div class="col-4">  <span style="font-size: 18px;"> '|| to_char(reg2.vlr,  'fml999G999G990D00')     ||' </span> </div>');
                 htp.p('<div class="col">    <span style="font-size: 18px;"> '|| reg2.obs                                    ||' </span> </div>');
              htp.p('</div>');
              htp.p('<br></br>');
              htp.p('<br>');
              --INFO SITUAÇÃO
              htp.p('<div class="row">');
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px; text-body;"> SITUAÇÃO DO TÍTULO: </span>  </strong> </div>');  
              htp.p('</div>');
              htp.p('<div class="row">');
                 htp.p('<div class="col">  <span style="font-size: 18px;"> '|| reg2.titrec_sit ||' </span> </div>');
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
                 htp.p('<div class="col-2 text-body"> <strong> <span style="font-size: 20px;"> TÍTULO Nº: '||reg2.numero_tit||' </span> </strong> </div>');
              htp.p('</div>');      
              htp.p('<br>');
              --INFO DATAS
              htp.p('<div class="row text-body">');
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DO FRETE:    ' ||to_date(reg2.dtincl_fretes,'DD/MM/YYYY')   ||' </span> </strong> </div>');
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px;"> DATA DO PAGAMENTO:   ' ||to_date(reg2.dt_pag,  'DD/MM/YYYY')   ||' </span> </strong> </div>');
              htp.p('</div>');
              htp.p('<br>');
              htp.p('<hr></hr>'); 
               htp.p('<br>');
              --INFO DESTINATÁRIO
              htp.p('<div class="row text-body">');
                 htp.p('<div class="col-2"> <strong> <span style="font-size: 18px;"> RECEBEMOS DE: </span> </strong> </div>');
                 htp.p('<div class="col-10"> <span style="font-size: 18px;"> '|| UPPER(reg2.nome)  ||' </span> </div>');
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
                 htp.p('<div class="col">    <span style="font-size: 18px;"> Á VISTA </span> </div>');
                 htp.p('<div class="col-6">  <span style="font-size: 18px;"> '|| to_char(reg2.vlr_ttl, 'fml999G999G990D00') ||' </span> </div>');
                 htp.p('<div class="col-4">  <span style="font-size: 18px;"> '|| to_char(reg2.vlr,  'fml999G999G990D00') ||' </span> </div>');
              htp.p('</div>');
              htp.p('<br></br>');
              htp.p('<br>');
              --INFO SITUAÇÃO
              htp.p('<div class="row">');
                 htp.p('<div class="col"> <strong> <span style="font-size: 18px; text-body;"> SITUAÇÃO DO TÍTULO: </span>  </strong> </div>');  
              htp.p('</div>');
              htp.p('<div class="row">');
                 htp.p('<div class="col">  <span style="font-size: 18px;"> '|| reg2.titrec_sit ||' </span> </div>');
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
                  sn_cd_erro := 90100;
                  raise;
               end if;
               
         end;
      end loop;
      
   end if;
    
EXCEPTION 
   when others then 
      sv_sistema     := 'CA-FRUTAS';
      sv_processo    := 'PK_INFOPAG.PKB_VISTTITREC';
      sv_msg_erro    := sqlerrm;
      if sn_cd_erro is null then 
         sn_cd_erro := 99999;
      end if;



end pkb_infopag_visttitrec;
  
end pk_tit_rec;
/
