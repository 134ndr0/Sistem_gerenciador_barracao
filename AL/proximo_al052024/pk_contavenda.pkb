CREATE OR REPLACE PACKAGE BODY pk_contavenda IS

procedure pkb_html_analvendas( en_dt_inic   in         date
                             , en_dt_fim    in         date
                             , en_clie_id   in         clie.clie_id%type
                             , sv_sistema   out nocopy varchar2
                             , sv_processo  out nocopy varchar2
                             , sv_msg_erro  out nocopy varchar2
                             , sn_cd_erro   out nocopy number
                             ) is

   vn_qtdevenda            number(10);
   vn_vlrpg_visttitrec     number(10);
   vn_vlrpgttl_parctitrec  number(10);
   vn_lucro_ttl            number(10,2);
   
   
   vv_nome_clie            pessoa.nome%type;
   
BEGIN
   if en_dt_inic  is null then 
      htp.p('<div class="container border p-3 bg-light">');
         htp.p('<div class="row">');
            htp.p('<div class="col"> Selecione um período de datas para consulta!</div>');
         htp.p('</div>');
      htp.p('</div>');
      
   else
      if en_clie_id is null then  ---se o filtro não for pelo cliente
         begin
            select count(ve.venda_id)      qtde_venda --conta quantas vendas foram feitas entre um perídodo de datas.
              into vn_qtdevenda
              from venda       ve
                 , tit_rec     tr
             where ve.venda_id  = tr.venda_id
               and ve.sit       = 1 --concluído
               and tr.sit       = 2 -- título pago
               and ve.dt_venda between en_dt_inic and en_dt_fim;
               
              
             select sum(vtr.vlr) vlr_visttitrec
                  , sum(ptr.vlr_pg) vlrttl_parctitrec
               into vn_vlrpg_visttitrec
                  , vn_vlrpgttl_parctitrec              
               from venda         ve
                  , tit_rec       tr
                  , vist_tit_rec  vtr
                  , parc_tit_rec  ptr
              where ve.venda_id  = tr.venda_id
                and tr.titrec_id = vtr.titrec_id (+)
                and tr.titrec_id = ptr.titrec_id (+)
                and ve.sit       = 1 --concluído
                and tr.sit       = 2 -- pago
                and ve.dt_venda between en_dt_inic and en_dt_fim;
               
            vn_lucro_ttl := vn_vlrpgttl_parctitrec + vn_vlrpg_visttitrec;
         
         exception
            when others then 
               if sn_cd_erro is null then
                  sn_cd_erro := 90000;
               end if;
               raise;
         end;  
         
         if vn_qtdevenda = 0 or null then --se o select for igual a 0
            htp.p('<br>');
            htp.p('<div class="container border p-3 bg-light">');
               htp.p('<div class="row">');
                  htp.p('<div class="col"> Nenhuma venda realizada neste período!</div>');
               htp.p('</div>');
            htp.p('</div>');   
         else
            htp.p('<br>');
            htp.p('<div class="container border bg-light p-3">');
               htp.p('<div class="row text-center">');
                  htp.p('<div class="col"> <h3> <strong> Qtde de vendas neste período           </strong> </h3> </div>');
                  htp.p('<div class="col"> <h3> <strong> Qtde de lucro (Títulos pagos) </strong> </h3> </div>');
               htp.p('</div>');
               htp.p('<div class="row border text-center">');
                  htp.p('<div class="col"><span class="cor-texto1"><strong> <h3> '||vn_qtdevenda||' </h3> </strong></span></div>');
                  htp.p('<div class="col"><span class="cor-texto1"><strong> <h3> '||to_char(vn_lucro_ttl, 'fml999G999G990D00')||' </h3> </strong></span></div>');
               htp.p('</div>');
            htp.p('</div>');  
            
         end if;     
      else ---se a consulta for pelo cliente.
         begin   
            select count(ve.venda_id)      qtde_venda 
              into vn_qtdevenda                  
              from venda       ve
                 , tit_rec     tr
                 , clie        cl              
             where ve.venda_id  = tr.venda_id
               and ve.clie_id   = en_clie_id
               and ve.clie_id   = cl.clie_id
               and ve.sit       = 1 --concluído
               and tr.sit       = 2 --pago
               and ve.dt_venda between en_dt_inic and en_dt_fim;
               
            select sum(vtr.vlr)         vlr_visttitrec
                 , sum(ptr.vlr_pg)      vlrttl_parctitrec
                 , pe.nome              nome_clie
              into vn_vlrpg_visttitrec
                 , vn_vlrpgttl_parctitrec
                 , vv_nome_clie              
              from venda         ve
                 , clie          cl
                 , pessoa        pe
                 , tit_rec       tr
                 , vist_tit_rec  vtr
                 , parc_tit_rec  ptr
             where ve.clie_id   = cl.clie_id
               and ve.clie_id   = en_clie_id
               and cl.pessoa_id = pe.pessoa_id
               and ve.venda_id  = tr.venda_id
               and tr.titrec_id = vtr.titrec_id (+)
               and tr.titrec_id = ptr.titrec_id (+)
               and ve.sit       = 1 --concluído
               and tr.sit       = 2 -- pago
               and ve.dt_venda between en_dt_inic and en_dt_fim
               group by pe.nome;
            
              
            if vn_vlrpg_visttitrec is null and vn_vlrpgttl_parctitrec is not null then
               vn_lucro_ttl := vn_vlrpgttl_parctitrec;
               
            elsif vn_vlrpg_visttitrec is not null and vn_vlrpgttl_parctitrec is null then
               vn_lucro_ttl := vn_vlrpg_visttitrec; 
            
            else 
               vn_lucro_ttl := vn_vlrpgttl_parctitrec + vn_vlrpg_visttitrec;
            
            end if;
            
            htp.p('<br>');
            htp.p('<div class="container border bg-light p-3">');
               htp.p('<div class="row text-center">');
                  htp.p('<div class="col"> <h3> <strong> Qtde de vendas neste período    </strong> </h3> </div>');
                  htp.p('<div class="col"> <h3> <strong> Qtde de lucro (Título pagos)    </strong> </h3> </div>');
                  htp.p('<div class="col"> <h3> <strong> Cliente                         </strong> </h3> </div>');
               htp.p('</div>');
               htp.p('<div class="row border text-center">');
                  htp.p('<div class="col"><span class="cor-texto1"><strong> <h3> '||vn_qtdevenda||' </h3> </strong></span></div>');
                  htp.p('<div class="col"><span class="cor-texto1"><strong> <h3> '||to_char(vn_lucro_ttl, 'fml999G999G990D00')||' </h3> </strong></span></div>');
                  htp.p('<div class="col"><span class="cor-texto1"><strong> <h3> '||UPPER(vv_nome_clie)||' </h3> </strong></span></div>');
                htp.p('</div>');
            htp.p('</div>');
            
         exception
            when no_data_found then 
               htp.p('<br>');
               htp.p('<div class="container border p-3 bg-light">');
                  htp.p('<div class="row">');
                     htp.p('<div class="col"> Nenhuma venda realizada para este cliente neste período!</div>');
                  htp.p('</div>');
               htp.p('</div>');
            when others then
               if sn_cd_erro is null then
                  sn_cd_erro := 90100;
               end if;
               raise;
         end;
                        
      end if;
   end if;
      
EXCEPTION
   when others then 
      sv_processo := 'PK_CONTAVENDA.PKB_HTML_ANALVENDA';
      sv_sistema  := 'CA-FRUTAS';
      sv_msg_erro := sqlerrm;
      if sn_cd_erro is null then 
         sn_cd_erro := 99999;
      end if;  
    
END pkb_html_analvendas;

END pk_contavenda;


     
     
/
