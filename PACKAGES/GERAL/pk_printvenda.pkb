CREATE OR REPLACE PACKAGE BODY pk_printvenda IS

function fkg_nrovenda( en_venda_id  venda.venda_id%type ) return number is

   vn_nrovenda  venda.numero_venda%type;

BEGIN

   select ve.numero_venda
     into vn_nrovenda
     from venda  ve
    where ve.venda_id = en_venda_id;

   return ( vn_nrovenda );

EXCEPTION
   when no_data_found then
      return ( null );
   when others then
      raise_application_error( -20000, 'PK_PRINTVENDA.FKG_NROVENDA. Erro.: '||sqlerrm );
END fkg_nrovenda;


-- Registro de venda para o cliente (página 32 do APEX). Uma via.
procedure pkb_html_pedvenda( en_venda_id   venda.venda_id%type
                           , sv_sistema    out nocopy varchar2
                           , sv_processo   out nocopy varchar2
                           , sv_msg_erro   out nocopy varchar2
                           , sn_cd_erro    out nocopy number
                           ) is

   vn_total   number := 0;
   vn_itens   number := 0;
   vb_achou   boolean := false;

BEGIN

   for reg in ( select ve.numero_venda
                     , ve.dt_venda
                     , ve.dt_envio
                     , ve.obs
                     , ve.qtde_parc
                     , ve.tp_rec
                     , pk_coorp_padutil.fkg_dominio( 'VENDA_TPREC.SIT', ve.tp_rec ) tp_rec_descr
                     , pk_coorp_padutil.fkg_dominio( 'VENDA.SIT',       ve.sit )    sit
                     , pe.pessoa_id
                     , pe.nome
                     , case when en.ender_id is not null then
                          trim( tp.descr||': '||en.descr
                             || case when en.cidade is not null then ' - '||en.cidade||nvl2( en.uf, '/'||en.uf, null ) end )
                       end endereco
                  from venda        ve
                     , clie         cl
                     , pessoa       pe
                     , endereco     en
                     , tp_endereco  tp
                 where cl.clie_id         = ve.clie_id
                   and pe.pessoa_id       = cl.pessoa_id
                   and en.ender_id    (+) = ve.ender_id
                   and tp.tpender_id  (+) = en.tpender_id
                   and ve.venda_id        = en_venda_id )
   loop
      vb_achou := true;

      pk_html.pkb_doc_ini;
      pk_html.pkb_via_ini( ev_titulo => 'Registro de venda'
                              , ev_numero => nvl( to_char( reg.numero_venda ), '-' ) );

      pk_html.pkb_campos_ini;
      pk_html.pkb_campo( 'Cliente',          upper( reg.nome ), 2 );
      pk_html.pkb_campo( 'CPF / CNPJ',       pk_html.fkg_doc_pessoa( reg.pessoa_id ) );
      pk_html.pkb_campo( 'Situação',         reg.sit );
      pk_html.pkb_campo( 'Data da venda',    pk_html.fkg_data( reg.dt_venda ) );
      pk_html.pkb_campo( 'Data de envio',    pk_html.fkg_data( reg.dt_envio ) );
      pk_html.pkb_campo( 'Recebimento',      reg.tp_rec_descr
                                                  || case when reg.tp_rec = 1 and reg.qtde_parc is not null --parcelado
                                                          then ' em '||reg.qtde_parc||'x' end, 2 );
      if reg.endereco is not null then
         pk_html.pkb_campo( 'Endereço de entrega', reg.endereco, 4 );
      end if;
      pk_html.pkb_campos_fim;

      pk_html.pkb_tabela_ini( pk_html.t_tab_celula( 'Produto', 'Quantidade', 'Embalagem', 'Observação', 'Valor unit.', 'Total' )
                                 , 'EDEEDD' );

      for reg1 in ( select pr.descr
                         , it.qtde
                         , em.tp
                         , it.obs
                         , nvl( it.vlr, 0 )            vlr_unit
                         , it.qtde * nvl( it.vlr, 0 )  total_item
                      from item_venda  it
                         , produto     pr
                         , embala      em
                     where pr.produto_id = it.produto_id
                       and em.embala_id  = it.embala_id
                       and it.venda_id   = en_venda_id
                     order by pr.descr
                            , it.itemvenda_id )
      loop
         vn_itens := vn_itens + 1;
         vn_total := vn_total + reg1.total_item;

         pk_html.pkb_tabela_linha( pk_html.t_tab_celula( reg1.descr
                                                                 , pk_html.fkg_qtde( reg1.qtde )
                                                                 , reg1.tp
                                                                 , reg1.obs
                                                                 , pk_html.fkg_vlr( reg1.vlr_unit )
                                                                 , pk_html.fkg_vlr( reg1.total_item ) ) );
      end loop;

      pk_html.pkb_tabela_fim;

      if vn_itens = 0 then
         pk_html.pkb_aviso( 'Venda sem itens cadastrados.' );
      end if;

      pk_html.pkb_totais_ini;
      pk_html.pkb_total( 'Total da venda', vn_total, eb_destaque => true );
      pk_html.pkb_totais_fim;

      pk_html.pkb_pix;
      pk_html.pkb_obs( reg.obs );
      pk_html.pkb_assinatura( 'Assinatura do cliente' );

      pk_html.pkb_via_fim;
      pk_html.pkb_doc_fim;
   end loop;

   if not vb_achou then
      sn_cd_erro  := 20000;
      sv_msg_erro := 'Venda não encontrada. Verifique!';
      raise no_data_found;
   end if;

EXCEPTION
   when no_data_found then
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_PRINTVENDA.PKB_HTML_PEDVENDA';
      sn_cd_erro  := 20000;
      sv_msg_erro := nvl( sv_msg_erro, 'Venda não encontrada. Verifique!' );
      pk_html.pkb_erro( sv_sistema, sv_processo, sv_msg_erro, sn_cd_erro );
   when others then
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_PRINTVENDA.PKB_HTML_PEDVENDA';
      sn_cd_erro  := 99999;
      sv_msg_erro := 'Erro ao montar a impressão da venda: '||sqlerrm;
      pk_html.pkb_erro( sv_sistema, sv_processo, sv_msg_erro, sn_cd_erro );
END pkb_html_pedvenda;

END pk_printvenda;
/
