CREATE OR REPLACE PACKAGE BODY            "PK_FRETE" IS


function fkg_qtde_emand( ed_dt_inic   in  date
                       , ed_dt_fim    in  date
                       , en_clie_id   in  clie.clie_id%type
                       ) return number is

  vn_qtde_fretes  number(10);

BEGIN
   select count( fr.fretes_id )
     into vn_qtde_fretes
     from fretes fr
        , clie   cl
    where fr.clie_id = cl.clie_id
      and cl.sit     = 1 --ATIVO
      and fr.sit     = 0 --EM ANDAMENTO
      and fr.clie_id = en_clie_id
      and fr.dt_incl between ed_dt_inic and ed_dt_fim;

   return (vn_qtde_fretes);

EXCEPTION
   when no_data_found then
      return(0);

   when others then
      raise_application_error( -20000, 'PK_FRETE.FKG_QTDE_EMAND. ERRO.: '||sqlerrm);


END fkg_qtde_emand;

function fkg_qtde_finaliz( ed_dt_inic   in  date
                         , ed_dt_fim    in  date
                         , en_clie_id   in  clie.clie_id%type
                         ) return number is

  vn_qtde_fretes  number(10);

BEGIN
   select count( fr.fretes_id )
     into vn_qtde_fretes
     from fretes  fr
    where exists( select 1   -- exists: frete com mais de um título pago conta uma vez só
                    from tit_rec tr
                   where tr.fretes_id = fr.fretes_id
                     and tr.sit       = 2 ) --PAGO
      and fr.sit       = 1 --CONCLUÍDO
      and fr.clie_id   = en_clie_id
      and fr.dt_incl between ed_dt_inic and ed_dt_fim;

   return (vn_qtde_fretes);

EXCEPTION
   when no_data_found then
      return(0);

   when others then
      raise_application_error( -20000, 'PK_FRETE.FKG_QTDE_FINALIZ. ERRO.: '||sqlerrm);


END fkg_qtde_finaliz;

-- Romaneio do frete para o cliente (página 50 do APEX). Duas vias: cliente e barracão.
procedure pkb_printfrete( en_fretes_id  in         fretes.fretes_id%type
                        , sv_sistema    out nocopy varchar2
                        , sv_processo   out nocopy varchar2
                        , sv_msg_erro   out nocopy varchar2
                        , sn_cd_erro    out nocopy number
                        ) is

   vn_total   number;
   vn_itens   number;
   vb_achou   boolean := false;

BEGIN

   for reg in ( select fr.fretes_id
                     , pe.nome
                     , nvl( en.descr
                          , ( select min( eb.descr )
                                from endereco     eb
                                   , tp_endereco  tb
                               where eb.pessoa_id   = pe.pessoa_id
                                 and tb.tpender_id  = eb.tpender_id
                                 and upper( tb.descr ) like '%BOX%' ) )  box
                  from fretes    fr
                     , clie      cl
                     , pessoa    pe
                     , endereco  en
                 where cl.clie_id        = fr.clie_id
                   and pe.pessoa_id      = cl.pessoa_id
                   and en.ender_id   (+) = fr.ender_id
                   and fr.fretes_id      = en_fretes_id )
   loop
      vb_achou := true;

      pk_html.pkb_doc_ini;

      for vn_via in 1 .. 2 loop
         vn_total := 0;
         vn_itens := 0;

         pk_html.pkb_via_ini( ev_titulo  => 'Frete'
                            , ev_numero  => reg.fretes_id
                            , eb_simples => true );

         pk_html.pkb_campos_ini;
         pk_html.pkb_campo( 'Para', upper( reg.nome ), 2 );
         pk_html.pkb_campo( 'Box',  reg.box,           2 );
         pk_html.pkb_campos_fim;

         pk_html.pkb_tabela_ini( pk_html.t_tab_celula( 'Quant.', 'Embalagem', 'Produtor', 'Valor', 'Envio', 'Total' )
                               , 'DEEDCD' );

         for reg1 in ( select it.dt_envio
                            , pe.nome
                            , it.qtde
                            , em.tp
                            , it.vlr
                            , it.qtde * it.vlr  total_item
                         from item_frete      it
                            , produtor_rural  pr
                            , pessoa          pe
                            , embala          em
                        where pr.prod_id    = it.prod_id
                          and pe.pessoa_id  = pr.pessoa_id
                          and em.embala_id  = it.embala_id
                          and it.fretes_id  = en_fretes_id
                        order by it.dt_envio
                               , pe.nome
                               , it.itemfrete_id )
         loop
            vn_itens := vn_itens + 1;
            vn_total := vn_total + reg1.total_item;

            pk_html.pkb_tabela_linha( pk_html.t_tab_celula( pk_html.fkg_qtde( reg1.qtde )
                                                          , reg1.tp
                                                          , upper( reg1.nome )
                                                          , pk_html.fkg_vlr( reg1.vlr )
                                                          , pk_html.fkg_data( reg1.dt_envio )
                                                          , pk_html.fkg_vlr( reg1.total_item ) ) );
         end loop;

         pk_html.pkb_tabela_fim;

         if vn_itens = 0 then
            pk_html.pkb_aviso( 'Frete sem itens cadastrados.' );
         end if;

         pk_html.pkb_totais_ini;
         pk_html.pkb_total( 'Total a receber', vn_total, eb_destaque => true );
         pk_html.pkb_totais_fim;

         pk_html.pkb_assinatura( 'Assinatura' );

         pk_html.pkb_via_fim;
      end loop;

      pk_html.pkb_doc_fim;
   end loop;

   if not vb_achou then
      raise no_data_found;
   end if;

EXCEPTION
   when no_data_found then
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_FRETE.PKB_PRINTFRETE';
      sv_msg_erro := 'Frete não encontrado. Verifique!';
      sn_cd_erro  := 20000;
      pk_html.pkb_erro( sv_sistema, sv_processo, sv_msg_erro, sn_cd_erro );
   when others then
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_FRETE.PKB_PRINTFRETE';
      sv_msg_erro := substr( 'Erro ao montar a impressão do frete: '||sqlerrm, 1, 200 );
      sn_cd_erro  := 99999;
      pk_html.pkb_erro( sv_sistema, sv_processo, sv_msg_erro, sn_cd_erro );
END pkb_printfrete;

procedure pkb_canc( en_fretes_id  in         fretes.fretes_id%type
                  , sv_sistema    out nocopy varchar2
                  , sv_processo   out nocopy varchar2
                  , sv_msg_erro   out nocopy varchar2
                  , sn_cd_erro    out nocopy number
                  ) is
   vn_exst_titrec number(1);

   ve_erro_local  exception;
BEGIN
   begin
      select 1
        into vn_exst_titrec
        from tit_rec  tr
           , fretes   fr
       where tr.fretes_id = fr.fretes_id
         and tr.sit       in ( 1, 2 ) --PAGO PARCIAL, PAGO
         and fr.fretes_id = en_fretes_id;

   exception
      when no_data_found then
         null;

      when others then
         if sn_cd_erro is null then
            sn_cd_erro := 90000;
         end if;
         raise;
   end;

   if vn_exst_titrec = 1 then --EXISTE TITULO A RECEBER PARA O FRETE INFORMADO
      sn_cd_erro  := 1;
      sv_msg_erro := 'Erro ao excluir frete. Este frete contém um título a receber que já está pago ou pago parcial. Verifique!';
      raise ve_erro_local;

   end if;

   begin
      update fretes fr
         set fr.sit = 2 -- cancela frete
       where fr.fretes_id = en_fretes_id;

      update tit_rec tr
         set tr.sit = 4 -- Cancela título a receber.
       where tr.fretes_id = en_fretes_id;

   exception
      when others then
         rollback;
         if sn_cd_erro is null then
            sn_cd_erro := 90100;
         end if;
         raise;
   end;

EXCEPTION
   when ve_erro_local then
      sv_sistema    := 'CAFRUTAS';
      sv_processo   := 'PK_FRETE.PKB_CANC';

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
