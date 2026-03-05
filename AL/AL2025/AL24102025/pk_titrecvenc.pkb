create or replace package body pk_titrecvenc is

procedure pkb_html_titrecvenc ( sv_sistema   out nocopy varchar2
                              , sv_processo  out nocopy varchar2
                              , sv_msg_erro  out nocopy varchar2
                              , sn_cd_erro   out nocopy number
                              ) is
     
     vn_totalrec       number;
     vn_contalinha     number;
     vn_qtdedias       number;
     vn_contadias      number;
     vd_dtvenc         date;
     vd_dtaviso        date;
     
     ve_erro_pk        exception;
BEGIN
   begin
      select count(*)
        into vn_contalinha
        from parc_tit_rec  pt 
       where pt.dt_venc  <= sysdate
         and to_char(pt.dt_venc, 'YYYY') = to_char(sysdate, 'YYYY')
         and pt.vlr_pg is null;
   
   exception
      when no_data_found then 
         if sn_cd_erro is null then 
            sn_cd_erro := 1;
         end if;   
         raise no_data_found;
         
      when others then 
         if sn_cd_erro is null then 
            sn_cd_erro := 90000;
         end if;
         raise;
   end;
   
   begin
      select ce.dias_alerta_venc_rec
        into vn_qtdedias
        from config_empr  ce
           , empr_clie    ec
       where ce.emprclie_id = ec.emprclie_id
         and ec.emprclie_id   = 1;
   
   exception
      when no_data_found then 
         if sn_cd_erro is null then 
            sn_cd_erro := 2;
         end if;   
         raise no_data_found;
         
      when others then 
         if sn_cd_erro is null then 
            sn_cd_erro := 90010;
         end if;
         raise;
   end;
   
   begin
      select count(*) 
        into vn_contadias
        from parc_tit_rec pt
       where to_char(sysdate, 'DD')  + vn_qtdedias = to_char(pt.dt_venc, 'DD')
         and to_char(sysdate, 'MM')                = to_char(pt.dt_venc, 'MM')
         and to_char(pt.dt_venc, 'YYYY')           = to_char(sysdate, 'YYYY')
         and pt.vlr_pg is null;   
   
   exception
      when no_data_found then 
         if sn_cd_erro is null then 
            sn_cd_erro := 3;
         end if;   
         raise no_data_found;
         
      when others then 
         if sn_cd_erro is null then 
            sn_cd_erro := 90020;
         end if;
         raise;
   
   end;
   
   vn_totalrec := 0;

   if vn_contalinha > 0 then
       
      --inicia conteiner com contas vencidas
      htp.p('<div class="container-fluid">');

         --Inicia Card bg-warning        
         htp.p('<div class="card bg-warning text-black" style="width:100%">');
         
            htp.p('<div style="font-size: 18px;" class="card-header">'); --abre card-header
         
               htp.p('<br>');   
               
               htp.p('<div class="row">');
                  htp.p('<div class="col-sm" style="text-align: center;"> <span aria-hidden="true" class="fa fa-warning fa-2x fa-anim-horizontal-shake"></span></div>');
               htp.p('</div>');
               htp.p('<div class="row">');
                  htp.p('<div class="col-sm" style="text-align: center;"> <strong>   TÍTULOS A RECEBER ATRASADOS! </strong> </div>');
               htp.p('</div>');
               htp.p('<br></br>');
               htp.p('<div class="row">');  
                  htp.p('<div class="col-sm"> <strong> TÍTULO     </strong>   </div>');
                  htp.p('<div class="col-sm"> <strong> CLIENTE    </strong>   </div>');
                  htp.p('<div class="col-sm"> <strong> VENCIMENTO </strong>   </div>');
                  htp.p('<div class="col-sm"> <strong> VALOR      </strong>   </div>');
                  htp.p('<div class="col-sm"> <strong> SITUAÇÃO   </strong>   </div>');
               htp.p('</div>');
                  
            htp.p('</div>'); --fecha card-header      
            
            htp.p('<div style="font-size: 16px" class="card-body">'); --abre card-body        
            
            for reg1 in(select pt.dt_venc 
                             , pe.nome        
                             , pt.dt_cad
                             , pt.vlr  
                             , tr.titrec_id
                             , pk_coorp_padutil.fkg_dominio(en_dominio => 'TITREC.SIT', en_vlr => tr.sit) sit_titrec
                          from tit_rec        tr
                             , parc_tit_rec   pt 
                             , venda          ve
                             , clie           cl
                             , pessoa         pe 
                         where pt.dt_venc <= sysdate
                           and to_char(pt.dt_venc, 'YYYY') =  to_char(sysdate, 'YYYY')
                           and tr.sit                 not in (2, 4)  --diferente de pago e cancelado
                           and pt.vlr_pg                      is null
                           and pt.titrec_id                =  tr.titrec_id
                           and tr.venda_id                 =  ve.venda_id
                           and ve.clie_id                  =  cl.clie_id
                           and cl.pessoa_id                =  pe.pessoa_id
                           order by pt.dt_venc DESC)
                           
            loop
               begin
                  vn_totalrec := vn_totalrec + reg1.vlr;
                
                  htp.p('<div style="font-size: 14px" class="row">');
                     htp.p('<div class="col-sm"> <strong> '||reg1.titrec_id                           ||' </strong>  </div>');
                     htp.p('<div class="col-sm"> <strong> '||upper(substr(reg1.nome,1,21))            ||' </strong>  </div>');
                     htp.p('<div class="col-sm"> <strong> '||to_char(reg1.dt_venc, 'DD/MM/YYYY')      ||' </strong>  </div>');
                     htp.p('<div class="col-sm"> <strong> '||to_char(reg1.vlr, 'fml999G999G990D00')   ||' </strong>  </div>');
                     htp.p('<div class="col-sm"> <strong> '||reg1.sit_titrec                          ||' </strong>  </div>');
                  htp.p('</div>');
                 
                  if reg1.dt_venc <= sysdate then 
                     --altera a o título para 'EM ATRASO'.
                     pk_tit_rec.pkb_alt_sit( en_titrec_id => reg1.titrec_id
                                           , en_sit       => 3 -- EM ATRASO
                                           , sv_sistema   => sv_sistema
                                           , sv_processo  => sv_processo
                                           , sv_msg_erro  => sv_msg_erro
                                           , sn_cd_erro   => sn_cd_erro
                                           );
                    
                     if sn_cd_erro is not null then 
                        raise ve_erro_pk;
                     end if;
                      
                  end if;
                 
               exception
                  when ve_erro_pk then 
                     raise ve_erro_pk;
                              
                  when others then
                     sn_cd_erro := 90100;
                     raise; 
                         
               end;                 
            end loop;    
            
            htp.p('</div>'); --fecha card-body 
        
            --linha total        
            htp.p('<div style="font-size: 14px;" class="card-footer">'); --abre card-footer
               
               htp.p('<div class="row">');
                  htp.p('<div class="col l-direta"> <strong> Total:  '||to_char(vn_totalrec, 'fml999G999G990D00') ||' </strong> </div>');
               htp.p('</div>');
            
            htp.p('</div>'); --fecha card-footer
      
         htp.p('</div>'); --fecha card
     
      htp.p('</div>'); --fecha container
       
   else 
      --- CARD = TÍTULOS EM DIA
      htp.p('<div class="container">');-- abre container        
        
         htp.p('<div style="font-size: 18px;" class="card bg-success text-white" >'); --abre card
         
            htp.p('<div class="card-body">');--abre card-boody
               
               htp.p('<div class="row">');
                  htp.p('<div class="col-sm" style="text-align: center;"> <span aria-hidden="true" class="fa fa-clipboard-check fa-2x">   </span>     <strong>    Títulos a receber em dia!  </strong> </div>');
               htp.p('</div>');
               
            htp.p('</div>'); --fecha card-body

         htp.p('</div>'); -- fecha card
         
      htp.p('</div>'); -- fecha container
      
   end if;      
              
--inicia calculo para aviso de conta a vencer.  
   if vn_contadias is not null then 
   
      for reg2 in ( select pt.dt_venc
                         , pe.nome
                         , tr.titrec_id
                         , pt.vlr
                      from parc_tit_rec pt
                         , tit_rec      tr
                         , venda        ve
                         , clie         cl 
                         , pessoa       pe
                     where pt.titrec_id = tr.titrec_id 
                       and tr.venda_id  = ve.venda_id
                       and ve.clie_id   = cl.clie_id
                       and cl.pessoa_id = pe.pessoa_id
                       and pt.vlr_pg is null
                       and tr.sit                 not in (2, 4)  --diferente de pago e cancelado
                       and to_char(sysdate, 'DD')      + vn_qtdedias = to_char(pt.dt_venc, 'DD')
                       and to_char(sysdate, 'MM')      = to_char(pt.dt_venc, 'MM')
                       and to_char(pt.dt_venc, 'YYYY') = to_char(sysdate, 'YYYY')
                       order by pt.dt_venc DESC)
                      
      loop
         begin 
            vd_dtvenc       := to_date(reg2.dt_venc, 'DD/MM/YYYY');  
            vd_dtaviso      := vd_dtvenc - vn_qtdedias;  
             
            if vd_dtaviso is not null then  

               htp.p('<div class="container border" style="font-size: 18px;">'); --abre container
               
                  htp.p('<div class="card bg-warning text-black">'); --abre card
                  
                     htp.p('<div class="card-header">'); -- abre card-header
                     
                        htp.p('<div class="row" style="text-align: center;">');
                           htp.p('<div class="col-sm"><span aria-hidden="true" class="fa fa-exclamation fa-2x">   </span> <strong> TÍTULOS A RECEBER PRÓXIMOS DO VENCIMENTO </strong> <span aria-hidden="true" class="fa fa-exclamation fa-2x"> </div>');   
                        htp.p('</div>');
                        htp.p('<br>');  
                        htp.p('<div class="row" style="text-align: center;">');
                           htp.p('<div class="col-sm"> <strong>  Título                                   </strong> </div>');
                           htp.p('<div class="col-sm"> <strong>  Data Vencimento                          </strong> </div>');
                           htp.p('<div class="col-sm"> <strong>  Valor                                    </strong> </div>');
                        htp.p('</div>');
                     
                     htp.p('</div>'); --fecha card-header
                     
                     htp.p('<div class="card-body">'); --abre card-body
                     
                        htp.p('<div class="row" style="text-align: center;">');
                           htp.p('<div class="col-sm"> ' ||reg2.titrec_id                         ||'</div>');
                           htp.p('<div class="col-sm"> ' ||reg2.dt_venc                            ||'</div>');
                           htp.p('<div class="col-sm"> ' ||to_char(reg2.vlr, 'fml999G999G990D00') ||'</div>');
                        htp.p('</div>');
                     
                     htp.p('</div>'); --fecha card-body
                        
                  htp.p('</div>'); --fecha card      
               
               htp.p('</div>'); --fecha container
            
            end if;
         
         exception
            when others then 
               if sn_cd_erro is null then 
                  sn_cd_erro := 90200;
               end if;
               raise;
                
         end;
      end loop;
   end if;
                   
EXCEPTION
   when ve_erro_pk then 
      null;
      
   when no_data_found then
      sv_sistema     := 'CA-FRUTAS'; 
      sv_processo    := 'PK_TITRECVENC.PKB_HTML_TITECVENC';
      sv_msg_erro    := 'Nenhum valor encontrado: '||sqlerrm;
      if sn_cd_erro is null then     
         sn_cd_erro  := 20000;
      end if; 
   
   when others then 
      sv_sistema     := 'CA-FRUTAS'; 
      sv_processo    := 'PK_TITRECVENC.PKB_HTML_TITECVENC';
      sv_msg_erro    := 'Erro desconhecido: '||sqlerrm;
      if sn_cd_erro is null then     
         sn_cd_erro  := 99999;
      end if;
      
end pkb_html_titrecvenc;


end pk_titrecvenc;
/
