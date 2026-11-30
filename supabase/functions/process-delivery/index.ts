// process-delivery — staff (owner/admin) OR internal service-role invocation.
import { handleOptions } from '../_shared/cors.ts';
import { adminClient, resolveCaller, writeAudit } from '../_shared/supabase.ts';
import {
  badRequest,
  clientIp,
  forbidden,
  json,
  notFound,
  readJson,
  serverError,
  unauthorized,
} from '../_shared/util.ts';

interface Body {
  order_id?: string;
  order_item_id?: string;
}

interface OrderRow {
  id: string;
  order_code: string;
  customer_email: string | null;
  status: string | null;
}

interface OrderItemRow {
  id: string;
  order_id: string;
  product_id: string | null;
  product_name: string | null;
  variant_name: string | null;
}

interface ProductRow {
  id: string;
  name: string;
  auto_delivery: boolean;
}

Deno.serve(async (req) => {
  const preflight = handleOptions(req);
  if (preflight) return preflight;

  try {
    const body = await readJson<Body>(req);
    if (!body?.order_id && !body?.order_item_id) {
      return badRequest('order_id or order_item_id is required');
    }

    const admin = adminClient();

    // Authorise: internal service-role call, or an owner/admin staff caller.
    const authHeader = req.headers.get('Authorization') ?? '';
    const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
    const isInternal = serviceKey !== '' && authHeader === `Bearer ${serviceKey}`;
    let actorId: string | null = null;
    let actorEmail: string | null = null;
    if (!isInternal) {
      const caller = await resolveCaller(req);
      if (!caller) return unauthorized('Authentication required');
      if (caller.role !== 'owner' && caller.role !== 'admin') {
        return forbidden('Only staff can process deliveries');
      }
      actorId = caller.id;
      actorEmail = caller.email;
    }

    let orderId = body.order_id ?? '';
    if (!orderId && body.order_item_id) {
      const { data: item } = await admin
        .from('order_items')
        .select('order_id')
        .eq('id', body.order_item_id)
        .maybeSingle();
      if (!item) return notFound('Order item not found');
      orderId = item.order_id as string;
    }

    const { data: order, error: orderErr } = await admin
      .from('orders')
      .select('id, order_code, customer_email, status')
      .eq('id', orderId)
      .maybeSingle();
    if (orderErr) return serverError(orderErr.message);
    if (!order) return notFound('Order not found');
    const typedOrder = order as OrderRow;

    // Load order items + product auto_delivery flags.
    const { data: items } = await admin
      .from('order_items')
      .select('id, order_id, product_id, product_name, variant_name')
      .eq('order_id', typedOrder.id);
    const orderItems = (items ?? []) as OrderItemRow[];

    const productIds = Array.from(
      new Set(orderItems.map((i) => i.product_id).filter((v): v is string => !!v)),
    );
    const { data: products } = productIds.length
      ? await admin.from('products').select('id, name, auto_delivery').in('id', productIds)
      : { data: [] as ProductRow[] };
    const productMap = new Map((products ?? []).map((p) => [p.id as string, p as ProductRow]));

    // Existing deliveries (for idempotency).
    const { data: existing } = await admin
      .from('deliveries')
      .select('order_item_id, status')
      .eq('order_id', typedOrder.id);
    const deliveredItemIds = new Set(
      (existing ?? []).filter((d) => d.status === 'sent').map((d) => d.order_item_id as string),
    );

    let delivered = 0;
    let skipped = 0;

    // This function NEVER fabricates delivery content. Real keys/content are
    // supplied by staff (staffSaveDeliveries) or an external stock integration;
    // an auto-delivery item without genuine content is left untouched so staff
    // can fulfil it manually instead of a placeholder being sent to the buyer.
    for (const item of orderItems) {
      const product = item.product_id ? productMap.get(item.product_id) : undefined;
      if (!product?.auto_delivery) continue;
      skipped++;
    }

    // Move the order through 'processing' -> 'completed' once all auto items sent.
    const autoItemIds = orderItems
      .filter((i) => {
        const p = i.product_id ? productMap.get(i.product_id) : undefined;
        return !!p?.auto_delivery;
      })
      .map((i) => i.id);

    let finalStatus = typedOrder.status ?? 'pending';
    if (autoItemIds.length > 0 && autoItemIds.every((id) => deliveredItemIds.has(id))) {
      const completedAt = new Date().toISOString();
      await admin
        .from('orders')
        .update({ status: 'completed', completed_at: completedAt, updated_at: completedAt })
        .eq('id', typedOrder.id);
      finalStatus = 'completed';
    } else if (autoItemIds.length > 0 && typedOrder.status !== 'completed') {
      await admin
        .from('orders')
        .update({ status: 'processing', updated_at: new Date().toISOString() })
        .eq('id', typedOrder.id);
      finalStatus = 'processing';
    }

    await writeAudit({
      actor_id: actorId,
      actor_email: actorEmail ?? (isInternal ? 'system' : null),
      action: 'process_delivery',
      entity_type: 'orders',
      entity_id: typedOrder.id,
      details: { order_code: typedOrder.order_code, delivered, skipped },
      ip_address: clientIp(req),
      user_agent: req.headers.get('user-agent'),
    });

    return json({
      order_id: typedOrder.id,
      order_code: typedOrder.order_code,
      delivered,
      skipped,
      status: finalStatus,
    });
  } catch (err) {
    return serverError(err instanceof Error ? err.message : 'Unexpected error');
  }
});
