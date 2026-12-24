CREATE OR REPLACE PACKAGE BODY            "PK_PEDCOMPRA" IS

procedure pkb_canc ( en_pedcompra_id   ped_compra.pedcompra_id%type
                   , sv_sistema   out nocopy varchar2
                   , sv_processo  out nocopy varchar2
                   , sv_msg_erro  out nocopy varchar2
                   , sn_cd_erro   out nocopy number
                   ) is

   vn_titpag_id      tit_pag.titpag_id%type;
   vn_sit_titpag     tit_pag.sit%type;

   ve_erro_local     exception;
BEGIN
   for reg in (select pc.tp_pag
                    , pc.sit
                 from ped_compra pc
                where pc.pedcompra_id = en_pedcompra_id) --concluído

   loop
      begin
         if reg.sit = 2 then --cancelado

            sv_msg_erro := 'Essa compra já se encontra cancelada. Verifique!';
            sn_cd_erro  := 1;
            raise ve_erro_local;

         else
            if reg.tp_pag = 0 then -- à vista

               begin
                  select tp.titpag_id
                       , tp.sit
                    into vn_titpag_id
                       , vn_sit_titpag
                    from tit_pag  tp
                   where tp.pedcompra_id = en_pedcompra_id;

                  if vn_sit_titpag = 2 then -- título pago

                     if sn_cd_erro is null then

                        sn_cd_erro  := 2;
                        sv_msg_erro :='Erro ao excluir compra. Essa compra contém um título pago. Nº Título: '||vn_titpag_id||'. Verifique!';

                     end if;
                     raise ve_erro_local;

                  else

                     begin

                        update tit_pag tp
                           set sit = 4
                         where tp.titpag_id = vn_titpag_id;

                        update ped_compra pc
                           set pc.sit          = 2
                         where pc.pedcompra_id = en_pedcompra_id;

                     exception
                        when others then
                           if sn_cd_erro is null then
                              sn_cd_erro := 90000;
                           end if;
                           raise;
                     end;
                  end if;

               exception
                  when too_many_rows then
                     sv_msg_erro := 'MAIS DE UMA LINHA ENCONTRADA, VERIFIQUE!';
                     sn_cd_erro  := 1;
                     raise ve_erro_local;

                  when ve_erro_local then
                     raise ve_erro_local;

                  when no_data_found then
                     begin
                        update ped_compra pc
                           set pc.sit          = 2 --cancelado
                         where pc.pedcompra_id = en_pedcompra_id;

                     exception
                        when others then
                           if sn_cd_erro is null then
                              sn_cd_erro := 90100;
                           end if;
                           raise;
                     end;
                  when others then
                     if sn_cd_erro is null then
                        sn_cd_erro := 90200;
                     end if;
                     raise;
               end;

            elsif reg.tp_pag = 1  then --PARCELADO
               begin
                  select tp.sit
                       , tp.titpag_id
                    into vn_sit_titpag
                       , vn_titpag_id
                    from tit_pag tp
                   where tp.pedcompra_id = en_pedcompra_id;

                  if vn_sit_titpag = 1 then --pago parcial

                     if sn_cd_erro is null then
                        sn_cd_erro  := 3;
                        sv_msg_erro := 'Erro ao excluir compra. Essa compra contém um título que já está pago parcialmente. Título Nº'||vn_titpag_id||'. Verifique!';
                     end if;
                     raise ve_erro_local;
                  elsif vn_sit_titpag = 2 then --pago

                     if sn_cd_erro is null then
                        sn_cd_erro  := 4;
                        sv_msg_erro := 'Erro ao excluir compra. Essa compra contém um título que já está pago. Título Nº'||vn_titpag_id||'. Verifique!';
                     end if;
                     raise ve_erro_local;

                  else  -- cancela
                     update tit_pag tp
                        set tp.sit          = 4 -- cancelado
                      where tp.pedcompra_id = en_pedcompra_id;

                     update ped_compra pc
                        set pc.sit          = 2 --cancelado
                      where pc.pedcompra_id = en_pedcompra_id;

                  end if;
               exception
                  when too_many_rows then
                     sv_msg_erro := 'MAIS DE UMA LINHA, VERIFIQUE!';
                     sn_cd_erro := 10;
                     raise ve_erro_local;

                  when no_data_found then
                     begin
                        update ped_compra pc
                           set pc.sit          = 2 --cancelado
                         where pc.pedcompra_id = en_pedcompra_id;

                     exception
                        when others then
                           if sn_cd_erro is null then
                              sn_cd_erro := 90300;
                           end if;
                           raise;
                     end;
                  when others then
                     if sn_cd_erro is null then
                        sn_cd_erro := 90400;
                     end if;
                     raise;
               end;
            end if;
         end if;
      exception
         when ve_erro_local then
            raise ve_erro_local;

         when others then
            if sn_cd_erro is null then
               sn_cd_erro := 90500;
            end if;
            raise;
      end;
   end loop;

EXCEPTION
   when ve_erro_local then
      sv_sistema    := 'CAFRUTAS';
      sv_processo   := 'PK_PEDCOMPRA.PKB_CANC';
      if sv_msg_erro is null then
         sv_msg_erro   := sqlerrm;
      end if;
      if sn_cd_erro is null then
         sn_cd_erro := 20000;
      end if;

   when others then
      sv_sistema    := 'CAFRUTAS';
      sv_processo   := 'PK_PEDCOMPRA.PKB_CANC';
      sv_msg_erro   := sqlerrm;
      if sn_cd_erro is null then
         sn_cd_erro := 99999;
      end if;

END pkb_canc;

END pk_pedcompra;
/
