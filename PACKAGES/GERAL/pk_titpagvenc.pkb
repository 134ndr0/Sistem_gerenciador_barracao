CREATE OR REPLACE PACKAGE BODY pk_titpagvenc IS

-- Aviso de contas a pagar da página inicial (página 1 do APEX, região "AVISOS - CONTAS A PAGAR.").
--  - parcelas vencidas e não pagas (vencimento antes de hoje), de qualquer ano;
--  - parcelas que vencem de hoje até CONFIG_EMPR.DIAS_ALERTA_VENC_PAG dias.
-- Títulos com parcela vencida passam para a situação EM ATRASO (pk_titpag.pkb_alt_sit).
procedure pkb_html_titpagvenc ( sv_sistema   out nocopy varchar2
                              , sv_processo  out nocopy varchar2
                              , sv_msg_erro  out nocopy varchar2
                              , sn_cd_erro   out nocopy number
                              ) is

   vn_dias    config_empr.dias_alerta_venc_pag%type;
   vn_total   number := 0;
   vn_qtde    number := 0;

   ve_erro_pk exception;

BEGIN

   select nvl( max( ce.dias_alerta_venc_pag ), 0 )
     into vn_dias
     from config_empr  ce;

   for reg in ( select tp.titpag_id
                  from tit_pag  tp
                 where tp.sit not in ( 2, 3, 4 ) --diferente de pago, em atraso e cancelado
                   and exists ( select 1
                                  from parc_tit_pag  pt
                                 where pt.titpag_id = tp.titpag_id
                                   and pt.vlr_pag   is null
                                   and pt.dt_venc   < trunc( sysdate ) ) )
   loop
      pk_titpag.pkb_alt_sit( en_titpag_id => reg.titpag_id
                           , en_sit       => 3 --em atraso
                           , sv_sistema   => sv_sistema
                           , sv_processo  => sv_processo
                           , sv_msg_erro  => sv_msg_erro
                           , sn_cd_erro   => sn_cd_erro );

      if sn_cd_erro is not null then
         raise ve_erro_pk;
      end if;
   end loop;

   -- vencidas
   for reg in ( select tp.titpag_id
                     , pe.nome
                     , pt.dt_venc
                     , pt.vlr
                     , trunc( sysdate ) - pt.dt_venc                             dias_atraso
                     , pk_coorp_padutil.fkg_dominio( 'TIT_PAG.SIT', tp.sit )     sit
                  from parc_tit_pag    pt
                     , tit_pag         tp
                     , ped_compra      pc
                     , produtor_rural  pr
                     , pessoa          pe
                 where tp.titpag_id     = pt.titpag_id
                   and pc.pedcompra_id  = tp.pedcompra_id
                   and pr.prod_id       = pc.prod_id
                   and pe.pessoa_id     = pr.pessoa_id
                   and tp.sit      not in ( 2, 4 ) --diferente de pago e cancelado
                   and pt.vlr_pag      is null
                   and pt.dt_venc       < trunc( sysdate )
                 order by pt.dt_venc
                        , tp.titpag_id )
   loop
      if vn_qtde = 0 then
         pk_html.pkb_alerta_ini( 'perigo', 'Títulos a pagar atrasados' );
         pk_html.pkb_tabela_ini( pk_html.t_tab_celula( 'Título', 'Produtor', 'Vencimento', 'Dias de atraso', 'Valor', 'Situação' )
                               , 'EECDDE' );
      end if;

      vn_qtde  := vn_qtde + 1;
      vn_total := vn_total + nvl( reg.vlr, 0 );

      pk_html.pkb_tabela_linha( pk_html.t_tab_celula( reg.titpag_id
                                                    , upper( reg.nome )
                                                    , pk_html.fkg_data( reg.dt_venc )
                                                    , reg.dias_atraso
                                                    , pk_html.fkg_vlr( reg.vlr )
                                                    , reg.sit ) );
   end loop;

   if vn_qtde > 0 then
      pk_html.pkb_tabela_fim;
      pk_html.pkb_alerta_total( 'Total atrasado', vn_total );
      pk_html.pkb_alerta_fim;
   else
      pk_html.pkb_alerta_ini( 'sucesso', 'Títulos a pagar em dia!' );
      pk_html.pkb_alerta_fim;
   end if;

   -- próximas do vencimento
   vn_qtde  := 0;
   vn_total := 0;

   for reg in ( select tp.titpag_id
                     , pe.nome
                     , pt.dt_venc
                     , pt.vlr
                     , pt.dt_venc - trunc( sysdate )  dias
                  from parc_tit_pag    pt
                     , tit_pag         tp
                     , ped_compra      pc
                     , produtor_rural  pr
                     , pessoa          pe
                 where tp.titpag_id     = pt.titpag_id
                   and pc.pedcompra_id  = tp.pedcompra_id
                   and pr.prod_id       = pc.prod_id
                   and pe.pessoa_id     = pr.pessoa_id
                   and tp.sit      not in ( 2, 4 ) --diferente de pago e cancelado
                   and pt.vlr_pag      is null
                   and pt.dt_venc      >= trunc( sysdate )
                   and pt.dt_venc      <  trunc( sysdate ) + vn_dias + 1
                 order by pt.dt_venc
                        , tp.titpag_id )
   loop
      if vn_qtde = 0 then
         pk_html.pkb_alerta_ini( 'atencao', 'Títulos a pagar que vencem nos próximos '||vn_dias||' dias' );
         pk_html.pkb_tabela_ini( pk_html.t_tab_celula( 'Título', 'Produtor', 'Vencimento', 'Vence', 'Valor' )
                               , 'EECCD' );
      end if;

      vn_qtde  := vn_qtde + 1;
      vn_total := vn_total + nvl( reg.vlr, 0 );

      pk_html.pkb_tabela_linha( pk_html.t_tab_celula( reg.titpag_id
                                                    , upper( reg.nome )
                                                    , pk_html.fkg_data( reg.dt_venc )
                                                    , case reg.dias when 0 then 'hoje'
                                                                    when 1 then 'amanhã'
                                                                    else 'em '||reg.dias||' dias' end
                                                    , pk_html.fkg_vlr( reg.vlr ) ) );
   end loop;

   if vn_qtde > 0 then
      pk_html.pkb_tabela_fim;
      pk_html.pkb_alerta_total( 'Total a vencer', vn_total );
      pk_html.pkb_alerta_fim;
   end if;

EXCEPTION
   when ve_erro_pk then
      sv_msg_erro := substr( sv_msg_erro, 1, 200 );
   when others then
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TITPAGVENC.PKB_HTML_TITPAGVENC';
      sv_msg_erro := substr( 'Erro ao montar o aviso de contas a pagar: '||sqlerrm, 1, 200 );
      sn_cd_erro  := 99999;
END pkb_html_titpagvenc;

END pk_titpagvenc;
/
