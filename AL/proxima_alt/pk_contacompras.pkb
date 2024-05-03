CREATE OR REPLACE PACKAGE BODY pk_contacompras IS

procedure pkb_html_analcompras( en_dt_inic              date
                              , en_dt_fim               date
                              , en_prod_id              produtor_rural.prod_id%type
                              , sv_sistema   out nocopy varchar2
                              , sv_processo  out nocopy varchar2
                              , sv_msg_erro  out nocopy varchar2
                              , sn_cd_erro   out nocopy number
                              ) is
   vn_qtdecompras number(10);
                              
BEGIN

   
   if en_prod_id is null then  ---se o filtro não for pelo cliente
   
      select count(pc.pedcompra_id) qtde_compra --conta quantas vendas foram feitas entre um perídodo de datas.
        into vn_qtdecompras             
        from ped_compra pc
           , item_ped_compra  ipc
           , tit_pag   pt
       where pc.dt_compra between en_dt_inic and en_dt_fim
         and pc.pedcompra_id  = ipc.pedcompra_id
         and pc.sit           = 1 --pedido concluído
         and pt.pedcompra_id  = pc.pedcompra_id
         and pt.sit           = 2; --título pago
         
      for reg in (select sum(ipc.vlr_unit * ipc.qtde)       gasto_vlr                   
                    from ped_compra pc
                       , item_ped_compra  ipc
                       , tit_pag          tp
                   where pc.dt_compra between en_dt_inic and en_dt_fim
                     and pc.pedcompra_id  = ipc.pedcompra_id
                     and pc.sit           = 1 --pedido concluído
                     and pc.pedcompra_id  = tp.pedcompra_id
                     and tp.sit           = 2) --título pago
      loop
         begin
            if vn_qtdecompras <= 0 then --se o select não estiver vazio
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
                     htp.p('<div class="col"> <h3> <strong> QTDE DE COMPRAS NESTE PERÍODO </strong> </h3> </div>');
                     htp.p('<div class="col"> <h3> <strong> QTDE DE GASTOS NAS COMPRAS DESTE PERÍODO  </strong> </h3> </div>');
                  htp.p('</div>');
                  htp.p('<div class="row border text-center">');
                     htp.p('<div class="col"><span class="cor-texto2"><strong> <h3> '||vn_qtdecompras||' </h3> </strong></span></div>');
                     htp.p('<div class="col"><span class="cor-texto2"><strong> <h3> '||to_char(reg.gasto_vlr, 'fml999G999G990D00')||' </h3> </strong></span></div>');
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
         
   else ---se a consulta for pelo produtor.
      
      select count(pc.pedcompra_id) qtde_compra 
        into vn_qtdecompras             
        from ped_compra       pc
           , item_ped_compra  ipc
           , produtor_rural   pr
           , pessoa           pe
           , tit_pag          tp 
       where pc.dt_compra between en_dt_inic and en_dt_fim
         and pc.pedcompra_id  = ipc.pedcompra_id
         and pc.prod_id       = en_prod_id
         and pc.prod_id       = pr.prod_id
         and pc.sit           = 1  -- pedido concluído
         and pr.pessoa_id     = pe.pessoa_id
         and pc.pedcompra_id  = tp.pedcompra_id
         and tp.sit           = 2; -- título pago
         
      for reg2 in (select sum(ipc.vlr_unit * ipc.qtde) gasto_vlr 
                        , pe.nome                   
                     from ped_compra       pc
                        , item_ped_compra  ipc
                        , produtor_rural   pr
                        , pessoa           pe
                        , tit_pag          tp 
                    where pc.dt_compra between en_dt_inic and en_dt_fim
                      and pc.pedcompra_id  = ipc.pedcompra_id
                      and pc.prod_id       = en_prod_id
                      and pc.prod_id       = pr.prod_id
                      and pc.sit           = 1  -- pedido concluído
                      and pr.pessoa_id     = pe.pessoa_id
                      and pc.pedcompra_id  = tp.pedcompra_id
                      and tp.sit           = 2 -- título pago
                      group by pe.nome)
                     
      loop
         begin
            htp.p('<br>');
            htp.p('<div class="container border bg-light p-3">');
               htp.p('<div class="row text-center">');
                  htp.p('<div class="col"> <h3> <strong> QTDE DE COMPRAS NESTE PERÍODO </strong> </h3> </div>');
                  htp.p('<div class="col"> <h3> <strong> QTDE DE GASTOS NAS COMPRAS DESTE PERÍODO  </strong> </h3> </div>');
                  htp.p('<div class="col"> <h3> <strong> PRODUTOR:  </strong> </h3> </div>');
               htp.p('</div>');
               htp.p('<div class="row border text-center">');
                  htp.p('<div class="col"><span class="cor-texto2"><strong> <h3> '||vn_qtdecompras||' </h3> </strong></span></div>');
                  htp.p('<div class="col"><span class="cor-texto2"><strong> <h3> '||to_char(reg2.gasto_vlr, 'fml999G999G990D00')||' </h3> </strong></span></div>');
                  htp.p('<div class="col"><span class="cor-texto2"><strong> <h3> '||UPPER(reg2.nome)||' </h3> </strong></span></div>');
               htp.p('</div>');
            htp.p('</div>');   
               
         exception 
            when no_data_found then 
               if sn_cd_erro is null then
                  sn_cd_erro := 20200;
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
      sv_processo := 'PK_CONTACOMPRAS.PKB_HTML_ANALCOMPRA';
      sv_sistema  := 'CA-FRUTAS';
      sv_msg_erro := 'NENHUMA INFORMAÇÃO ENCONTRADA.';
      if sn_cd_erro is null then 
         sn_cd_erro := 29999;
      end if;
      
   when others then 
      sv_processo := 'PK_CONTACOMPRAS.PKB_HTML_ANALCOMPRA';
      sv_sistema  := 'CA-FRUTAS';
      sv_msg_erro := sqlerrm;
      if sn_cd_erro is null then 
         sn_cd_erro := 99999;
      end if;

END pkb_html_analcompras;
END pk_contacompras;
/
