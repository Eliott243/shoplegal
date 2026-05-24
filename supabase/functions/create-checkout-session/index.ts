import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1';
import Stripe from 'https://esm.sh/stripe@17.7.0?target=deno';
import { corsHeaders } from '../_shared/cors.ts';

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  const stripeKey = Deno.env.get('STRIPE_SECRET_KEY');
  if (!stripeKey) {
    return new Response(JSON.stringify({ error: 'Stripe not configured' }), { status: 503 });
  }

  const authHeader = req.headers.get('Authorization');
  if (!authHeader) {
    return new Response(JSON.stringify({ error: 'Unauthorized' }), { status: 401 });
  }

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_ANON_KEY') ?? '',
    { global: { headers: { Authorization: authHeader } } },
  );

  const { data: { user } } = await supabase.auth.getUser();
  if (!user) {
    return new Response(JSON.stringify({ error: 'Invalid session' }), { status: 401 });
  }

  const body = await req.json();
  const { success_url, cancel_url, plan = 'solo' } = body;

  const priceId = plan === 'agency'
    ? Deno.env.get('STRIPE_PRICE_ID_AGENCY') ?? Deno.env.get('STRIPE_PRICE_ID')
    : Deno.env.get('STRIPE_PRICE_ID_SOLO') ?? Deno.env.get('STRIPE_PRICE_ID');

  if (!priceId) {
    return new Response(JSON.stringify({ error: 'Stripe price not configured' }), { status: 503 });
  }

  const stripe = new Stripe(stripeKey, { apiVersion: '2024-12-18.acacia' });

  const { data: sub } = await supabase
    .from('subscriptions')
    .select('stripe_customer_id')
    .eq('user_id', user.id)
    .single();

  let customerId = sub?.stripe_customer_id;

  if (!customerId) {
    const customer = await stripe.customers.create({
      email: user.email,
      metadata: { supabase_user_id: user.id, plan_tier: plan },
    });
    customerId = customer.id;
    await supabase.from('subscriptions').update({
      stripe_customer_id: customerId,
      plan_tier: plan,
    }).eq('user_id', user.id);
  }

  const session = await stripe.checkout.sessions.create({
    customer: customerId,
    mode: 'subscription',
    line_items: [{ price: priceId, quantity: 1 }],
    success_url: success_url ?? `${req.headers.get('origin')}/settings?checkout=success`,
    cancel_url: cancel_url ?? `${req.headers.get('origin')}/pricing`,
    metadata: { supabase_user_id: user.id, plan_tier: plan },
    subscription_data: {
      metadata: { supabase_user_id: user.id, plan_tier: plan },
    },
  });

  await supabase.from('activity_logs').insert({
    user_id: user.id,
    action: 'subscription.checkout_started',
    metadata: { session_id: session.id, plan },
  });

  return new Response(JSON.stringify({ url: session.url }), {
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
});
