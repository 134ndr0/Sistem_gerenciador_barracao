create or replace package body pk_printvenda is

  function fkg_nrovenda (en_venda_id  venda.venda_id%type) return number is 
  
  vn_nrovenda number(10);
              
BEGIN
    select ve.numero_venda 
      into vn_nrovenda
      from venda   ve
     where ve.venda_id   =   en_venda_id;
     
     return(vn_nrovenda);

  
EXCEPTION
   when no_data_found then
      return ( null );
      
end fkg_nrovenda;             

procedure pkb_html_pedvenda( en_venda_id  venda.venda_id%type
                           , sv_sistema   out nocopy varchar2
                           , sv_processo  out nocopy varchar2
                           , sv_msg_erro  out nocopy varchar2
                           , sn_cd_erro   out nocopy number
                           ) is
    
    
    vn_nrovenda      venda.numero_venda%type;                    
    vv_nome_clie     pessoa.nome%type;
    vd_dt_venda      venda.dt_venda%type;
    vd_dt_envio      venda.dt_envio%type;
--    vv_descr_clie    endereco.descr%type;
--    vv_cidade_clie   endereco.cidade%type;
 --   vn_cep_clie      endereco.cep%type;
  --  vn_uf_clie       endereco.uf%type;
    vd_ano           date;
    vn_recebe_ttpl   number;
               
     
BEGIN 
  begin 
    select pe.nome 
         , ve.numero_venda
         , ve.dt_venda
         , ve.dt_envio
    --     , en.descr
    --     , en.cidade
    --     , en.cep
    --     , en.uf
      into vv_nome_clie
         , vn_nrovenda
         , vd_dt_venda
         , vd_dt_envio
     --    , vv_descr_clie
     --    , vv_cidade_clie
     --    , vn_cep_clie 
     --    , vn_uf_clie    
      from pessoa       pe 
         , venda        ve
         , clie         cl 
     --    , endereco     en
     --    , tp_endereco  tp 
     where pe.pessoa_id   =   cl.pessoa_id
   --    and pe.pessoa_id   =   en.pessoa_id
   --    and tp.tpender_id  =   en.tpender_id
       and ve.venda_id    =   en_venda_id
       and ve.clie_id     =   cl.clie_id;
   --    and en.ender_id    =   ve.ender_id; 
       

      vd_ano := sysdate;


      exception
            when too_many_rows then
               raise_application_error(-2000, 'PK_PRINTVENDA.PKB_HTML_PEDVENDA'||sqlerrm );
      
            when no_data_found then
               raise_application_error(-2100,'PK_PRINTVENDA.PKB_HTML_PEDVENDA - Erro: ' ||sqlerrm );
      
            when others then
               sn_cd_erro := 90000;
               
               if sn_cd_erro is null then 
                  raise;
               end if;
               
  end;


  -- Descr venda
   htp.p('<div class="container">');

      --- Card da venda
      htp.p('<div class="card bg-light text-black">');
         htp.p('<div class="card-header">');
            htp.p('<span style="font-size: 18px;">');
               htp.p('<div class="row">');
                  htp.p('<div class="col"> <strong> CARLOS ALBERTO FERREIRA E OUTRA   </strong>  </div>');
                   htp.p('<div class="col l-direita"> <strong> AGUAÍ-SP / '||to_char(vd_ano, 'YYYY') ||' </strong> </div>');
               htp.p('</div>');    
                htp.p('<hr>');
               htp.p('<div class="row">');
                 htp.p('<div class="col"> <strong> VENDA NÚMERO:  </strong> '||vn_nrovenda                          ||' </div>');
               htp.p('</div>');
                htp.p('<br>');
               htp.p('<div class="row">');   
                  htp.p('<div class="col"> <strong> DATA DA VENDA: </strong> '||to_char(vd_dt_venda, 'DD/MM/YYYY') ||' </div>');                      
                  htp.p('<div class="col-8"> <strong> DATA DE ENVIO: </strong>'||to_char(vd_dt_envio,'DD/MM/YYYY') ||' </div>');
               htp.p('</div>');
                htp.p('<hr>');
                htp.p('<br>');
               htp.p('<div class="row"; align = "left";>');
                htp.p('<br>');
                  htp.p('<div class="col">   <strong>    CLIENTE:        </strong> '||UPPER(vv_nome_clie) ||' </div>');
               htp.p('</div>');
               htp.p('<br>');
       /**       htp.p('<div class="row">');
                  htp.p('<div class="col"> <strong>      ENDEREÇO:       </strong> '||vv_descr_clie ||' </div>');
                  htp.p('<div class="col"> <strong>      CIDADE:         </strong> '||vv_cidade_clie||' </div>');
                  htp.p('<div class="col-2"> <strong>      UF:             </strong> '||vn_uf_clie    ||' </div>');
              htp.p('</div>'); 
               htp.p('<br>');
               htp.p('<div class="row">');
                  htp.p('<div class="col"> <strong>      CEP:            </strong> '||vn_cep_clie ||' </div>');
               htp.p('</div>'); **/
               
            htp.p('</span>');
             htp.p('<br>');   
         htp.p('</div>');

        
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

  vn_recebe_ttpl := '0';
  
  --- loop preenche info da compra 
            for reg in ( select it.itemvenda_id
                              , it.qtde
                              , it.vlr               vlr_unit
                              , pr.descr             descr_prod
                              , em.tp                tp_embala
                              , it.obs 
                              , it.qtde  *  it.vlr   total_linha
                           from item_venda   it
                              , venda        ve
                              , produto      pr
                              , embala       em
                          where it.produto_id   =   pr.produto_id
                            and it.venda_id     =   ve.venda_id
                            and it.embala_id    =   em.embala_id
                            and it.venda_id     =   en_venda_id ) 
                   
             loop
                begin

                   --- Card dos itens
                   vn_recebe_ttpl   :=   vn_recebe_ttpl + reg.total_linha;
                htp.p('<span style="font-size: 18px;">');
                  htp.p('<div class="row">');
                       htp.p('<div class="col">          '||reg.descr_prod                              ||'   </div>');
                       htp.p('<div class="col l-direita">'||reg.qtde                                    ||'   </div>');
                       htp.p('<div class="col">          '||reg.tp_embala                                      ||'   </div>');
                       htp.p('<div class="col">          '||reg.obs                                     ||'   </div>');
                       htp.p('<div class="col l-direita">'||to_char(reg.vlr_unit,'fml999G999G990D00')   ||'   </div>');
                       htp.p('<div class="col l-direita">'||to_char(reg.total_linha,'fml999G999G990D00')||'   </div>');
                    htp.p('</span>'); 
                  htp.p('</div>');
              
               exception
                  when no_data_found then 
                     raise_application_error(-2200, 'PK_PRINTVENDA.PKB_PRINTVENDA / Erro:' || sqlerrm);
                   
                  when too_many_rows then
                     raise_application_error(-2300, 'PK_PRINTVENDA.PKB_PRINTVENDA / Erro:' || sqlerrm);
                 
                  when others then 
                     sn_cd_erro := '90100';
                   
                     if sn_cd_erro is null then 
                        raise;
                     end if;
                      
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
                 htp.p('</div>')           ;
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
/**     
     -- Descr venda
   htp.p('<div class="container">');

      --- Card da venda
      htp.p('<div class="card bg-light text-black">');
         htp.p('<div class="card-header">');
            htp.p('<span style="font-size: 18px;">');
               htp.p('<div class="row">');
                  htp.p('<div class="col"> <strong> CARLOS ALBERTO FERREIRA E OUTRA   </strong>  </div>');
                   htp.p('<div class="col l-direita"> <strong> AGUAÍ-SP - '||to_char(vd_ano, 'YYYY') ||' </strong> </div>');
               htp.p('</div>');    
                htp.p('<hr>');
               htp.p('<div class="row">');
                 htp.p('<div class="col"> <strong> VENDA NÚMERO:  </strong> '||vn_nrovenda                          ||' </div>');
               htp.p('</div>');
                htp.p('<br>');
               htp.p('<div class="row">');   
                  htp.p('<div class="col"> <strong> DATA DA VENDA: </strong> '||to_char(vd_dt_venda, 'DD/MM/YYYY') ||' </div>');                      
                  htp.p('<div class="col-8"> <strong> DATA DE ENVIO: </strong>'||to_char(vd_dt_envio,'DD/MM/YYYY') ||' </div>');
               htp.p('</div>');
                htp.p('<hr>');
                htp.p('<br>');
               htp.p('<div class="row"; align = "left";>');
                htp.p('<br>');
                  htp.p('<div class="col">   <strong>    CLIENTE:        </strong> '||UPPER(vv_nome_clie) ||' </div>');
               htp.p('</div>');
               htp.p('<br>');
         /**      htp.p('<div class="row">');
                  htp.p('<div class="col"> <strong>      ENDEREÇO:       </strong> '||vv_descr_clie ||' </div>');
                  htp.p('<div class="col"> <strong>      CIDADE:         </strong> '||vv_cidade_clie||' </div>');
                  htp.p('<div class="col-2"> <strong>      UF:             </strong> '||vn_uf_clie    ||' </div>');
               htp.p('</div>');
               htp.p('<br>');
               htp.p('<div class="row">');
                  htp.p('<div class="col"> <strong>      CEP:            </strong> '||vn_cep_clie ||' </div>');
               htp.p('</div>'); 
            htp.p('</span>');
             htp.p('<br>');   
         htp.p('</div>');

        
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

  vn_recebe_ttpl := '0';
  
  --- loop preenche info da compra 
            for reg in ( select it.itemvenda_id
                              , it.qtde
                              , it.vlr               vlr_unit
                              , pr.descr             descr_prod
                              , em.tp                tp_embala
                              , it.obs 
                              , it.qtde  *  it.vlr   total_linha
                           from item_venda   it
                              , venda        ve
                              , produto      pr
                              , embala       em 
                          where it.produto_id   =   pr.produto_id
                            and it.venda_id     =   ve.venda_id
                            and it.embala_id    =   em.embala_id
                            and it.venda_id     =   en_venda_id ) 
             loop
                begin

                   --- Card dos itens
                   vn_recebe_ttpl   :=   vn_recebe_ttpl + reg.total_linha;
                htp.p('<span style="font-size: 18px;">');
                  htp.p('<div class="row">');
                       htp.p('<div class="col">          '||reg.descr_prod                              ||'   </div>');
                       htp.p('<div class="col l-direita">'||reg.qtde                                    ||'   </div>');
                       htp.p('<div class="col">          '||reg.tp_embala                                      ||'   </div>');
                       htp.p('<div class="col">          '||reg.obs                                     ||'   </div>');
                       htp.p('<div class="col l-direita">'||to_char(reg.vlr_unit,'fml999G999G990D00')   ||'   </div>');
                       htp.p('<div class="col l-direita">'||to_char(reg.total_linha,'fml999G999G990D00')||'   </div>');
                    htp.p('</span>'); 
                  htp.p('</div>');
                   
                   
                    exception
                  when no_data_found then 
                     raise_application_error(-2400, 'PK_PRINTVENDA.PKB_PRINTVENDA / Erro:' || sqlerrm);
                   
                  when too_many_rows then
                     raise_application_error(-2500, 'PK_PRINTVENDA.PKB_PRINTVENDA / Erro:' || sqlerrm);
                 
                  when others then 
                     sn_cd_erro := '90200';
                   
                     if sn_cd_erro is null then 
                        raise;
                     end if;
                     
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
                    htp.p('<div class="col l-centro"> <strong>COMPRADOR:  </strong> </div>');
                 htp.p('</div>')           ;
              htp.p('</span>');   
            htp.p('</div>');
         htp.p('</div>');
      htp.p('</div>');
**/
               
EXCEPTION
   
   when others then 
     sv_sistema  := 'CA-FRUTAS';
     sv_processo := 'PK_PRINTVENDA.PKB_HTML_PEDVENDA';  
     sv_msg_erro := sqlerrm;
     
    if sn_cd_erro is null then
       sn_cd_erro := 99999;
    end if; 
     
     
END pkb_html_pedvenda;
end pk_printvenda;
/
