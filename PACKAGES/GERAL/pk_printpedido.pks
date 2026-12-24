CREATE OR REPLACE PACKAGE          pk_printpedido IS

function fkg_nroped( en_pedcompra_id  ped_compra.pedcompra_id%type ) return number;

procedure pkb_html_pedcompra( en_pedcompra_id  ped_compra.pedcompra_id%type );

--PROCEDURE pkb_html_pedcompra_replicada(en_pedcompra_id IN ped_compra.pedcompra_id%type);

END PK_PRINTPEDIDO;
/
