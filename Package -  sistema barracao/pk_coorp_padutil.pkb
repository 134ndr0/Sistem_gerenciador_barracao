create or replace package body pk_coorp_padutil is

 function fkg_mask_cpf (p_maskcpf in number) return varchar2 is 
   
   vv_retorna_cpf varchar2(30);
   
BEGIN  
   vv_retorna_cpf := substr(lpad(p_maskcpf, 11,0), 1,3) || '.' || substr(lpad(p_maskcpf, 11, 0), 4, 3) || '.' || substr(lpad(p_maskcpf, 11, 0), 7, 3) || '-' || substr(lpad(p_maskcpf, 11,0), 10, 2);


   return vv_retorna_cpf;
   
END fkg_mask_cpf;
   



function fkg_mask_vlr (en_vlr number) return varchar2 is
   

   vv_retorna_valor number; 
  
BEGIN
   
   vv_retorna_valor := to_char(en_vlr, 'fml999G999G990D00'); 
  
   return vv_retorna_valor;
  
END fkg_mask_vlr;

   
   
   
   
   
function fkg_mask_cnpj ( p_cnpjraiz    in number
                       , p_cnpjfilial  in number
                       , p_cnpjdv      in number
                       ) return varchar2 is 
 
   vv_retorna_cnpj varchar2(30);
   
 BEGIN  
   
   vv_retorna_cnpj := lpad(p_cnpjraiz, 8,0) || '/' || lpad(p_cnpjfilial, 4,0) || '-' || lpad(p_cnpjdv, 2, 0);


   return vv_retorna_cnpj;
   
END fkg_mask_cnpj;

function fkg_dominio( en_dominio dominio.dominio%type
                    , en_vlr     dominio.vlr%type
                    ) return varchar2 is 
                    
   vv_dominio varchar2(60);

BEGIN

   select do.descr
     into vv_dominio
     from dominio do 
    where do.dominio = en_dominio
      and do.vlr     = en_vlr; 
   

         
   return vv_dominio;
 

end fkg_dominio;
   
end pk_coorp_padutil;
/
