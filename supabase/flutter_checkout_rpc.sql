-- Additive, restricted Flutter checkout entry point for this project's existing schema.
-- Calls the existing create_order_with_reservation function while deriving user_id only
-- from the current authenticated session (never accepts a client-supplied user id).
create or replace function public.create_flutter_order(
  p_items jsonb,
  p_customer_name text,
  p_customer_phone text,
  p_customer_whatsapp text,
  p_delivery_method text,
  p_region text default null,
  p_city text default null,
  p_address text default null,
  p_landmark text default null,
  p_notes text default null
) returns jsonb
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_item jsonb;
  v_quantity integer;
begin
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) < 1 or jsonb_array_length(p_items) > 5 then
    raise exception 'Cart must contain between one and five items';
  end if;
  if length(trim(coalesce(p_customer_name, ''))) < 2 then
    raise exception 'Enter a valid customer name';
  end if;
  if length(regexp_replace(coalesce(p_customer_phone, ''), '[^0-9]', '', 'g')) < 8
     or length(regexp_replace(coalesce(p_customer_phone, ''), '[^0-9]', '', 'g')) > 15 then
    raise exception 'Enter a valid contact number';
  end if;
  if p_delivery_method not in ('delivery', 'pickup') then
    raise exception 'Invalid fulfilment method';
  end if;
  if p_delivery_method = 'delivery' and (
    length(trim(coalesce(p_region, ''))) = 0 or
    length(trim(coalesce(p_city, ''))) = 0 or
    length(trim(coalesce(p_address, ''))) = 0
  ) then
    raise exception 'Delivery region, town and address are required';
  end if;

  for v_item in select value from jsonb_array_elements(p_items) loop
    begin
      v_quantity := (v_item->>'quantity')::integer;
    exception when others then
      raise exception 'Invalid item quantity';
    end;
    if v_quantity < 1 or v_quantity > 10 or coalesce(v_item->>'variant_id', '') = '' then
      raise exception 'Invalid item variant or quantity';
    end if;
  end loop;

  return public.create_order_with_reservation(
    p_items,
    trim(p_customer_name),
    trim(p_customer_phone),
    nullif(trim(coalesce(p_customer_whatsapp, '')), ''),
    p_delivery_method,
    null,
    nullif(trim(coalesce(p_region, '')), ''),
    nullif(trim(coalesce(p_city, '')), ''),
    nullif(trim(coalesce(p_address, '')), ''),
    nullif(trim(coalesce(p_landmark, '')), ''),
    nullif(trim(coalesce(p_notes, '')), ''),
    auth.uid(),
    'flutter_storefront'
  );
end;
$function$;

revoke all on function public.create_flutter_order(jsonb,text,text,text,text,text,text,text,text,text) from public;
grant execute on function public.create_flutter_order(jsonb,text,text,text,text,text,text,text,text,text) to anon, authenticated;
