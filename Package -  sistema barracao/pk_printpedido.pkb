create or replace package body pk_printpedido is
       
function fkg_nroped( en_pedcompra_id  ped_compra.pedcompra_id%type ) return number is

     vn_numeroped number(10);

BEGIN 
   
   select pc.numero_ped      
     into vn_numeroped
     from ped_compra   pc
    where pc.pedcompra_id = en_pedcompra_id; 
         
   return ( vn_numeroped );

EXCEPTION
   when no_data_found then
      return ( null );
             
END fkg_nroped;


procedure pkb_html_pedcompra( en_pedcompra_id  ped_compra.pedcompra_id%type ) is

   vn_nroped          ped_compra.numero_ped%type;

   vv_nome_prodrural  pessoa.nome%type;
   vd_dtcompra        ped_compra.dt_compra%type;
   vn_recebe_ttpl     number;
   vd_dtentrega       ped_compra.dt_entrega%type;
   vd_ano             date;
    
BEGIN
   begin

      select pc.numero_ped
           , pe.nome        nome_prod
           , pc.dt_compra
           , pc.dt_entrega
        into vn_nroped
           , vv_nome_prodrural
           , vd_dtcompra
           , vd_dtentrega
        from ped_compra        pc
           , produtor_rural    pr
           , pessoa            pe
       where pc.prod_id       = pr.prod_id
         and pr.pessoa_id     = pe.pessoa_id
         and pc.pedcompra_id  = en_pedcompra_id;
       
        vd_ano := sysdate;
       
   exception
      when too_many_rows then
         htp.p ('Mais de um registro encontrado');

      when no_data_found then
         htp.p ('Nenhum dado encontrado');

      when others then
        htp.p (sqlerrm);

   end;

   -- Descr pedido
   htp.p('<div class="container">');

      --- Card do pedido
      htp.p('<div class="card bg-light text-black">');
         htp.p('<div class="card-header">');
            htp.p('<span style="font-size: 18px;">');
               htp.p('<div class="row">');
                  htp.p('<div class="col"> <strong> CARLOS ALBERTO FERREIRA E OUTRA   </strong>  </div>');
                   htp.p('<div class="col l-direita"> <strong> AGUAÍ-SP / '||to_char(vd_ano, 'YYYY') ||' </strong> </div>');
               htp.p('</div>');    
                htp.p('<hr>');
               htp.p('<div class="row">');
                 htp.p('<div class="col"> <strong> PEDIDO NÚMERO:  </strong> '||vn_nroped                          ||' </div>');
               htp.p('</div>');
                htp.p('<br>');
               htp.p('<div class="row">');   
                  htp.p('<div class="col"> <strong> DATA DO PEDIDO: </strong>   '||to_char(vd_dtcompra, 'DD/MM/YYYY') ||' </div>');                      
                  htp.p('<div class="col-8"> <strong> DATA DE ENTREGA: </strong>'||to_char(vd_dtentrega,'DD/MM/YYYY') ||' </div>');
               htp.p('</div>');
                htp.p('<hr>');
                htp.p('<br>');
               htp.p('<div class="row"; align = "left";>');
                htp.p('<br>');
                  htp.p('<div class="col">   <strong>    PRODUTOR:        </strong> '||UPPER(vv_nome_prodrural) ||' </div>');
               htp.p('</div>');
            htp.p('</span>');
             htp.p('<br>');   
         htp.p('</div>');

         vn_recebe_ttpl := '0';
         htp.p('<br>');
         htp.p('<div class="card-body">');
            htp.p('<span style="font-size: 18px;">');
            htp.p('<div class="row">');
               htp.p('<div class="col">             <strong> PRODUTO       </strong> </div>');
               htp.p('<div class="col l-direita">   <strong> QUANTIDADE    </strong> </div>');
               htp.p('<div class="col">             <strong> EMBALAGEM     </strong> </div>');
               htp.p('<div class="col">   <strong> OBS           </strong> </div>');
               htp.p('<div class="col l-direita">   <strong> VALOR UNIT    </strong> </div>');
               htp.p('<div class="col l-direita">   <strong> TOTAL ITEM    </strong> </div>');
            htp.p('</span>');   
            htp.p('</div>');
            htp.p('<hr>');

             for reg in ( select ic.qtde
                               , pd.descr          prod_descr
                               , eb.tp
                  --             , ct.descr  cat_descr
                               , ic.qtde * ic.vlr_unit  total_linha
                               , ic.vlr_unit
                               , ic.obs
                            from ped_compra        pc
                               , item_ped_compra   ic
                               , produto           pd
                   --            , prod_cat          pt
                   --            , cat               ct
                               , embala            eb
                           where ic.pedcompra_id  = pc.pedcompra_id
                   --          and ic.prodcat_id    = pt.prodcat_id
                             and ic.produto_id    = pd.produto_id
                   --          and pt.cat_id        = ct.cat_id
                             and ic.embala_id     = eb.embala_id
                             and pc.pedcompra_id  = en_pedcompra_id )
             loop
                begin

                   --- Card dos itens
                   vn_recebe_ttpl   :=   vn_recebe_ttpl + reg.total_linha;
                htp.p('<span style="font-size: 18px;">');
                  htp.p('<div class="row">');
                       htp.p('<div class="col">          '||reg.prod_descr                              ||'   </div>');
                       htp.p('<div class="col l-direita">'||reg.qtde                                    ||'   </div>');
                       htp.p('<div class="col">          '||reg.tp                                      ||'   </div>');
                       htp.p('<div class="col">          '||reg.obs                                     ||'   </div>');
                       htp.p('<div class="col l-direita">'||to_char(reg.vlr_unit,'fml999G999G990D00')   ||'   </div>');
                       htp.p('<div class="col l-direita">'||to_char(reg.total_linha,'fml999G999G990D00')||'   </div>');
                    htp.p('</span>'); 
                  htp.p('</div>');

                end;
            end loop;

         htp.p('</div>');


            htp.p('<div class="card-footer">');
               -- linha total
             htp.p('<span style="font-size: 18px;">');  
                htp.p('<div class="row">');
                   htp.p('<div class="col l-direita">   <strong> TOTAL: '|| to_char(vn_recebe_ttpl,'fml999G999G990D00') ||'</strong> </div>');
                htp.p('</div>');
             htp.p('</span>');  
            htp.p('</div>');
      htp.p('</div>');

            --assinatura;
      htp.p('<br>');
      htp.p('<div class="container">');
         htp.p('<div class="card bg-light text-black">');
            htp.p('<div class="card-header">');
              htp.p('<span style="font-size: 18px;">');
                 htp.p('<div class="row">');
                    htp.p('<div class="col l-centro"> <strong>ASSINATURA:  </strong> </div>');
                 htp.p('</div>');
              htp.p('</span>');   
            htp.p('</div>');
         htp.p('</div>');
      htp.p('</div>');

     htp.p('<br>');
     htp.p('<br>');
     htp.p('<br>');
      htp.p('<hr>');
     htp.p('<br>');
     htp.p('<br>');
     htp.p('<br>'); 
     
-- TELA REPLICADA
/**
    -- Descr pedido
   htp.p('<div class="container">');

      --- Card do pedido
      htp.p('<div class="card bg-light text-black">');
         htp.p('<div class="card-header">');
            htp.p('<span style="font-size: 18px;">');
               htp.p('<div class="row">');
                  htp.p('<div class="col"> <strong> CARLOS ALBERTO FERREIRA E OUTRA   </strong>  </div>');
                   htp.p('<div class="col l-direita"> <strong> AGUAÍ-SP - '||to_char(vd_ano, 'YYYY') ||' </strong> </div>');
               htp.p('</div>');    
                htp.p('<hr>');
               htp.p('<div class="row">');
                 htp.p('<div class="col"> <strong> PEDIDO NÚMERO:  </strong> '||vn_nroped                          ||' </div>');
               htp.p('</div>');
                htp.p('<br>');
               htp.p('<div class="row">');   
                  htp.p('<div class="col"> <strong> DATA DO PEDIDO: </strong> '||to_char(vd_dtcompra, 'DD/MM/YYYY') ||' </div>');                      
                  htp.p('<div class="col-8"> <strong> DATA DE ENTREGA: </strong>'||to_char(vd_dtentrega,'DD/MM/YYYY') ||' </div>');
               htp.p('</div>');
                htp.p('<hr>');
                htp.p('<br>');
               htp.p('<div class="row"; align = "left";>');
                htp.p('<br>');
                  htp.p('<div class="col">   <strong>    PRODUTOR:        </strong> '||vv_nome_prodrural ||' </div>');
               htp.p('</div>');
            htp.p('</span>');
             htp.p('<br>');   
         htp.p('</div>');

         vn_recebe_ttpl := '0';
         htp.p('<br>');
         htp.p('<div class="card-body">');
            htp.p('<span style="font-size: 18px;">');
            htp.p('<div class="row">');
               htp.p('<div class="col">             <strong> PRODUTO       </strong> </div>');
               htp.p('<div class="col l-direita">   <strong> QUANTIDADE    </strong> </div>');
               htp.p('<div class="col">             <strong> EMBALAGEM     </strong> </div>');
               htp.p('<div class="col">   <strong> OBS           </strong> </div>');
               htp.p('<div class="col l-direita">   <strong> VALOR UNIT    </strong> </div>');
               htp.p('<div class="col l-direita">   <strong> TOTAL ITEM    </strong> </div>');
            htp.p('</span>');   
            htp.p('</div>');
            htp.p('<hr>');

             for reg in ( select ic.qtde
                               , pd.descr prod_descr
                               , eb.tp
                    --           , ct.descr  cat_descr
                               , ic.qtde * ic.vlr_unit  total_linha
                               , ic.vlr_unit
                               , ic.obs
                            from ped_compra        pc
                               , item_ped_compra   ic
                               , produto           pd
                     --          , prod_cat          pt
                     --          , cat               ct
                               , embala            eb
                           where ic.pedcompra_id  = pc.pedcompra_id
                        --     and ic.prodcat_id    = pt.prodcat_id
                             and ic.produto_id    = pd.produto_id
                         --    and pt.cat_id        = ct.cat_id
                             and ic.embala_id     = eb.embala_id
                             and pc.pedcompra_id  = en_pedcompra_id )
             loop
                begin

                   --- Card dos itens
                   vn_recebe_ttpl   :=   vn_recebe_ttpl + reg.total_linha;
                htp.p('<span style="font-size: 18px;">');
                  htp.p('<div class="row">');
                       htp.p('<div class="col">          '||reg.prod_descr                              ||'   </div>');
                       htp.p('<div class="col l-direita">'||reg.qtde                                    ||'   </div>');
                       htp.p('<div class="col">          '||reg.tp                                      ||'   </div>');
                       htp.p('<div class="col">          '||reg.obs                                     ||'   </div>');
                       htp.p('<div class="col l-direita">'||to_char(reg.vlr_unit,'fml999G999G990D00')   ||'   </div>');
                       htp.p('<div class="col l-direita">'||to_char(reg.total_linha,'fml999G999G990D00')||'   </div>');
                    htp.p('</span>'); 
                  htp.p('</div>');

                end;
            end loop;

         htp.p('</div>');


            htp.p('<div class="card-footer">');
               -- linha total
             htp.p('<span style="font-size: 18px;">');  
                htp.p('<div class="row">');
                   htp.p('<div class="col l-direita">   <strong> TOTAL: '|| to_char(vn_recebe_ttpl,'fml999G999G990D00') ||'</strong> </div>');
                htp.p('</div>');
             htp.p('</span>');  
            htp.p('</div>');
      htp.p('</div>');

            --assinatura;
      htp.p('<br>');
      htp.p('<div class="container">');
         htp.p('<div class="card bg-light text-black">');
            htp.p('<div class="card-header">');
              htp.p('<span style="font-size: 18px;">');
                 htp.p('<div class="row">');
                    htp.p('<div class="col l-centro"> <strong>ASSINATURA:  </strong> </div>');
                 htp.p('</div>');
              htp.p('</span>');   
            htp.p('</div>');
         htp.p('</div>');
      htp.p('</div>');
      
**/      
END pkb_html_pedcompra;

END pk_printpedido;
/
