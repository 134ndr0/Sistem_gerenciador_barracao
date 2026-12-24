CREATE OR REPLACE PACKAGE BODY pk_printpedido IS

function fkg_nroped( en_pedcompra_id  ped_compra.pedcompra_id%type ) return number is

   vn_numeroped  ped_compra.numero_ped%type;

BEGIN

   select pc.numero_ped
     into vn_numeroped
     from ped_compra  pc
    where pc.pedcompra_id = en_pedcompra_id;

   return ( vn_numeroped );

EXCEPTION
   when no_data_found then
      return ( null );
   when others then
      raise_application_error( -20000, 'PK_PRINTPEDIDO.FKG_NROPED. Erro.: '||sqlerrm );
END fkg_nroped;


-- Pedido de compra para o produtor rural (página 7 do APEX). Uma via.
procedure pkb_html_pedcompra( en_pedcompra_id  ped_compra.pedcompra_id%type ) is

   vn_total   number := 0;
   vn_itens   number := 0;
   vb_achou   boolean := false;

BEGIN

   for reg in ( select pc.numero_ped
                     , pc.dt_compra
                     , pc.dt_entrega
                     , pc.obs
                     , pk_coorp_padutil.fkg_dominio( 'PED_COMPRA.TPPAG', pc.tp_pag ) tp_pag
                     , pk_coorp_padutil.fkg_dominio( 'PED_COMPRA.SIT',   pc.sit )    sit
                     , pe.pessoa_id
                     , pe.nome
                  from ped_compra      pc
                     , produtor_rural  pr
                     , pessoa          pe
                 where pr.prod_id      = pc.prod_id
                   and pe.pessoa_id    = pr.pessoa_id
                   and pc.pedcompra_id = en_pedcompra_id )
   loop
      vb_achou := true;

      pk_html.pkb_doc_ini;
      pk_html.pkb_via_ini( ev_titulo => 'Pedido de compra'
                              , ev_numero => reg.numero_ped );

      pk_html.pkb_campos_ini;
      pk_html.pkb_campo( 'Produtor',          upper( reg.nome ), 2 );
      pk_html.pkb_campo( 'CPF / CNPJ',        pk_html.fkg_doc_pessoa( reg.pessoa_id ) );
      pk_html.pkb_campo( 'Situação',          reg.sit );
      pk_html.pkb_campo( 'Data do pedido',    pk_html.fkg_data( reg.dt_compra ) );
      pk_html.pkb_campo( 'Data de entrega',   pk_html.fkg_data( reg.dt_entrega ) );
      pk_html.pkb_campo( 'Pagamento',         reg.tp_pag, 2 );
      pk_html.pkb_campos_fim;

      pk_html.pkb_tabela_ini( pk_html.t_tab_celula( 'Produto', 'Quantidade', 'Embalagem', 'Observação', 'Valor unit.', 'Total' )
                                 , 'EDEEDD' );

      for reg1 in ( select pd.descr
                         , ic.qtde
                         , eb.tp
                         , ic.obs
                         , ic.vlr_unit
                         , ic.qtde * ic.vlr_unit  total_item
                      from item_ped_compra  ic
                         , produto          pd
                         , embala           eb
                     where pd.produto_id   = ic.produto_id
                       and eb.embala_id    = ic.embala_id
                       and ic.pedcompra_id = en_pedcompra_id
                     order by pd.descr
                            , ic.itempedcomp_id )
      loop
         vn_itens := vn_itens + 1;
         vn_total := vn_total + nvl( reg1.total_item, 0 );

         pk_html.pkb_tabela_linha( pk_html.t_tab_celula( reg1.descr
                                                                 , pk_html.fkg_qtde( reg1.qtde )
                                                                 , reg1.tp
                                                                 , reg1.obs
                                                                 , pk_html.fkg_vlr( reg1.vlr_unit )
                                                                 , pk_html.fkg_vlr( reg1.total_item ) ) );
      end loop;

      pk_html.pkb_tabela_fim;

      if vn_itens = 0 then
         pk_html.pkb_aviso( 'Pedido sem itens cadastrados.' );
      end if;

      pk_html.pkb_totais_ini;
      pk_html.pkb_total( 'Total do pedido', vn_total, eb_destaque => true );
      pk_html.pkb_totais_fim;

      pk_html.pkb_obs( reg.obs );
      pk_html.pkb_assinatura( 'Assinatura do produtor' );

      pk_html.pkb_via_fim;
      pk_html.pkb_doc_fim;
   end loop;

   if not vb_achou then
      pk_html.pkb_erro( 'CA-FRUTAS', 'PK_PRINTPEDIDO.PKB_HTML_PEDCOMPRA'
                           , 'Pedido de compra não encontrado. Verifique!', 20000 );
   end if;

EXCEPTION
   when others then
      pk_html.pkb_erro( 'CA-FRUTAS', 'PK_PRINTPEDIDO.PKB_HTML_PEDCOMPRA', sqlerrm, 99999 );
END pkb_html_pedcompra;

END pk_printpedido;
/
