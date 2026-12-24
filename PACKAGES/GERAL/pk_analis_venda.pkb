CREATE OR REPLACE PACKAGE BODY            "PK_ANALIS_VENDA" is

procedure pkb_prodmaisvend ( en_prodcat_id in number
                           , en_embala_id  in number
                           , en_dt_inic    in date
                           , en_dt_fin     in date ) is


 vn_erro        number;
 vv_msgerro     varchar(100);

BEGIN

   htp.p('<div class="container p-3 my-3 bg-success text-black">');
      htp.p('<div class="card">');
         htp.p('<div class="card-body">');
            htp.p('<div class ="row">');
               htp.p('<div class="col"> <strong> Quantidade Vendido: </strong> </div>');
               htp.p('<div class="col"> <strong> Embalagem: </strong> </div>');
            htp.p('</div>');
            htp.p('<hr>');

   for reg in (select sum(iv.qtde) total_qtde_cx
                    , emb.tp
                 from item_venda   iv
                    , produto      pr
                    , embala       emb
                    , venda        ve
                where iv.produto_id   =   pr.produto_id
                  and iv.embala_id   =   emb.embala_id
                  and iv.venda_id    =   ve.venda_id
                  and ve.dt_venda between en_dt_inic  and en_dt_fin
                  and emb.embala_id  =   en_embala_id
                  and pr.produto_id  =   en_prodcat_id  -- PROD_CAT/CAT não existem mais: filtra direto pelo produto
             GROUP BY emb.tp)
      loop
         begin
            htp.p('<div class ="row">');
               htp.p('<div class="col"> '||reg.total_qtde_cx||' </div>');
               htp.p('<div class="col"> '||reg.tp||' </div>');
            htp.p('</div>');


         end;
      end loop;


         htp.p('</div>');
      htp.p('</div>');
   htp.p('</div>');

EXCEPTION

   when no_data_found then

      vn_erro := '90000';
      vv_msgerro := 'PK_ANLIS_VENDA.PKB_PRODMAISVEND';

      dbms_output.put_line('Erro no select (Sem retorno de dados): ' || vn_erro || ' Em ' || vv_msgerro);

   when too_many_rows then

      vn_erro := '90100';
      vv_msgerro := 'PK_ANLIS_VENDA.PKB_PRODMAISVEND';

      dbms_output.put_line('Mais de um valor encontrado: ' || vn_erro || ' Em ' || vv_msgerro);

   when others then

      vn_erro := '99999';
      vv_msgerro := 'PK_ANLIS_VENDA.PKB_PRODMAISVEND';

      dbms_output.put_line('Erro encontrado Código: ' || vn_erro || ' Em ' || vv_msgerro);


END pkb_prodmaisvend;

end pk_analis_venda;
/
