-- Apply after supabase/schema.sql. Public checkout snapshots price/description and checks stock atomically.
create or replace function public.place_order(
  p_product_id uuid, p_size int, p_color text, p_quantity int,
  p_customer_name text, p_phone text, p_fulfilment text,
  p_region text default null, p_town text default null, p_address text default null
) returns jsonb
language plpgsql security definer set search_path = public
as $$
declare
  v_product products%rowtype;
  v_variant variants%rowtype;
  v_order_id uuid;
  v_reference text;
begin
  if p_quantity < 1 or p_quantity > 20 then raise exception 'Invalid quantity'; end if;
  if length(trim(p_customer_name)) < 2 or length(trim(p_phone)) < 7 then raise exception 'Valid customer name and phone are required'; end if;
  if p_fulfilment not in ('delivery','pickup') then raise exception 'Invalid fulfilment method'; end if;
  if p_fulfilment = 'delivery' and (coalesce(trim(p_town),'') = '' or coalesce(trim(p_address),'') = '') then raise exception 'Delivery town and address are required'; end if;
  select * into v_product from products where id = p_product_id and status = 'active' for share;
  if not found then raise exception 'Product is not available'; end if;
  select * into v_variant from variants where product_id = p_product_id and size = p_size and lower(color) = lower(trim(p_color)) for update;
  if not found or v_variant.stock < p_quantity then raise exception 'Selected size or colour is unavailable'; end if;
  v_reference := 'PR-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,9));
  insert into orders(reference,customer_name,phone,fulfilment,region,town,address,subtotal,total,status)
    values(v_reference,trim(p_customer_name),trim(p_phone),p_fulfilment,p_region,p_town,p_address,v_product.price*p_quantity,v_product.price*p_quantity,'awaiting_whatsapp_confirmation')
    returning id into v_order_id;
  insert into order_items(order_id,product_id,variant_id,product_name,color,size,quantity,unit_price,line_total)
    values(v_order_id,v_product.id,v_variant.id,v_product.name,v_variant.color,p_size,p_quantity,v_product.price,v_product.price*p_quantity);
  return jsonb_build_object('id',v_order_id,'reference',v_reference,'status','awaiting_whatsapp_confirmation','price',v_product.price);
end;
$$;
revoke all on function public.place_order(uuid,int,text,int,text,text,text,text,text,text) from public;
grant execute on function public.place_order(uuid,int,text,int,text,text,text,text,text,text) to anon, authenticated;
