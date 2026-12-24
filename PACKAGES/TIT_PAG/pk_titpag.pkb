CREATE OR REPLACE PACKAGE BODY            "PK_TITPAG" IS


function fkg_tem_pagamento( en_titpag_id  in  tit_pag.titpag_id%type ) return boolean is

   vn_qtde  number;

BEGIN

   select count(*)
     into vn_qtde
     from dual
    where exists ( select 1
                     from vist_tit_pag  vt
                    where vt.titpag_id = en_titpag_id )
       or exists ( select 1
                     from parc_tit_pag  pt
                    where pt.titpag_id = en_titpag_id
                      and pt.vlr_pag   is not null );

   return ( vn_qtde > 0 );

EXCEPTION
   when others then
      raise_application_error( -20000, 'PK_TITPAG.FKG_TEM_PAGAMENTO. Erro.: '||sqlerrm );
END fkg_tem_pagamento;


procedure pkb_inc ( est_titpag in out nocopy  t_tab_titpag
                  , sv_sistema    out nocopy  varchar2
                  , sv_processo   out nocopy  varchar2
                  , sv_msg_erro   out nocopy  varchar2
                  , sn_cd_erro    out nocopy  number
                  ) is

   vn_sit_ped     ped_compra.sit%type;
   vn_vlrttl      tit_pag.vlr_ttl%type;
   vn_titpag_id   tit_pag.titpag_id%type;
   vn_vlr_tit     tit_pag.vlr_ttl%type;
   vn_qtde_parc   number;
   vn_ind         pls_integer;
   ve_validacao   exception;

BEGIN

   savepoint sp_inc_titpag;

   vn_ind := est_titpag.first;

   while vn_ind is not null loop

      if est_titpag(vn_ind).pedcompra_id is null then

         sv_msg_erro := 'Título a pagar sem pedido de compra. Verifique!';
         raise ve_validacao;

      end if;

      -- Trava o pedido: dois cliques seguidos em Salvar não geram dois títulos.
      select pc.sit
        into vn_sit_ped
        from ped_compra  pc
       where pc.pedcompra_id = est_titpag(vn_ind).pedcompra_id
         for update;

      if vn_sit_ped = 2 then --CANCELADO
         sv_msg_erro := 'Pedido '||est_titpag(vn_ind).pedcompra_id||' está cancelado e não gera título. Verifique!';
         raise ve_validacao;
      end if;

      -- O valor vem sempre dos itens do pedido.
      select sum( ip.qtde * ip.vlr_unit )
        into vn_vlrttl
        from item_ped_compra  ip
       where ip.pedcompra_id = est_titpag(vn_ind).pedcompra_id;

      if nvl( vn_vlrttl, 0 ) <= 0 then
         sv_msg_erro := 'Pedido '||est_titpag(vn_ind).pedcompra_id||' não tem itens ou o valor total está zerado. Verifique!';
         raise ve_validacao;
      end if;

      -- Título já existente (não cancelado) do pedido.
      select min( tp.titpag_id )
        into vn_titpag_id
        from tit_pag  tp
       where tp.pedcompra_id = est_titpag(vn_ind).pedcompra_id
         and tp.sit         != 4; --diferente de cancelado

      if vn_titpag_id is null then

         insert into tit_pag ( vlr_ttl
                             , pedcompra_id
                             , obs
                             , dt_incl
                             , sit
                             )
                      values ( vn_vlrttl
                             , est_titpag(vn_ind).pedcompra_id
                             , est_titpag(vn_ind).obs
                             , nvl( est_titpag(vn_ind).dt_incl, sysdate )
                             , 0 --PENDENTE
                             )
           returning titpag_id into vn_titpag_id;

      else

         select tp.vlr_ttl
           into vn_vlr_tit
           from tit_pag  tp
          where tp.titpag_id = vn_titpag_id;

         -- Itens alterados depois do título: acerta o valor enquanto não houver pagamento nem parcelas.
         if vn_vlr_tit <> vn_vlrttl then

            select count(*)
              into vn_qtde_parc
              from parc_tit_pag  pt
             where pt.titpag_id = vn_titpag_id;

            if fkg_tem_pagamento( vn_titpag_id ) or vn_qtde_parc > 0 then
               sv_msg_erro := 'O título '||vn_titpag_id||' do pedido '||est_titpag(vn_ind).pedcompra_id||' já tem parcelas ou pagamento e o valor dos itens mudou. Verifique!';
               raise ve_validacao;
            end if;

            update tit_pag  tp
               set tp.vlr_ttl   = vn_vlrttl
             where tp.titpag_id = vn_titpag_id;

         end if;

      end if;

      est_titpag(vn_ind).titpag_id := vn_titpag_id;
      est_titpag(vn_ind).vlr_ttl   := vn_vlrttl;

      vn_ind := est_titpag.next( vn_ind );

   end loop;

EXCEPTION
   when ve_validacao then
      rollback to sp_inc_titpag;
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TITPAG.PKB_INC';
      sn_cd_erro  := 20000;
   when no_data_found then
      rollback to sp_inc_titpag;
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TITPAG.PKB_INC';
      sv_msg_erro := 'Pedido de compra não encontrado. Verifique!';
      sn_cd_erro  := 20000;
   when others then
      rollback to sp_inc_titpag;
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TITPAG.PKB_INC';
      sv_msg_erro := substr( 'Erro ao gerar o título a pagar: '||sqlerrm, 1, 200 );
      sn_cd_erro  := 99999;
END pkb_inc;

procedure pkb_alt_sit( en_titpag_id in   tit_pag.titpag_id%type
                     , en_sit       in   tit_pag.sit%type
                     , sv_sistema   out  varchar2
                     , sv_processo  out  varchar2
                     , sv_msg_erro  out  varchar2
                     , sn_cd_erro   out  number
                     ) IS
BEGIN
   update tit_pag tp
      set tp.sit       = en_sit
    where tp.titpag_id = en_titpag_id;
EXCEPTION
   when others then
      sv_processo := 'PK_TITPAG.PKB_ALT_SIT';
      sv_sistema  := 'SGB-FRUTAS';
      sv_msg_erro := sqlerrm;
      if sn_cd_erro is null then
         sn_cd_erro := 99999;
      end if;

END pkb_alt_sit;


-- Comprovante de pagamento do título a pagar (página 46 do APEX). Duas vias: produtor e barracão.
-- À vista: pagamento em VIST_TIT_PAG; parcelado: parcelas em PARC_TIT_PAG.
procedure pkb_html_comprovante( en_titpag_id  in         tit_pag.titpag_id%type
                              , sv_sistema    out nocopy varchar2
                              , sv_processo   out nocopy varchar2
                              , sv_msg_erro   out nocopy varchar2
                              , sn_cd_erro    out nocopy number
                              ) is

   vn_pago     number;
   vn_qtde_pg  number;
   vb_achou    boolean := false;

BEGIN

   for reg in ( select tp.titpag_id
                     , tp.vlr_ttl
                     , tp.obs
                     , pk_coorp_padutil.fkg_dominio( 'TIT_PAG.SIT', tp.sit ) sit
                     , pc.numero_ped
                     , pc.dt_compra
                     , pe.pessoa_id
                     , pe.nome
                     , ( select count(*)
                           from parc_tit_pag  pt
                          where pt.titpag_id = tp.titpag_id ) qtde_parc
                  from tit_pag         tp
                     , ped_compra      pc
                     , produtor_rural  pr
                     , pessoa          pe
                 where pc.pedcompra_id = tp.pedcompra_id
                   and pr.prod_id      = pc.prod_id
                   and pe.pessoa_id    = pr.pessoa_id
                   and tp.titpag_id    = en_titpag_id )
   loop
      vb_achou := true;

      select count(*)
        into vn_qtde_pg
        from ( select 1
                 from vist_tit_pag  vt
                where vt.titpag_id = en_titpag_id
               union all
               select 1
                 from parc_tit_pag  pt
                where pt.titpag_id = en_titpag_id
                  and pt.dt_pag    is not null );

      pk_html.pkb_doc_ini;

      if vn_qtde_pg = 0 then
         pk_html.pkb_aviso( 'O título '||reg.titpag_id||' ainda não tem pagamento registrado.' );
      else
         for vn_via in 1 .. 2 loop
            vn_pago := 0;

            pk_html.pkb_via_ini( ev_titulo => 'Comprovante de pagamento'
                                    , ev_numero => reg.titpag_id
                                    , ev_via    => case vn_via when 1 then '1ª via - produtor' else '2ª via - barracão' end );

            pk_html.pkb_campos_ini;
            pk_html.pkb_campo( 'Pago a',              upper( reg.nome ), 2 );
            pk_html.pkb_campo( 'CPF / CNPJ',          pk_html.fkg_doc_pessoa( reg.pessoa_id ) );
            pk_html.pkb_campo( 'Situação do título',  reg.sit );
            pk_html.pkb_campo( 'Pedido de compra',    'Nº '||reg.numero_ped );
            pk_html.pkb_campo( 'Data da compra',      pk_html.fkg_data( reg.dt_compra ) );
            pk_html.pkb_campo( 'Forma de pagamento',  case when reg.qtde_parc > 0 then 'Parcelado em '||reg.qtde_parc||'x'
                                                                else 'À vista' end, 2 );
            pk_html.pkb_campos_fim;

            if reg.qtde_parc = 0 then
               pk_html.pkb_tabela_ini( pk_html.t_tab_celula( 'Data do pagamento', 'Valor pago', 'Observação' ), 'CDE' );

               for reg1 in ( select vt.dt_pg
                                  , vt.vlr_pg
                                  , vt.obs
                               from vist_tit_pag  vt
                              where vt.titpag_id = en_titpag_id
                              order by vt.dt_pg
                                     , vt.visttitpag_id )
               loop
                  vn_pago := vn_pago + nvl( reg1.vlr_pg, 0 );
                  pk_html.pkb_tabela_linha( pk_html.t_tab_celula( pk_html.fkg_data( reg1.dt_pg )
                                                                          , pk_html.fkg_vlr( reg1.vlr_pg )
                                                                          , reg1.obs ) );
               end loop;
            else
               pk_html.pkb_tabela_ini( pk_html.t_tab_celula( 'Parcela', 'Vencimento', 'Valor', 'Pago em', 'Valor pago', 'Observação' )
                                          , 'CCDCDE' );

               for reg1 in ( select row_number() over ( order by pt.dt_venc, pt.parctitpag_id ) nro
                                  , count(*)     over ()                                       qtde
                                  , pt.dt_venc
                                  , pt.vlr
                                  , pt.dt_pag
                                  , pt.vlr_pag
                                  , pt.obs
                               from parc_tit_pag  pt
                              where pt.titpag_id = en_titpag_id
                              order by pt.dt_venc
                                     , pt.parctitpag_id )
               loop
                  vn_pago := vn_pago + nvl( reg1.vlr_pag, 0 );
                  pk_html.pkb_tabela_linha( pk_html.t_tab_celula( reg1.nro||'/'||reg1.qtde
                                                                          , pk_html.fkg_data( reg1.dt_venc )
                                                                          , pk_html.fkg_vlr( reg1.vlr )
                                                                          , pk_html.fkg_data( reg1.dt_pag )
                                                                          , pk_html.fkg_vlr( reg1.vlr_pag )
                                                                          , reg1.obs ) );
               end loop;
            end if;

            pk_html.pkb_tabela_fim;

            pk_html.pkb_totais_ini;
            pk_html.pkb_total( 'Valor do título', reg.vlr_ttl );
            pk_html.pkb_total( 'Total pago',      vn_pago, eb_destaque => true );
            pk_html.pkb_totais_fim;

            pk_html.pkb_obs( reg.obs );
            pk_html.pkb_assinatura( 'Assinatura do produtor' );

            pk_html.pkb_via_fim;
         end loop;
      end if;

      pk_html.pkb_doc_fim;
   end loop;

   if not vb_achou then
      raise no_data_found;
   end if;

EXCEPTION
   when no_data_found then
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TITPAG.PKB_HTML_COMPROVANTE';
      sv_msg_erro := 'Título a pagar não encontrado. Verifique!';
      sn_cd_erro  := 20000;
      pk_html.pkb_erro( sv_sistema, sv_processo, sv_msg_erro, sn_cd_erro );
   when others then
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TITPAG.PKB_HTML_COMPROVANTE';
      sv_msg_erro := 'Erro ao montar o comprovante de pagamento: '||sqlerrm;
      sn_cd_erro  := 99999;
      pk_html.pkb_erro( sv_sistema, sv_processo, sv_msg_erro, sn_cd_erro );
END pkb_html_comprovante;

END pk_titpag;
/
