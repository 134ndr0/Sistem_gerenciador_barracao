CREATE OR REPLACE PACKAGE BODY pk_tit_rec IS

function fkg_qtdefrete( en_fretes_id in fretes.fretes_id%type ) return number is
                       
   vn_qtde_frete    number(10);
BEGIN   
   select sum(tr.vlr_ttl) qtde_rec
     into vn_qtde_frete
     from tit_rec tr
    where tr.fretes_id = en_fretes_id;
    
   return ( vn_qtde_frete );
   
EXCEPTION
   when no_data_found then 
      return(0);
      
   when others then 
      raise_application_error( -20000, 'Erro.: '||sqlerrm||' Processo.: PK_TIT_REC.FKG_QTDEFRETE');

END fkg_qtdefrete;

function fkg_vlrttl_frete( en_clie_id   in clie.clie_id%type
                         , ed_dt_inic   in date 
                         , ed_dt_fim    in date
                         ) return number IS 
                    
   vn_vlr_ttl  number(10,2);     
BEGIN
   select distinct sum(tr.vlr_ttl)
     into vn_vlr_ttl
     from tit_rec  tr 
        , fretes   fr
    where tr.fretes_id  = fr.fretes_id
      and fr.sit        = 1 --CONCLUÍDO
      and tr.sit        = 2 --PAGO
      and fr.clie_id    = en_clie_id
      and fr.dt_incl between ed_dt_inic and ed_dt_fim;
    
   return( vn_vlr_ttl );
EXCEPTION
   when no_data_found then 
      return( 0 );
      
   when others then 
      raise_application_error( -20000, ' PK_TIT_REC.FKG_VLRTTL_FRETE. Erro.: '||sqlerrm);
                          
END fkg_vlrttl_frete;


function fkg_qtdevend ( ed_dt_inic    in date
                      , ed_dt_fim     in date 
                      ) return number is
                       
   vn_qtde_vend    number(10);
BEGIN   
   select sum(tr.vlr_ttl) qtde_rec
     into vn_qtde_vend
     from tit_rec tr
    where tr.sit       = 2 --pago
      and tr.fretes_id is null 
      and tr.dt_incl between ed_dt_inic and ed_dt_fim;
      
   
   return ( vn_qtde_vend );
   
EXCEPTION
   when no_data_found then 
      return(0);
      
   when others then 
      raise_application_error( -20000, 'Erro.: '||sqlerrm||' Processo.: PK_TIT_REC.FKG_QTDEVEND');

END fkg_qtdevend;

function fkg_vlrttl_venda( en_clie_id  in clie.clie_id%type
                         , ed_dt_inic   in date 
                         , ed_dt_fim    in date
                         ) return number IS 
                    
   vn_vlr_ttl  number(10,2);     
BEGIN
   select distinct sum(tr.vlr_ttl)
     into vn_vlr_ttl
     from tit_rec  tr 
        , venda    ve
    where tr.venda_id  = ve.venda_id
      and ve.sit       = 1 --CONCLUÍDO
      and tr.sit       = 2 --PAGO
      and ve.clie_id   = en_clie_id
      and tr.dt_incl between ed_dt_inic and ed_dt_fim;
    
   return( vn_vlr_ttl );
EXCEPTION
   when no_data_found then 
      return( 0 );
      
   when others then 
      raise_application_error( -20000, ' PK_TIT_REC.FKG_VLRTTL_VENDA. Erro.: '||sqlerrm);
                          
END fkg_vlrttl_venda;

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
                        htp.p('<div class="col"><strong>DATA DA VENDA:      </strong>' ||to_date(reg.dt_venda,'DD/MM/YYYY')    ||' </div>');
                        htp.p('<div class="col"><strong>DATA DA ENTREGA:   </strong>' ||to_date(reg.dt_pag,  'DD/MM/YYYY')     ||' </div>');
                     htp.p('</div>');
                     htp.p('<hr>');
                     htp.p('<div class="row" style="font-size: 18px">');
                        htp.p('<div class="col"><strong>RECEBEMOS DE:         </strong>'|| UPPER(reg.nome)  ||'</div>');
                        htp.p('<div class="col"><strong>SITUAÇÃO DO TÍTULO:  </strong>'|| reg.titrec_sit ||'</div>');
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
                        htp.p('<div class="col-sm"> '|| to_char(reg.vlr,  'fml999G999G990D00') ||'  </div>');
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
         --réplica 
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
                        htp.p('<div class="col"><strong>DATA DA VENDA:      </strong>' ||to_date(reg.dt_venda,'DD/MM/YYYY')    ||' </div>');
                        htp.p('<div class="col"><strong>DATA DO PAGAMENTO:   </strong>' ||to_date(reg.dt_pag,  'DD/MM/YYYY')     ||' </div>');
                     htp.p('</div>');
                     htp.p('<hr>');
                     htp.p('<div class="row" style="font-size: 18px">');
                        htp.p('<div class="col"><strong>RECEBEMOS DE:         </strong>'|| UPPER(reg.nome)  ||'</div>');
                        htp.p('<div class="col"><strong>SITUAÇÃO DO TÍTULO:  </strong>'|| reg.titrec_sit ||'</div>');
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
                        htp.p('<div class="col-sm"> '|| to_char(reg.vlr,  'fml999G999G990D00') ||'  </div>');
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
                        htp.p('<div class="col"> <strong> TÍTULO Nº: '||reg2.numero_tit||' </strong> </div>');
                     htp.p('</div>');      
                     htp.p('<br>');
                      --INFO DATAS
                     htp.p('<div class="row" style="font-size: 18px">');
                        htp.p('<div class="col"><strong>DATA DO FRETE:      </strong>' ||to_date(reg2.dtincl_fretes,'DD/MM/YYYY')    ||' </div>');
                        htp.p('<div class="col"><strong>DATA DO PAGAMENTO:   </strong>' ||to_date(reg2.dt_pag,  'DD/MM/YYYY')     ||' </div>');
                     htp.p('</div>');
                     htp.p('<hr>');
                     htp.p('<div class="row" style="font-size: 18px">');
                        htp.p('<div class="col"><strong>RECEBEMOS DE:         </strong>'|| UPPER(reg2.nome)  ||'</div>');
                        htp.p('<div class="col"><strong>SITUAÇÃO DO TÍTULO:  </strong>'|| reg2.titrec_sit ||'</div>');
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
                        htp.p('<div class="col-sm"> Á VISTA  </div>');
                        htp.p('<div class="col-sm"> '|| to_char(reg2.vlr_ttl, 'fml999G999G990D00') ||'  </div>');
                        htp.p('<div class="col-sm"> '|| to_char(reg2.vlr,  'fml999G999G990D00') ||'  </div>');
                        htp.p('<div class="col-sm"> '|| reg2.obs                                   ||'  </div>');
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
         --réplica 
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
                        htp.p('<div class="col"> <strong> TÍTULO Nº: '||reg2.numero_tit||' </strong> </div>');
                     htp.p('</div>');      
                     htp.p('<br>');
                      --INFO DATAS
                     htp.p('<div class="row" style="font-size: 18px">');
                        htp.p('<div class="col"><strong>DATA DO FRETE:      </strong>' ||to_date(reg2.dtincl_fretes,'DD/MM/YYYY')    ||' </div>');
                        htp.p('<div class="col"><strong>DATA DO PAGAMENTO:   </strong>' ||to_date(reg2.dt_pag,  'DD/MM/YYYY')     ||' </div>');
                     htp.p('</div>');
                     htp.p('<hr>');
                     htp.p('<div class="row" style="font-size: 18px">');
                        htp.p('<div class="col"><strong>RECEBEMOS DE:         </strong>'|| UPPER(reg2.nome)  ||'</div>');
                        htp.p('<div class="col"><strong>SITUAÇÃO DO TÍTULO:  </strong>'|| reg2.titrec_sit ||'</div>');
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
                        htp.p('<div class="col-sm"> Á VISTA  </div>');
                        htp.p('<div class="col-sm"> '|| to_char(reg2.vlr_ttl, 'fml999G999G990D00') ||'  </div>');
                        htp.p('<div class="col-sm"> '|| to_char(reg2.vlr,  'fml999G999G990D00') ||'  </div>');
                        htp.p('<div class="col-sm"> '|| reg2.obs                                   ||'  </div>');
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
   if en_fretes_id is not null then
         
      select sum(it.vlr * it.qtde) valor_total
        into vn_vlrttl
        from fretes     fr
           , item_frete it
       where fr.fretes_id = en_fretes_id
         and fr.fretes_id = it.fretes_id
         and it.fretes_id = en_fretes_id;
      
     begin 
        insert into tit_rec ( fretes_id
                            , vlr_ttl
                            , dt_incl
                            , sit
                            ) 
                     values ( en_fretes_id
                            , vn_vlrttl
                            , sysdate
                            , 0
                            );
         
        update fretes fr 
           set fr.sit = 1 
         where fr.fretes_id = en_fretes_id;
        
     exception 
     when others then 
        if sn_cd_erro is null then
           sn_cd_erro := 90000;
        end if;
        raise;
        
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
                     , pt.obs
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
               group by pt.obs, tr.dt_incl, tr.vlr_ttl, tr.titrec_id, ve.numero_venda, pe.nome, tr.sit, ve.tp_rec, ve.dt_venda, ve.dt_envio)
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
                     htp.p('<div class="col"><strong>DATA DA VENDA:      </strong>' ||to_date(reg.dt_venda,'DD/MM/YYYY')    ||' </div>');
                     htp.p('<div class="col"><strong>DATA DA ENTREGA:    </strong>' ||to_date(reg.dt_envio,  'DD/MM/YYYY')     ||' </div>');
                  htp.p('</div>');
                  htp.p('<hr>');
                  htp.p('<div class="row" style="font-size: 18px">');
                     htp.p('<div class="col"><strong>RECEBEMOS DE:         </strong>'|| UPPER(reg.nome)  ||'</div>');
                     htp.p('<div class="col"><strong>SITUAÇÃO DO TÍTULO:  </strong>'|| reg.titrec_sit ||'</div>');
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
                     htp.p('<div class="col-sm"> '|| to_char(reg.vlr_pag,  'fml999G999G990D00') ||'  </div>');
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
                ---RÉPLICA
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
                     htp.p('<div class="col"><strong>DATA DA VENDA:      </strong>' ||to_date(reg.dt_venda,'DD/MM/YYYY')    ||' </div>');
                     htp.p('<div class="col"><strong>DATA DA ENTREGA:    </strong>' ||to_date(reg.dt_envio,  'DD/MM/YYYY')     ||' </div>');
                  htp.p('</div>');
                  htp.p('<hr>');
                  htp.p('<div class="row" style="font-size: 18px">');
                     htp.p('<div class="col"><strong>RECEBEMOS DE:         </strong>'|| UPPER(reg.nome)  ||'</div>');
                     htp.p('<div class="col"><strong>SITUAÇÃO DO TÍTULO:  </strong>'|| reg.titrec_sit ||'</div>');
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
                     htp.p('<div class="col-sm"> '|| to_char(reg.vlr_pag,  'fml999G999G990D00') ||'  </div>');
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

procedure pkb_incvenda ( en_venda_id  in   venda.venda_id%type
                       , sv_sistema   out  varchar2
                       , sv_processo  out  varchar2  
                       , sv_msg_erro  out  varchar2  
                       , sn_cd_erro   out  number
                       ) IS 
                       
   vn_vlr_ttl  number(10,2);
BEGIN
   select sum(iv.vlr * iv.qtde) vlr_ttl
     into vn_vlr_ttl
     from venda       ve
        , item_venda  iv
    where ve.venda_id = iv.venda_id
      and ve.venda_id = en_venda_id;
      
   
   insert into tit_rec( venda_id
                      , vlr_ttl
                      , sit
                      , dt_incl
                      )
                values( en_venda_id 
                      , vn_vlr_ttl
                      , 0 --PENDENTE
                      , sysdate
                      );

EXCEPTION
   when others then 
      sv_processo := 'PK_TIT_TEC.PKB_INCVENDA';
      sv_sistema  := 'CA-FRUTAS';
      sv_msg_erro := sqlerrm;
      if sn_cd_erro is null then 
         sn_cd_erro := 99999;
      end if;

END pkb_incvenda;

END pk_tit_rec;
/
