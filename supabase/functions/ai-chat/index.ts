import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1';
import { corsHeaders } from '../_shared/cors.ts';

const SHOPIFY_SYSTEM_PROMPT = `You are Shopify Freelancer OS AI — an expert assistant for Shopify freelancers.
You help with: store audits, SEO, product pages, conversion optimization, and actionable client reports.
Be concise, professional, and always propose concrete next steps for Shopify stores.
Never invent store metrics; ask for URL or audit data if missing.`;

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get('Authorization');
    if (!authHeader) {
      return new Response(JSON.stringify({ error: 'Unauthorized' }), { status: 401 });
    }

    const supabase = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_ANON_KEY') ?? '',
      { global: { headers: { Authorization: authHeader } } },
    );

    const { data: { user }, error: userError } = await supabase.auth.getUser();
    if (userError || !user) {
      return new Response(JSON.stringify({ error: 'Invalid session' }), { status: 401 });
    }

    const { data: subOk } = await supabase.rpc('has_active_subscription');
    if (!subOk) {
      return new Response(JSON.stringify({ error: 'Active subscription required' }), {
        status: 403,
      });
    }

    const { conversation_id, message, client_id } = await req.json();
    if (!message || typeof message !== 'string' || message.length > 10000) {
      return new Response(JSON.stringify({ error: 'Invalid message' }), { status: 400 });
    }

    let convId = conversation_id as string | undefined;

    if (!convId) {
      const { data: conv, error: convError } = await supabase
        .from('ai_conversations')
        .insert({
          user_id: user.id,
          client_id: client_id ?? null,
          title: message.slice(0, 60),
        })
        .select()
        .single();
      if (convError || !conv) throw convError ?? new Error('Conversation create failed');
      convId = conv.id;
    }

    await supabase.from('ai_messages').insert({
      user_id: user.id,
      conversation_id: convId,
      role: 'user',
      content: message.trim(),
    });

    const openaiKey = Deno.env.get('OPENAI_API_KEY');
    let assistantContent: string;

    if (openaiKey) {
      const { data: history } = await supabase
        .from('ai_messages')
        .select('role, content')
        .eq('conversation_id', convId)
        .order('created_at', { ascending: true })
        .limit(20);

      const messages = [
        { role: 'system', content: SHOPIFY_SYSTEM_PROMPT },
        ...(history ?? []).map((m: { role: string; content: string }) => ({
          role: m.role === 'assistant' ? 'assistant' : 'user',
          content: m.content,
        })),
      ];

      const openaiRes = await fetch('https://api.openai.com/v1/chat/completions', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${openaiKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          model: Deno.env.get('OPENAI_MODEL') ?? 'gpt-4o-mini',
          messages,
          max_tokens: 1500,
          temperature: 0.4,
        }),
      });

      if (!openaiRes.ok) {
        const errText = await openaiRes.text();
        throw new Error(`OpenAI error: ${errText}`);
      }

      const openaiJson = await openaiRes.json();
      assistantContent = openaiJson.choices?.[0]?.message?.content ??
        'I could not generate a response.';
    } else {
      assistantContent =
        'AI is not configured on the server. Please set OPENAI_API_KEY in Supabase Edge Function secrets.';
    }

    const { data: assistantMsg } = await supabase
      .from('ai_messages')
      .insert({
        user_id: user.id,
        conversation_id: convId,
        role: 'assistant',
        content: assistantContent,
      })
      .select()
      .single();

    await supabase.from('ai_conversations')
      .update({ updated_at: new Date().toISOString() })
      .eq('id', convId);

    await supabase.from('activity_logs').insert({
      user_id: user.id,
      action: 'ai.message_sent',
      resource_type: 'conversation',
      resource_id: convId,
    });

    return new Response(
      JSON.stringify({
        conversation_id: convId,
        message: assistantMsg,
      }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );
  } catch (e) {
    return new Response(JSON.stringify({ error: (e as Error).message }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
});
