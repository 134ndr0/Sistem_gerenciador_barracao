CREATE OR REPLACE PACKAGE BODY pk_frete IS


function fkg_qtde_frete( en_dt_inic   in  date 
                       , en_dt_fim    in  date 
                       , en_clie_id   in  clie.clie_id%type
                       , en_sit_frete in  fretes.sit%type
                       ) return number is
 
  vn_qtde_fretes  number(10); 
               
BEGIN
   select distinct count(fr.fretes_id)
     into vn_qtde_fretes
     from fretes  fr
        , clie    cl
    where fr.clie_id  = en_clie_id
      and fr.clie_id  = cl.clie_id
      and cl.sit      = 1 --ativo
      and fr.sit      = decode(en_sit_frete, null, fr.sit, en_sit_frete)
      and fr.dt_incl  between en_dt_inic and en_dt_fim
      and exists ( select 1 
                  from fretes  fr 
                     , tit_rec tr
                 where cl.clie_id   = fr.clie_id
                   and fr.fretes_id = tr.fretes_id
                   and fr.sit       = 1 --concluído
                   and tr.sit       = 2 -- pago
                   and fr.dt_incl between en_dt_inic and en_dt_fim );
   
   return (vn_qtde_fretes);

EXCEPTION
   when no_data_found then 
      return(0);
      
   when others then 
      raise_application_error( -20000, 'PK_FRETE.FKG_QTDE_FRETE. ERRO.: '||sqlerrm);


END fkg_qtde_frete;

procedure pkb_printfrete( en_fretes_id  in         fretes.fretes_id%type
                        , sv_sistema    out nocopy varchar2
                        , sv_processo   out nocopy varchar2
                        , sv_msg_erro   out nocopy varchar2
                        , sn_cd_erro    out nocopy number
                        ) is
                        
   vn_contalinha number(10);
   vn_valortotal number(10,2);
   
   vv_nomeclie      varchar2(200);
   vv_boxclie       varchar2(200);
 --  vv_prinome    varchar(200);
         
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
      and upper(tp.descr) like(upper('%Box%'));
     
   if vn_contalinha > 0 then 
      htp.p('<div class="container-fluid">');
         htp.p('<div class="card">');
            htp.p('<div class="card-header">');   
               htp.p('<div class="row">');
                  htp.p('<div class="col-sm"> <h2> <strong> Nº FRETE: '||en_fretes_id||'</strong> </h2> </div>');
                  htp.p('<div class="col-sm" style="text-align: right;"> <h2> <strong> '||vd_dtatual||' </strong> </h2> </div>');
               htp.p('</div>');
               htp.p('<div class="row" style="text-align:center;">');
                  htp.p('<div class="col-sm"> <h1> <strong> BETO FERREIRA / AGUAI-SP </strong> </h1> <span class=" fa fa-truck fa-2x"> </span> </div>');
               htp.p('</div>');
               htp.p('<div class="row">');
                  htp.p('<div class="col" style="text-align: center;"><strong><h2>CHAVE PIX: 422.111.858-00 / TAYNAH PIGOLLI </h2></strong></div>');
               htp.p('</div>');
               htp.p('<div class="row" align="center">');
                  htp.p('<div class="col-sm"> <strong> <h2> VIVO (11) 973545855 / CLARO (19) 992383730 </h2> </strong> </div>');
               htp.p('</div>');
               htp.p('<br>');
               htp.p('<div class="row">');
                     htp.p('<div class="col-sm">  <strong> <h2> PARA: </strong>'||vv_nomeclie||' </h2>  </div>');
                     htp.p('<div class="col-sm" style="text-align: right;">  <strong> <h2> BOX: </strong> '||vv_boxclie ||' </h2>  </div>');
               htp.p('</div>');
               htp.p('<hr>');
               htp.p('<br>');
               htp.p('<div class="row">'); --info itens
                  --htp.p('<div class="col"><h2><strong>PRODUTO  </strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>QUANT.   </strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>EMBALAGEM</strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>PRODUTOR </strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>VALOR    </strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>ENVIO    </strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>TOTAL    </strong></h2></div>');
               htp.p('</div>');
            htp.p('</div>'); 
         htp.p('<div class="card-body">'); --abre card-body                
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
                        and pr.pessoa_id  = pe_prod.pessoa_id
                        and cl.pessoa_id  = pe_clie.pessoa_id
                        and emb.embala_id = it.embala_id
                        and it.fretes_id  = fr.fretes_id
                        and it.fretes_id  = en_fretes_id
                        and fr.fretes_id  = en_fretes_id
                        and upper(tp.descr)  like (upper('%Box%'))
                        order by 1  )
                  
         loop
            begin
         --         vv_prinome := substr(reg.prod_nome, 1, instr( reg.prod_nome, ' ') -1);
      --          htp.p('<div class="container-fluid">');
               htp.p('<div class="row">');
                  --htp.p('<div class="col-sm"><h3>' || reg.descr_produto ||'                              </h3></div>');
                  htp.p('<div class="col-sm"><h3>' || reg.qtde || '                                      </h3></div>');
                  htp.p('<div class="col-sm"><h3>' || reg.embalagem || '                                 </h3></div>');
                  htp.p('<div class="col-sm"><h3>' || UPPER(reg.prod_nome) || '                                 </h3></div>');
                  htp.p('<div class="col-sm"><h3>' || to_char(reg.vlr, 'fml999G999G990D00') ||'          </h3></div>');
                  htp.p('<div class="col-sm"><h3>' || to_date(reg.dt_envio, 'DD/MM/YYYY') ||'            </h3></div>');
                  htp.p('<div class="col-sm"><h3>' || to_char(reg.vlr * reg.qtde, 'fml999G999G990D00') ||'</h3></div>');
               htp.p('</div>');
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
                  htp.p('</div>'); -- fecha card-body
                  htp.p('<div class="card-footer">');
                     htp.p('<br>');
                     htp.p('<div class="row">');
                        htp.p('<div class="col-sm" style="text-align:left;"><h1><strong>TOTAL A RECEBER: </strong>'||to_char( vn_valortotal,'fml999G999G990D00')||'</h1></div>');
                        htp.p('<div class="col-sm" style="text-align:right;"><h2><strong>ASSINATURA:________________________________________</strong></h2></div>');
                     htp.p('</div>');
                  htp.p('</div>');   --fecha card-footer
               htp.p('</div>'); --fecha card            
            htp.p('</div>'); --fecha container da página
            
      htp.p('<br></br>');      
      --RÉPLICA
         
      htp.p('<div class="container-fluid">');
         htp.p('<div class="card">');
            htp.p('<div class="card-header">');   
               htp.p('<div class="row">');
                  htp.p('<div class="col-sm"> <h2> <strong> Nº FRETE: '||en_fretes_id||'</strong> </h2> </div>');
                  htp.p('<div class="col-sm" style="text-align: right;"> <h2> <strong> '||vd_dtatual||' </strong> </h2> </div>');
               htp.p('</div>');
               htp.p('<div class="row" style="text-align:center;">');
                  htp.p('<div class="col-sm"> <h1> <strong> BETO FERREIRA / AGUAI-SP </strong> </h1> <span class=" fa fa-truck fa-2x"> </span> </div>');
               htp.p('</div>');
               htp.p('<div class="row">');
                  htp.p('<div class="col" style="text-align: center;"><strong><h2>CHAVE PIX: 422.111.858-00 / TAYNAH PIGOLLI </h2></strong></div>');
               htp.p('</div>');
               htp.p('<div class="row" align="center">');
                  htp.p('<div class="col-sm"> <strong> <h2> VIVO (11) 973545855 / CLARO (19) 992383730 </h2> </strong> </div>');
               htp.p('</div>');
               htp.p('<br>');
               htp.p('<div class="row">');
                     htp.p('<div class="col-sm">  <strong> <h2> PARA: </strong>'||vv_nomeclie||' </h2>  </div>');
                     htp.p('<div class="col-sm" style="text-align: right;">  <strong> <h2> BOX: </strong> '||vv_boxclie ||' </h2>  </div>');
               htp.p('</div>');
               htp.p('<hr>');
               htp.p('<br>');
               htp.p('<div class="row">'); --info itens
                  htp.p('<div class="col"><h2><strong>QUANT.   </strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>EMBALAGEM</strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>PRODUTOR </strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>VALOR    </strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>ENVIO    </strong></h2></div>');
                  htp.p('<div class="col"><h2><strong>TOTAL    </strong></h2></div>');
               htp.p('</div>');
            htp.p('</div>'); 
         htp.p('<div class="card-body">'); --abre card-body                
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
                        and pr.pessoa_id  = pe_prod.pessoa_id
                        and cl.pessoa_id  = pe_clie.pessoa_id
                        and emb.embala_id = it.embala_id
                        and it.fretes_id  = fr.fretes_id
                        and it.fretes_id  = en_fretes_id
                        and fr.fretes_id  = en_fretes_id
                        and tp.descr  like ('Box%')
                        order by 1 )
                  
         loop
            begin
         --         vv_prinome := substr(reg.prod_nome, 1, instr( reg.prod_nome, ' ') -1);
      --          htp.p('<div class="container-fluid">');
               htp.p('<div class="row">');
                  htp.p('<div class="col-sm"><h3>' || reg.qtde || '                                      </h3></div>');
                  htp.p('<div class="col-sm"><h3>' || reg.embalagem || '                                 </h3></div>');
                  htp.p('<div class="col-sm"><h3>' || UPPER(reg.prod_nome) || '                                 </h3></div>');
                  htp.p('<div class="col-sm"><h3>' || to_char(reg.vlr, 'fml999G999G990D00') ||'          </h3></div>');
                  htp.p('<div class="col-sm"><h3>' || to_date(reg.dt_envio, 'DD/MM/YYYY') ||'            </h3></div>');
                  htp.p('<div class="col-sm"><h3>' || to_char(reg.vlr * reg.qtde, 'fml999G999G990D00') ||'</h3></div>');
               htp.p('</div>');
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
                  htp.p('</div>'); -- fecha card-body
                  htp.p('<div class="card-footer">');
                     htp.p('<br>');
                     htp.p('<div class="row">');
                        htp.p('<div class="col-sm" style="text-align: left;"><h1><strong>TOTAL A RECEBER: </strong> '||to_char( vn_valortotal, 'fml999G999G990D00') ||'</h1></div>');
                        htp.p('<div class="col-sm" style="text-align: right;"><h2><strong>ASSINATURA:________________________________________</strong></h2></div>');
                     htp.p('</div>');
                  htp.p('</div>');   --fecha card-footer
               htp.p('</div>'); --fecha card            
            htp.p('</div>'); --fecha container da página
         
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
                  rollback;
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
