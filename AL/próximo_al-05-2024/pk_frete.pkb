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
    
   select fr.fretes_id        ---seleciona o id(número) do frete.
     into vn_fretes_id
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
            htp.p('<div class="col"> <strong> <h2> <strong> Nº FRETE: '||vn_fretes_id||'</strong> </h2> </strong> </div>');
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
                  sn_cd_erro := 90100;
                  raise;
               end if; 
            
            when others then 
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
                  sn_cd_erro := 90100;
                  raise;
               end if; 
            
            when others then 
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
         sn_cd_erro  := 90000;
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
                              
   vn_qtdefretes number(10);
                              
BEGIN

   if en_clie_id is null then  ---se o filtro não for pelo cliente

      select count(fr.fretes_id) fretes
        into vn_qtdefretes
        from fretes  fr
           , tit_rec tr
       where fr.fretes_id = tr.fretes_id
         and fr.sit       = 1 --frete concluído
         and tr.dt_incl between en_dt_inic and en_dt_fim
         and tr.sit       = 2; -- título pago
           
      for reg in (select sum(vtr.vlr)    lucro_vlr                   
                    from fretes       fr
                       , tit_rec      tr
                       , vist_tit_rec vtr
                   where fr.dt_incl between en_dt_inic and en_dt_fim
                     and fr.sit        = 1 -- frete concluído
                     and fr.fretes_id  = tr.fretes_id
                     and tr.sit        = 2 -- título pago
                     and tr.titrec_id  = vtr.titrec_id   
                     and vtr.dt_pag between en_dt_inic and en_dt_fim) 
 
      loop
         begin
         
            if vn_qtdefretes <= 0 or null then --se o select não estiver vazio
               
               htp.p('<br>');
               htp.p('<div class="container border bg-light p-3">');
                  htp.p('<div class="row">');
                     htp.p('<div class="col"> Selecione o período de datas desejado, para consulta.</div>');
                  htp.p('</div>');
               htp.p('</div>');
               
            else
               htp.p('<br>');
               htp.p('<div class="container border bg-light p-3">');
                  htp.p('<div class="row text-center">');
                     htp.p('<div class="col"> <h3> <strong> QTDE DE FRETES NESTE PERÍODO </strong> </h3> </div>');
                     htp.p('<div class="col"> <h3> <strong> QTDE DE LUCRO NOS FRETES DESTE PERÍODO  </strong> </h3> </div>');
                  htp.p('</div>');
                  htp.p('<div class="row border text-center">');
                     htp.p('<div class="col"><span class="cor-texto1"><strong> <h3> '||vn_qtdefretes||' </h3> </strong></span></div>');
                     htp.p('<div class="col"><span class="cor-texto1"><strong> <h3> '||to_char(reg.lucro_vlr, 'fml999G999G990D00')||' </h3> </strong></span></div>');
                  htp.p('</div>');
               htp.p('</div>');  
               
            end if;
         exception 
            when no_data_found then 
               if sn_cd_erro is null then 
                  sn_cd_erro := 20000;
                  raise;
               end if;
            when others then 
               if sn_cd_erro is null then 
                  sn_cd_erro := 90000;
                  raise;
               end if;     
         end;
      end loop;
      
   else ---se a consulta for pelo cliente.
   
      select count(fr.fretes_id) qtde_fretes 
        into vn_qtdefretes                  
        from fretes           fr
           , item_frete       it
           , clie             cl
           , pessoa           pe 
           , tit_rec          tr
       where fr.dt_incl between en_dt_inic and en_dt_fim
         and fr.fretes_id  = it.fretes_id
         and fr.clie_id    = en_clie_id
         and fr.clie_id    = cl.clie_id
         and fr.sit        = 1  -- frete concluído
         and cl.pessoa_id  = pe.pessoa_id
         and fr.fretes_id  = tr.fretes_id
         and tr.sit        = 2; --título pago
            
                     
      for reg2 in (select sum(it.vlr * it.qtde)lucro_vlr 
                        , pe.nome                   
                     from fretes           fr
                        , item_frete       it
                        , clie             cl
                        , pessoa           pe 
                        , tit_rec          tr 
                    where fr.dt_incl between en_dt_inic and en_dt_fim
                      and fr.fretes_id  = it.fretes_id
                      and fr.clie_id    = en_clie_id
                      and fr.clie_id    = cl.clie_id
                      and fr.sit        = 1  -- frete concluído
                      and cl.pessoa_id  = pe.pessoa_id
                      and fr.fretes_id  = tr.fretes_id
                      and tr.sit        = 2 -- título pago
                 group by pe.nome)
                     
      loop
         begin
            htp.p('<br>');
            htp.p('<div class="container border bg-light p-3">');
               htp.p('<div class="row text-center">');
                  htp.p('<div class="col"> <h3> <strong> QTDE DE FRETES NESTE PERÍODO </strong> </h3> </div>');
                  htp.p('<div class="col"> <h3> <strong> QTDE DE LUCRO NOS FRETES DESTE PERÍODO  </strong> </h3> </div>');
                  htp.p('<div class="col"> <h3> <strong> PRODUTOR:  </strong> </h3> </div>');
               htp.p('</div>');
               htp.p('<div class="row border text-center">');
                  htp.p('<div class="col"><span class="cor-texto1"><strong> <h3> '||vn_qtdefretes||' </h3> </strong></span></div>');
                  htp.p('<div class="col"><span class="cor-texto1"><strong> <h3> '||to_char(reg2.lucro_vlr, 'fml999G999G990D00')||' </h3> </strong></span></div>');
                  htp.p('<div class="col"><span class="cor-texto1"><strong> <h3> '||UPPER(reg2.nome)||' </h3> </strong></span></div>');
               htp.p('</div>');
            htp.p('</div>');   
               
         exception 
            when no_data_found then 
               if sn_cd_erro is null then
                  sn_cd_erro := 20100;
                  raise;
               end if;
                  
            when others then 
               if sn_cd_erro is null then 
                  sn_cd_erro := 90100;
                  raise;
               end if;     
        
         end;
      end loop;            
   end if;   
EXCEPTION 
   when no_data_found then 
      sv_processo := 'PK_FRETE.PKB_HTML_ANALFRETES';
      sv_sistema  := 'CA-FRUTAS';
      sv_msg_erro := 'NENHUMA INFORMAÇÃO ENCONTRADA';
      if sn_cd_erro is null then 
         sn_cd_erro := 29999;
      end if;
   when others then 
      sv_processo := 'PK_FRETE.PKB_HTML_ANALFRETES';
      sv_sistema  := 'CA-FRUTAS';
      sv_msg_erro := sqlerrm;
      if sn_cd_erro is null then 
         sn_cd_erro := 99999;
      end if;

END pkb_html_analfretes;



END pk_frete;
/
