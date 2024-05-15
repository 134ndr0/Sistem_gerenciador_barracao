CREATE OR REPLACE PACKAGE BODY pk_frete IS

procedure pkb_printfrete( en_fretes_id  in         fretes.fretes_id%type
                        , sv_sistema    out nocopy varchar2
                        , sv_processo   out nocopy varchar2
                        , sv_msg_erro   out nocopy varchar2
                        , sn_cd_erro    out nocopy number
                        ) is
                        
   vn_contalinha number(10);
   vn_valortotal number(10,2);
   
   vv_nomeclie   varchar(200);
   vv_boxclie    varchar(200);
 --  vv_prinome    varchar(200);
   
   vn_fretes_id  fretes.fretes_id%type;
    
   vd_dtatual    date;

BEGIN
   
   select to_date(sysdate, 'DD/MM/YYYY') dt_atual
     into vd_dtatual
     from dual;
   
   select count(*)            ---contador de linhas.
     into vn_contalinha
     from fretes fr   
    where fr.fretes_id = en_fretes_id;
 
   select sum(it.vlr  * it.qtde) valor_total --- seleciona o valor total do frete.
     into vn_valortotal
     from item_frete  it
        , fretes      fr
   where it.fretes_id  = en_fretes_id
     and it.fretes_id  = fr.fretes_id;
   
   select pe.nome   nome_clie  --seleciona o nome do cliente e o box na table endereco + tp_endereco
        , en.descr  box_clie
     into vv_nomeclie
        , vv_boxclie
     from fretes      fr 
        , pessoa      pe
        , clie        cl
        , endereco    en
        , tp_endereco tp
    where fr.fretes_id  = en_fretes_id
      and fr.clie_id    = cl.clie_id
      and cl.pessoa_id  = pe.pessoa_id
      and en.pessoa_id  = pe.pessoa_id
      and en.tpender_id = tp.tpender_id
      and tp.descr      = 'Box';
     
   if vn_contalinha > 0 then 
---card info frete
      htp.p('<div class="container-fluid border border-dark bg-light">');
         htp.p('<br>');
         htp.p('<div class="row">');
            htp.p('<div class="col"> <strong> <h2> <strong> Nº FRETE: '||en_fretes_id||'</strong> </h2> </strong> </div>');
            htp.p('<div class="col-2"> <strong> <h2> <strong> '||vd_dtatual||' </strong> </h2> </strong> </div>');
         htp.p('</div>');
         htp.p('<div class="row" align="center">');
            htp.p('<div class="col"> <h1> <strong> BETO FERREIRA / AGUAI-SP </strong></h1> <span class=" fa fa-truck fa-2x"></span> </div>');
         htp.p('</div>');
 --        htp.p('<hr>');
         htp.p('<br>');
         htp.p('<div class="row" align="center">');
            htp.p('<div class="col"> <strong> <h2> VIVO (11)973545855 / CLARO (19)992383730 </h2> </strong> </div>');
         htp.p('</div>');
         htp.p('<br>');
         htp.p('<div class="container-fluid border-top border-dark">');
            htp.p('<br>');
            htp.p('<div class="row">');
                  htp.p('<div class="col">  <strong> <h2> PARA: </strong>'||UPPER(vv_nomeclie)||' </h2>  </div>');
                  htp.p('<div class="col">  <strong> <h2> BOX: </strong> '||vv_boxclie ||' </h2>  </div>');
            htp.p('</div>');
         htp.p('</div>');   
            htp.p('<br>');
      --      htp.p('<hr>');
            htp.p('<br>');     
            htp.p('<div class="container-fluid border-top border-dark">');
            htp.p('<br>');
               htp.p('<div class="row text-center bg-light font-weight-bold">'); --info itens
                  htp.p('<div class="col"><h2><strong>DATA INCL</strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>QUANT.</strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>EMBALAGEM</strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>PRODUTOR</strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>VALOR</strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>ENVIO</strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>TOTAL</strong></h2></div>');
               htp.p('</div>');
               htp.p('<hr>');
       --      htp.p('</div>');
           
         for reg in (select fr.fretes_id
                    , fr.dt_incl
                    , fr.dt_entrega
                    , fr.obs
                    , pe_prod.nome   prod_nome
                    , it.qtde     
                    , it.vlr
                    , it.dt_envio      
                    , emb.tp         embalagem
                 from fretes         fr
                    , pessoa         pe_prod
                    , pessoa         pe_clie  
                    , produtor_rural pr
                    , clie           cl
                    , endereco       en 
                    , tp_endereco    tp
                    , item_frete     it
                    , embala         emb
                where it.prod_id    = pr.prod_id
                  and fr.clie_id    = cl.clie_id
                  and fr.ender_id   = en.ender_id
                  and en.tpender_id = tp.tpender_id
                  and en.pessoa_id  = pe_clie.pessoa_id
                  and tp.descr      = 'Box'
                  and pr.pessoa_id  = pe_prod.pessoa_id
                  and cl.pessoa_id  = pe_clie.pessoa_id
                  and emb.embala_id = it.embala_id
                  and it.fretes_id  = fr.fretes_id
                  and it.fretes_id  = en_fretes_id
                  and fr.fretes_id  = en_fretes_id)
                  
         loop
            begin
         --         vv_prinome := substr(reg.prod_nome, 1, instr( reg.prod_nome, ' ') -1);
      --          htp.p('<div class="container-fluid">');
                  
                  htp.p('<div align="center"class="row align-center bg-light">');
                     htp.p('<div class="col"><h3>' || to_char(reg.dt_incl, 'DD/MM/YYYY') || '</h3></div>');
                     htp.p('<div class="col"><h3>' || reg.qtde || '</h3></div>');
                     htp.p('<div class="col"><h3>' || reg.embalagem || '</h3></div>');
                     htp.p('<div class="col"><h3>' || UPPER(reg.prod_nome) || '</h3></div>');
                     htp.p('<div class="col"><h3>' || to_char(reg.vlr, 'fml999G999G990D00') || '</h3></div>');
                     htp.p('<div class="col"><h3>' || to_date(reg.dt_envio, 'DD/MM/YYYY') ||    '</h3></div>');
                     htp.p('<div class="col"><h3>' || to_char(reg.vlr * reg.qtde, 'fml999G999G990D00') || '</h3></div>');
                  htp.p('</div>');
                  htp.p('<hr>');
           --     htp.p('</div>'); -- fecha container info itens

               
            exception 
            when no_data_found then 
               if sn_cd_erro is null then
                  sn_cd_erro := 1;
               end if;   
               raise;
                  
            when others then 
               if sn_cd_erro is null then
                  sn_cd_erro := 90000;
               end if;
               raise;
               
            end;
         end loop; 
         
         htp.p('<div class="container p-3 w-100"; >');
            htp.p('<br></br>');
            htp.p('<div class="row text-center">');
               htp.p('<div class="col-3 border-bottom border-dark"><h2><strong>TOTAL A RECEBER:</strong></h2></div>');
               htp.p('<div class="col-3,5 border-bottom border-dark"><h2><strong>'||to_char( vn_valortotal, 'fml999G999G990D00') ||'</strong></h2></div>');
               htp.p('<div class="col"><h3><strong>ASSINATURA:________________________________________</strong></h3></div>');
            htp.p('</div>');
         htp.p('</div>'); --fecha container da página
         htp.p('</div>');
         htp.p('</div>');
         
         
         
     ---RÉPLICA DO CÓDIGO P/ SEGUNDA VIA
     
      htp.p('<br></br>');        
      htp.p('<div class="container-fluid border border-dark bg-light">');
         htp.p('<br>');
         htp.p('<div class="row">');
            htp.p('<div class="col"> <strong> <h2> <strong> Nº FRETE: '||vn_fretes_id||'</strong> </h2> </strong> </div>');
            htp.p('<div class="col-2"> <strong> <h2> <strong> '||vd_dtatual||' </strong> </h2> </strong> </div>');
         htp.p('</div>');
         htp.p('<div class="row" align="center">');
            htp.p('<div class="col"> <h1> <strong> BETO FERREIRA / AGUAI-SP </strong></h1> <span class=" fa fa-truck fa-2x"></span> </div>');
         htp.p('</div>');
    --     htp.p('<hr>');
         htp.p('<br>');
         htp.p('<div class="row" align="center">');
            htp.p('<div class="col"> <strong> <h2> VIVO (11)973545855 / CLARO (19)992383730 </h2> </strong> </div>');
         htp.p('</div>');
         htp.p('<br>');
         htp.p('<div class="container-fluid border-top border-dark">');
            htp.p('<br>');
            htp.p('<div class="row">');
                  htp.p('<div class="col">  <strong> <h2> PARA: </strong>'||UPPER(vv_nomeclie)||' </h2>  </div>');
                  htp.p('<div class="col">  <strong> <h2> BOX: </strong> '||vv_boxclie ||' </h2>  </div>');
            htp.p('</div>');
         htp.p('</div>');   
         htp.p('<br>');
      --      htp.p('<hr>');
         htp.p('<br>');     
         htp.p('<div class="container-fluid border-top border-dark">'); --container info itens
            htp.p('<br>');
            htp.p('<div class="row text-center bg-light font-weight-bold">'); -- linha info itens
               htp.p('<div class="col"><h2><strong>DATA INCL</strong></h2></div>');
               htp.p('<div class="col"><h2><strong>QUANT.</strong></h2></div>');
               htp.p('<div class="col"><h2><strong>EMBALAGEM</strong></h2></div>');
               htp.p('<div class="col"><h2><strong>PRODUTOR</strong></h2></div>');
               htp.p('<div class="col"><h2><strong>VALOR</strong></h2></div>');
               htp.p('<div class="col"><h2><strong>ENVIO</strong></h2></div>');
               htp.p('<div class="col"><h2><strong>TOTAL</strong></h2></div>');
            htp.p('</div>');
            htp.p('<hr>');
    --      htp.p('</div>');
 
         for reg2 in (select fr.fretes_id
                    , fr.dt_incl
                    , fr.dt_entrega
                    , fr.obs
                    , pe_prod.nome   prod_nome
                    , it.qtde     
                    , it.vlr      
                    , it.dt_envio
                    , emb.tp         embalagem
                 from fretes         fr
                    , pessoa         pe_prod
                    , pessoa         pe_clie  
                    , produtor_rural pr
                    , clie           cl
                    , endereco       en 
                    , tp_endereco    tp
                    , item_frete     it
                    , embala         emb
                where it.prod_id    = pr.prod_id
                  and fr.clie_id    = cl.clie_id
                  and fr.ender_id   = en.ender_id
                  and en.tpender_id = tp.tpender_id
                  and en.pessoa_id  = pe_clie.pessoa_id
                  and tp.descr      = 'Box'
                  and pr.pessoa_id  = pe_prod.pessoa_id
                  and cl.pessoa_id  = pe_clie.pessoa_id
                  and emb.embala_id = it.embala_id
                  and it.fretes_id  = fr.fretes_id
                  and it.fretes_id  = en_fretes_id
                  and fr.fretes_id  = en_fretes_id)
                  
         loop
            begin
         --         vv_prinome := substr(reg.prod_nome, 1, instr( reg.prod_nome, ' ') -1);
      --          htp.p('<div class="container-fluid">');
                  
                  htp.p('<div align="center"class="row align-center bg-light">');
                     htp.p('<div class="col"><h3>' || to_char(reg2.dt_incl, 'DD/MM/YYYY') || '</h3></div>');
                     htp.p('<div class="col"><h3>' || reg2.qtde || '</h3></div>');
                     htp.p('<div class="col"><h3>' || reg2.embalagem || '</h3></div>');
                     htp.p('<div class="col"><h3>' || UPPER(reg2.prod_nome) || '</h3></div>');
                     htp.p('<div class="col"><h3>' || to_char(reg2.vlr, 'fml999G999G990D00') || '</h3></div>');
                     htp.p('<div class="col"><h3>' || to_date(reg2.dt_envio, 'DD/MM/YYYY') ||    '</h3></div>');
                     htp.p('<div class="col"><h3>' || to_char(reg2.vlr * reg2.qtde, 'fml999G999G990D00') || '</h3></div>');
                  htp.p('</div>');
                  htp.p('<hr>');
              
               
            exception 
               when no_data_found then 
                  if sn_cd_erro is null then
                     sn_cd_erro := 2;
                  end if;
                  raise; 
            
               when others then 
                  if sn_cd_erro is null then
                     sn_cd_erro := 90100;
                  end if;
                  raise;
                  
            end;
         end loop; 
         
         htp.p('<div class="container p-3 w-100"; >');
            htp.p('<br></br>');
            htp.p('<div class="row text-center">');
               htp.p('<div class="col-3 border-bottom border-dark"><h2><strong>TOTAL A RECEBER:</strong></h2></div>');
               htp.p('<div class="col-3,5 border-bottom border-dark"><h2><strong>'||to_char( vn_valortotal, 'fml999G999G990D00') ||'</strong></h2></div>');
               htp.p('<div class="col"><h3><strong>ASSINATURA:________________________________________</strong></h3></div>');
            htp.p('</div>');
         htp.p('</div>');
         
         htp.p('</div>'); --fecha container da página      
         htp.p('</div>');
         htp.p('</div>');
         
   end if;                
                   
EXCEPTION
   when no_data_found then 
      sv_sistema     := 'CA-FRUTAS';
      sv_processo    := 'PK_FRETE.PKB_PRINTFRETE';
      sv_msg_erro    := 'Nenhum frete encontrado';
      if sn_cd_erro is null then
         sn_cd_erro  := 20000;
      end if;
      
   when others then
      sv_sistema     := 'CA-FRUTAS';
      sv_processo    := 'PK_FRETE.PKB_PRINTFRETE';
      sv_msg_erro    := sqlerrm;
      if sn_cd_erro is null then
         sn_cd_erro  := 99999;
      end if;
   
   
                         
                   
end pkb_printfrete;


procedure pkb_html_analfretes ( en_dt_inic              date
                              , en_dt_fim               date
                              , en_clie_id              clie.clie_id%type
                              , sv_sistema   out nocopy varchar2
                              , sv_processo  out nocopy varchar2
                              , sv_msg_erro  out nocopy varchar2
                              , sn_cd_erro   out nocopy number
                              ) is
                              
   vn_qtdefretes         number(10);
   vn_vlr_vist_tit_rec   number(10,2);
   
   vv_nome_clie          pessoa.nome%type;
                              
BEGIN
   if en_dt_inic is null then
      
         htp.p('<br>');
         htp.p('<div class="container border bg-light p-3">');
            htp.p('<div class="row">');
               htp.p('<div class="col"> Selecione um período de datas desejado, para consulta.</div>');
            htp.p('</div>');
         htp.p('</div>');
         
   elsif en_clie_id is null then  ---se o filtro não for pelo cliente
      begin
         select count(fr.fretes_id) fretes
              , sum(vtr.vlr)
           into vn_qtdefretes
              , vn_vlr_vist_tit_rec
           from fretes        fr
              , tit_rec       tr
              , vist_tit_rec  vtr
          where fr.fretes_id = tr.fretes_id
            and tr.titrec_id = vtr.titrec_id
            and fr.sit       = 1 --frete concluído
            and tr.sit       = 2 -- título pago
            and fr.dt_incl between en_dt_inic and en_dt_fim;
            
      exception
         when others then 
            if sn_cd_erro is null then
               sn_cd_erro := 90000;
            end if;
            raise;
          
      end;   
      if vn_qtdefretes = 0 or null then --se o select estiver vazio
       
         htp.p('<br>');
         htp.p('<div class="container border bg-light p-3">');
            htp.p('<div class="row">');
               htp.p('<div class="col"> Nenhum frete realizado neste período!</div>');
            htp.p('</div>');
         htp.p('</div>');
        
      else
     
         htp.p('<br>');
         htp.p('<div class="container border bg-light p-3">');
            htp.p('<div class="row text-center">');
               htp.p('<div class="col"> <h3> <strong> Quantidade de fretes neste período. </strong> </h3> </div>');
               htp.p('<div class="col"> <h3> <strong> Quantidade de lucro nos fretes deste período.  </strong> </h3> </div>');
            htp.p('</div>');
            htp.p('<div class="row border text-center">');
               htp.p('<div class="col"><span class="cor-texto1"><strong> <h3> '||vn_qtdefretes||' </h3> </strong></span></div>');
               htp.p('<div class="col"><span class="cor-texto1"><strong> <h3> '||to_char(vn_vlr_vist_tit_rec, 'fml999G999G990D00')||' </h3> </strong></span></div>');
            htp.p('</div>');
         htp.p('</div>');  
        
     end if;
     
   elsif en_clie_id is not null then ---se a consulta for pelo cliente.
      begin
         select count(fr.fretes_id) qtde_fretes
              , sum(vtr.vlr)    valor_pago
              , pe.nome 
           into vn_qtdefretes
              , vn_vlr_vist_tit_rec
              , vv_nome_clie                  
           from fretes           fr
              , tit_rec          tr
              , vist_tit_rec     vtr
              , clie             cl
              , pessoa           pe 
          where fr.fretes_id  = tr.fretes_id
            and tr.titrec_id  = vtr.titrec_id 
            and fr.clie_id    = cl.clie_id
            and cl.clie_id    = en_clie_id
            and cl.pessoa_id  = pe.pessoa_id
            and fr.sit        = 1  -- frete concluído
            and tr.sit        = 2  -- título pago
            and fr.dt_incl between en_dt_inic and en_dt_fim
            group by pe.nome; --título pago
            
      exception
         when others then
            if sn_cd_erro is null then
               sn_cd_erro := 90100;
            end if;
            raise;
      end; 
         if vn_qtdefretes is null then
            
            htp.p('<br>');
            htp.p('<div class="container border bg-light p-3">');
               htp.p('<div class="row">');
                  htp.p('<div class="col"> Nenhum frete realizado para este cliente, neste período!</div>');
               htp.p('</div>');
            htp.p('</div>');
         
         
         else   
       
            htp.p('<br>');
            htp.p('<div class="container border bg-light p-3">');
               htp.p('<div class="row text-center">');
                  htp.p('<div class="col"> <h3> <strong> Quantidade de fretes neste período  </strong> </h3> </div>');
                  htp.p('<div class="col"> <h3> <strong> Lucro (Títulos pagos)               </strong> </h3> </div>');
                  htp.p('<div class="col"> <h3> <strong> Cliente                             </strong> </h3> </div>');
               htp.p('</div>');
               htp.p('<div class="row border text-center">');
                  htp.p('<div class="col"><span class="cor-texto1"><strong> <h3> '||vn_qtdefretes||' </h3> </strong></span></div>');
                  htp.p('<div class="col"><span class="cor-texto1"><strong> <h3> '||to_char(vn_vlr_vist_tit_rec, 'fml999G999G990D00')||' </h3> </strong></span></div>');
                  htp.p('<div class="col"><span class="cor-texto1"><strong> <h3> '||UPPER(vv_nome_clie)||' </h3> </strong></span></div>');
               htp.p('</div>');
            htp.p('</div>');
         end if;           
   end if;   
EXCEPTION 
   when others then 
      sv_processo := 'PK_FRETE.PKB_HTML_ANALFRETES';
      sv_sistema  := 'CA-FRUTAS';
      sv_msg_erro := sqlerrm;
      if sn_cd_erro is null then 
         sn_cd_erro := 99999;
      end if;

END pkb_html_analfretes;

procedure pkb_canc( en_fretes_id  in         fretes.fretes_id%type
                  , sv_sistema    out nocopy varchar2
                  , sv_processo   out nocopy varchar2
                  , sv_msg_erro   out nocopy varchar2
                  , sn_cd_erro    out nocopy number
                  ) is

   ve_erro_local  exception;
                  
BEGIN
   for reg in (select tr.titrec_id
                    , ptr.parctitrec_id
                    , vtr.visttitrec_id
                 from tit_rec       tr
                    , parc_tit_rec  ptr 
                    , vist_tit_rec  vtr
                where tr.fretes_id = en_fretes_id
                  and tr.titrec_id = ptr.titrec_id (+)
                  and tr.titrec_id = vtr.titrec_id (+)
                  and ptr.vlr_pg is null)
             
   loop
      begin
         if reg.visttitrec_id is not null then
         
            if sn_cd_erro is null then
               sn_cd_erro  := 1;
               sv_msg_erro := 'Erro ao excluir frete. Este frete contém um título que já está pago ou pago parcial. Título Nº'||reg.titrec_id||'. Verifique!';
            end if;
            raise ve_erro_local;
         
         elsif reg.parctitrec_id is not null then
         
            if sn_cd_erro is null then
               sn_cd_erro  := 2;
               sv_msg_erro := 'Erro ao excluir frete. Este frete contém um título que já está pago ou pago parcial. Título Nº'||reg.titrec_id||'. Verifique!';
            end if;
            raise ve_erro_local;
                
         else
            begin
               update fretes fr 
                  set fr.sit = 2 -- cancela frete
                where fr.fretes_id = en_fretes_id;
                
               update tit_rec tr 
                  set tr.sit = 4 -- Cancela título a receber.
                where tr.titrec_id = reg.titrec_id;
                
            exception
               when others then
                  if sn_cd_erro is null then
                     sn_cd_erro := 90200;
                  end if;
                  raise;
            end;
         end if;
         
         
      exception
         when others then
            if sn_cd_erro is null then
               sn_cd_erro := 90000;
            end if;
            raise;
      end;
   end loop; 

EXCEPTION
   when ve_erro_local then
      sv_sistema    := 'CAFRUTAS';
      sv_processo   := 'PK_FRETE.PKB_CANC';
      if sv_msg_erro is null then
         sv_msg_erro   := sqlerrm;
      end if;
      if sn_cd_erro is null then 
         sn_cd_erro := 20000;
      end if;
   when others then
      sv_sistema    := 'CAFRUTAS';
      sv_processo   := 'PK_FRETE.PKB_CANC';
      sv_msg_erro   := sqlerrm;
      if sn_cd_erro is null then 
         sn_cd_erro := 99999;
      end if;
      
END pkb_canc;

END pk_frete;
/
