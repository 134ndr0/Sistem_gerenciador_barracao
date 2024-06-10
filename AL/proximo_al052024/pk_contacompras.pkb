CREATE OR REPLACE PACKAGE BODY pk_contacompras IS

procedure pkb_html_analcompras( en_dt_inic              date
                              , en_dt_fim               date
                              , en_prod_id              produtor_rural.prod_id%type
                              , sv_sistema   out nocopy varchar2
                              , sv_processo  out nocopy varchar2
                              , sv_msg_erro  out nocopy varchar2
                              , sn_cd_erro   out nocopy number
                              ) is
   vn_qtdecompras   number(10);
   vn_vlr_pg_vist   number(10,2);
   vn_vlr_pg_parc   number(10,2);
   vn_vlr_ttl       number(10,2);
   
   vv_nome_prod     pessoa.nome%type;
                              
BEGIN
   if en_prod_id is null then  ---se o filtro não for pelo cliente
   
      begin
        select count(pc.pedcompra_id) qtde_compra --conta quantas vendas foram feitas entre um perídodo de datas.
          into vn_qtdecompras             
          from ped_compra pc
             , tit_pag   pt
         where pc.pedcompra_id  = pt.pedcompra_id
           and pc.sit           = 1 --pedido concluído         
           and pt.sit           = 2 --título pago
           and pc.dt_compra between en_dt_inic and en_dt_fim;
           
        select sum(vtp.vlr_pg)
             , sum(ptp.vlr_pag)
          into vn_vlr_pg_vist
             , vn_vlr_pg_parc                 
          from ped_compra       pc
             , tit_pag          tp
             , vist_tit_pag     vtp
             , parc_tit_pag     ptp
         where pc.dt_compra between en_dt_inic and en_dt_fim
           and pc.pedcompra_id  = tp.pedcompra_id
           and tp.titpag_id     = vtp.titpag_id (+)
           and tp.titpag_id     = ptp.titpag_id (+)
           and pc.sit           = 1 --pedido concluído
           and tp.sit           = 2 --título pago
           and pc.dt_compra between en_dt_inic and en_dt_fim;
           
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
      
      if en_dt_inic is null then
      
         htp.p('<br>');
         htp.p('<div class="container border bg-light p-3">');
            htp.p('<div class="row">');
               htp.p('<div class="col"> Selecione um período de datas desejado, para consulta.</div>');
            htp.p('</div>');
         htp.p('</div>');
         
      else
         if vn_qtdecompras = 0 or null then 
            htp.p('<br>');
            htp.p('<div class="container border bg-light p-3">');
               htp.p('<div class="row">');
                  htp.p('<div class="col"> Nenhuma compra realizada neste periodo!</div>');
               htp.p('</div>');
            htp.p('</div>');   
         else
            vn_vlr_ttl := vn_vlr_pg_vist + vn_vlr_pg_parc;
            htp.p('<br>');
            htp.p('<div class="container border bg-light p-3">');
               htp.p('<div class="row text-center">');
                  htp.p('<div class="col"> <h3> <strong> Quantidade de compras neste período. </strong> </h3> </div>');
                  htp.p('<div class="col"> <h3> <strong> Gastos com compras (Títulos Pagos).  </strong> </h3> </div>');
               htp.p('</div>');
               htp.p('<div class="row border text-center">');
                  htp.p('<div class="col"><span class="cor-texto2"><strong> <h3> '||vn_qtdecompras||' </h3> </strong></span></div>');
                  htp.p('<div class="col"><span class="cor-texto2"><strong> <h3> '||to_char(vn_vlr_ttl, 'fml999G999G990D00')||' </h3> </strong></span></div>');
               htp.p('</div>');
            htp.p('</div>');  
         end if;         
      end if;
                    
   else ---se a consulta for pelo produtor.
      
      vn_vlr_ttl      := null;
      vn_qtdecompras  := null;
      vn_vlr_pg_vist  := null;
      vn_vlr_pg_parc  := null;
      
      begin   
         select count(pc.pedcompra_id) qtde_compra 
           into vn_qtdecompras             
           from ped_compra       pc
              , produtor_rural   pr
              , tit_pag          tp 
          where pc.dt_compra between en_dt_inic and en_dt_fim
            and pc.prod_id       = en_prod_id
            and pc.prod_id       = pr.prod_id
            and pc.pedcompra_id  = tp.pedcompra_id
            and pc.sit           = 1  -- pedido concluído
            and tp.sit           = 2 -- título pago
            and pc.dt_compra between en_dt_inic and en_dt_fim;
           
         select sum(vtp.vlr_pg)
              , sum(ptp.vlr_pag)
              , pe.nome         
           into vn_vlr_pg_vist
              , vn_vlr_pg_parc
              , vv_nome_prod          
           from ped_compra       pc
              , tit_pag          tp
              , vist_tit_pag     vtp
              , parc_tit_pag     ptp
              , produtor_rural   pr
              , pessoa           pe 
          where pc.pedcompra_id  = tp.pedcompra_id
            and tp.titpag_id     = vtp.titpag_id(+)
            and tp.titpag_id     = ptp.titpag_id(+)
            and pc.prod_id       = pr.prod_id
            and pr.prod_id       = en_prod_id 
            and pr.pessoa_id     = pe.pessoa_id
            and pc.sit           = 1  -- pedido concluído
            and tp.sit           = 2 -- título pago
            and pc.dt_compra between en_dt_inic and en_dt_fim
            group by pe.nome;
         
         if vn_vlr_pg_vist is null and vn_vlr_pg_parc is not null then
            vn_vlr_ttl := vn_vlr_pg_parc;
         
         elsif vn_vlr_pg_vist is not null and vn_vlr_pg_parc is null then
            vn_vlr_ttl := vn_vlr_pg_vist;
         
         else
            vn_vlr_ttl := vn_vlr_pg_vist + vn_vlr_pg_parc;
            
         end if; 
                       
         htp.p('<br>');
         htp.p('<div class="container border bg-light p-3">');
            htp.p('<div class="row text-center">');
               htp.p('<div class="col"> <h3> <strong> Quantidade de compras neste período. </strong> </h3> </div>');
               htp.p('<div class="col"> <h3> <strong> Quantidade de gastos nas compras deste período.  </strong> </h3> </div>');
               htp.p('<div class="col"> <h3> <strong> Produtor  </strong> </h3> </div>');
            htp.p('</div>');
            htp.p('<div class="row border text-center">');
               htp.p('<div class="col"><span class="cor-texto2"><strong> <h3> '||vn_qtdecompras||' </h3> </strong></span></div>');
               htp.p('<div class="col"><span class="cor-texto2"><strong> <h3> '||to_char(vn_vlr_ttl, 'fml999G999G990D00')||' </h3> </strong></span></div>');
               htp.p('<div class="col"><span class="cor-texto2"><strong> <h3> '||UPPER(vv_nome_prod)||' </h3> </strong></span></div>');
            htp.p('</div>');
         htp.p('</div>');   
     
      exception
         when no_data_found then
            htp.p('<br>');
            htp.p('<div class="container border bg-light p-3">');
               htp.p('<div class="row">');
                  htp.p('<div class="col"> Nenhuma compra realizada com este produtor, neste periodo!</div>');
               htp.p('</div>');
            htp.p('</div>');   
            
         when others then
            if sn_cd_erro is null then
               sn_cd_erro := 90100;
            end if;
            raise;
           
      end;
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
