CREATE OR REPLACE PACKAGE BODY pk_titpagvenc IS

procedure pkb_html_titpagvenc ( sv_sistema   out nocopy varchar2
                              , sv_processo  out nocopy varchar2
                              , sv_msg_erro  out nocopy varchar2
                              , sn_cd_erro   out nocopy number
                              ) is
     
     vn_totalrec       number;
     vn_contalinha     number;
     vn_qtdedias       number;
     vn_contadias      number;
     vd_dtvenc         date;
  --   dt_atual          date;
     vd_dtaviso        date;
     
/*     
     vv_nome         pessoa.nome%type;
     vd_dt_cad       parc_tit_rec.dt_cad%type;
     vn_vlr          parc_tit_rec.vlr%type;
     vn_titrec_id    tit_rec.titrec_id%type;
     vv_sit_titrec   varchar2(45);
     vd_dt_venc      parc_tit_rec.dt_venc%type;
*/     
     
BEGIN
   select count(*)
     into vn_contalinha
     from parc_tit_pag  pt 
        , tit_pag       tp
    where pt.titpag_id = tp.titpag_id
      and tp.sit       not in (2,4) --pago/cancelado
      and pt.dt_venc  <= sysdate
      and to_char(pt.dt_venc, 'YYYY') = to_char(sysdate, 'YYYY')
      and pt.vlr_pag is null;
   
   
   select ce.dias_alerta_venc_pag
     into vn_qtdedias
     from config_empr  ce
        , empr_clie    ec
    where ce.emprclie_id = ec.emprclie_id
      and ec.emprclie_id   = 1;
      
      
   select count(*) 
     into vn_contadias
     from parc_tit_pag pt
        , tit_pag      tp 
    where pt.titpag_id   = tp.titpag_id
      and tp.sit         not in (2,4) --pago ou cancelado 
      and to_char(sysdate, 'DD')  + vn_qtdedias = to_char(pt.dt_venc, 'DD')
      and to_char(sysdate, 'MM')                = to_char(pt.dt_venc, 'MM')
      and to_char(pt.dt_venc, 'YYYY')           = to_char(sysdate, 'YYYY')
      and pt.vlr_pag is null;   
   dbms_output.put_line('vn_ccontadias: '||vn_contadias);   
      
  
   vn_totalrec := 0;
   if vn_contalinha > 0 then
       
--inicia conteiner com contas vencidas
      htp.p('<div class="container p-3 my-3 border">');

      
--Inicia Card bg-warning        
         htp.p('<div class="card bg-warning text-black" style="width:100%">');

            htp.p('<div style="font-size: 18px; class="card-header">');
               htp.p('<br>');   
               htp.p('<div class="row">');
                  htp.p('<div class="col" align="center";> <span aria-hidden="true" class="fa fa-warning fa-2x fa-anim-horizontal-shake"></span></div>');
               htp.p('</div>');
               htp.p('<div class="row">');
                  htp.p('<div class="col" align="center";> <strong>   TÍTULOS A PAGAR ATRASADOS! </strong> </div>');
               htp.p('</div>');
            htp.p('</div>');  




            ---identificação dos itens / abre card-body   
            htp.p('<div style="font-size: 16px" class="card-body">');
               htp.p('<hr>');        
               htp.p('<div class="row p-4">');
                  htp.p('<div class="col-3"> <strong> TÍTULO               </strong>   </div>');
                  htp.p('<div class="col-3"> <strong> PRODUTOR             </strong>   </div>');
                  htp.p('<div class="col-2"> <strong> VENCIMENTO           </strong>   </div>');
                  htp.p('<div class="col-2"> <strong> VALOR                </strong>   </div>');
                  htp.p('<div class="col-2"> <strong> SITUAÇÃO             </strong>   </div>');
               htp.p('</div>');   
               htp.p('<hr>');
                  
            for reg1 in(select pt.dt_venc 
                             , pe.nome        
                             , pt.dt_cad
                             , pt.vlr  
                             , tp.titpag_id
                             , pk_coorp_padutil.fkg_dominio(en_dominio => 'TITREC.SIT', en_vlr => tp.sit) sit_titpag
                          from tit_pag        tp
                             , parc_tit_pag   pt 
                             , ped_compra     pc
                             , produtor_rural pr
                             , pessoa         pe 
                         where pt.dt_venc <= sysdate
                           and to_char(pt.dt_venc, 'YYYY') = to_char(sysdate, 'YYYY')
                           and tp.sit     not in ( 2, 4 ) --PAGO/CANCELADO
                           and pt.vlr_pag is null
                           and pt.titpag_id     =  tp.titpag_id
                           and tp.pedcompra_id  =  pc.pedcompra_id
                           and pr.prod_id       =  pc.prod_id
                           and pr.pessoa_id     =  pe.pessoa_id
                           order by pt.dt_venc DESC)
                           
           loop
              begin
                 vn_totalrec := vn_totalrec + reg1.vlr;
               
                 htp.p('<div style="font-size: 14px" class="row p-4">');
                    htp.p('<div class="col-3"> <strong> '||reg1.titpag_id                           ||' </strong>  </div>');
                    htp.p('<div class="col-3"> <strong> '||substr(reg1.nome,1,21)                   ||' </strong>  </div>');
                    htp.p('<div class="col-2"> <strong> '||to_char(reg1.dt_venc, 'DD/MM/YYYY')      ||' </strong>  </div>');
                    htp.p('<div class="col-2"> <strong> '||to_char(reg1.vlr, 'fml999G999G990D00')   ||' </strong>  </div>');
                    htp.p('<div class="col-2"> <strong> '||reg1.sit_titpag                          ||' </strong>  </div>');
                 htp.p('</div>');
                 
                 if reg1.dt_venc <= sysdate then --altera a o título para 'EM ATRASO'.
                    update tit_pag set sit = 3 where titpag_id = reg1.titpag_id;
                 end if;
                 
                 exception
                    when no_data_found then 
                  
                       sn_cd_erro  := 90100;
                       sv_msg_erro := 'Erro: '||sqlerrm;
                       raise;     
                  
                    when others then
                       
                       sn_cd_erro := 90200;
                       raise; 
                   
            end;                 
         end loop;    
   ---fecha card-body   
      htp.p('</div>'); 
        
      --linha total        
      
      htp.p('<div style="font-size: 14px;" class="card-footer">');
         htp.p('<div class="row">');
            htp.p('<div class="col l-direta"> <strong> Total:  '||to_char(vn_totalrec, 'fml999G999G990D00') ||' </strong> </div>');
         htp.p('</div>');
      htp.p('</div>');
  --htp.p('</div>');

--fecha conteiner                 
        htp.p('</div>');
   --fecha card
           htp.p('</div>');    
 
   else
--- CARD = TÍTULOS EM DIA
      htp.p('<div class="container p-3 my-3 border">');        
         htp.p('<div style="font-size: 18px;" class="card bg-success text-white" >');
            htp.p('<div class="row">');
               htp.p('<div class="col" align="center";> <span aria-hidden="true" class="fa fa-clipboard-check fa-2x">   </span>     <strong>    Títulos a pagar em dia!  </strong> </div>');
            htp.p('</div>');
         htp.p('</div>');
      htp.p('</div>');   
      htp.p('<br>');   
         
   end if;
        
   if vn_contadias is not null then       
          
      for reg2 in ( select pt.dt_venc
                         , pe.nome
                         , tr.titpag_id
                         , pt.vlr
                      from parc_tit_pag   pt
                         , tit_pag        tr
                         , ped_compra     pc
                         , produtor_rural pr 
                         , pessoa         pe
                     where pt.titpag_id     = tr.titpag_id 
                       and tr.pedcompra_id  = pc.pedcompra_id
                       and pc.prod_id       = pr.prod_id
                       and pr.pessoa_id     = pe.pessoa_id
                       and pt.vlr_pag is null
                       and tr.sit           not in ( 2, 4 ) --PAGO/CANCELADO
                       and to_char(sysdate, 'DD')      + vn_qtdedias = to_char(pt.dt_venc, 'DD')
                       and to_char(sysdate, 'MM')      = to_char(pt.dt_venc, 'MM')
                       and to_char(pt.dt_venc, 'YYYY') = to_char(sysdate, 'YYYY')
                       order by pt.dt_venc DESC) 
            
        loop
           begin
              vd_dtvenc       := to_date(reg2.dt_venc, 'DD/MM/YYYY');
              vd_dtaviso      := vd_dtvenc - vn_qtdedias;  
                    
       --      dbms_output.put_line(vd_dtvenc||' / data venc');
       --       dbms_output.put_line(vd_dtaviso||' / data para o aviso');

              if vd_dtaviso is not null then 
                 htp.p('<div class="container p-3 my-3 border" <span style="font-size: 18px;">');
                    htp.p('<div class="card bg-warning text-black">');
                    htp.p('<br>');
                       htp.p('<div class="row" align="center";>');
                          htp.p('<div class="col"><span aria-hidden="true" class="fa fa-exclamation fa-2x">   </span> <strong> TÍTULOS A PAGAR PRÓXIMOS DO VENCIMENTO </strong> <span aria-hidden="true" class="fa fa-exclamation fa-2x"> </div>');   
                       htp.p('</div>');
                    htp.p('<br>');  
                    htp.p('<hr>');
                       htp.p('<div class="row" align="center";>');
                          htp.p('<div class="col "> <strong>  Título                                  </strong> </div>');
                      --    htp.p('<div class="col "> <strong>  Produtor                                </strong> </div>');
                          htp.p('<div class="col "> <strong>  Data Vencimento                         </strong> </div>');
                          htp.p('<div class="col "> <strong>  Valor                                   </strong> </div>');
                       htp.p('</div>');
                    htp.p('<hr>');
                       htp.p('<div class="row"  align="center";>');
                          htp.p('<div class="col"> ' ||reg2.titpag_id                         ||'</div>');
                        --  htp.p('<div class="col"> ' ||reg2.nome                              ||'</div>');
                          htp.p('<div class="col"> ' ||reg2.dt_venc                            ||'</div>');
                          htp.p('<div class="col"> ' ||to_char(reg2.vlr, 'fml999G999G990D00') ||'</div>');
                       htp.p('</div>');   
                    htp.p('</div>');      
                 htp.p('</div>');
                           
                 end if; 
                  
           end;
        end loop;
                         
   end if;
   
EXCEPTION
   
   when no_data_found then
      
      sv_sistema     := 'CA-FRUTAS'; 
      sv_processo    := 'PK_TITPAGVENC.PKB_HTML_TITPAGVENC';
      sv_msg_erro    := 'Nenhum valor encontrado: '||sqlerrm;
      if sn_cd_erro is null then     
         sn_cd_erro  := 20000;
      end if;
      
   
   
   when others then 
    
      sv_sistema     := 'CA-FRUTAS'; 
      sv_processo    := 'PK_TITPAGVENC.PKB_HTML_TITPAGVENC';
      sv_msg_erro    := 'Erro desconhecido: '||sqlerrm;
      if sn_cd_erro is null then     
         sn_cd_erro  := 99999;
      end if;
      
end pkb_html_titpagvenc;


END pk_titpagvenc;
/
