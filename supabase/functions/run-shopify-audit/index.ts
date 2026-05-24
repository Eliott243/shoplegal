import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1';
import { corsHeaders } from '../_shared/cors.ts';

interface AuditRequest {
  store_url: string;
  client_id: string;
}

interface Recommendation {
  title: string;
  description: string;
  priority: 'critical' | 'high' | 'medium' | 'low';
  category: string;
}

function normalizeStoreUrl(input: string): string {
  let url = input.trim();
  if (!url.startsWith('http://') && !url.startsWith('https://')) {
    url = `https://${url}`;
  }
  return url.replace(/\/$/, '');
}

function recommendationsForScore(score: number): Recommendation[] {
  if (score < 50) {
    return [
      {
        title: 'Compress and lazy-load all images',
        description: 'Reduce image payload and defer offscreen images.',
        priority: 'critical',
        category: 'Performance',
      },
      {
        title: 'Remove unused JavaScript and CSS',
        description: 'Audit theme and apps for render-blocking or unused code.',
        priority: 'critical',
        category: 'Performance',
      },
      {
        title: 'Enable browser caching on your server',
        description: 'Set cache headers for static assets.',
        priority: 'high',
        category: 'Performance',
      },
    ];
  }
  if (score < 90) {
    return [
      {
        title: 'Optimize image formats (use WebP)',
        description: 'Serve modern formats with fallbacks for older browsers.',
        priority: 'high',
        category: 'Performance',
      },
      {
        title: 'Minify CSS and JavaScript files',
        description: 'Reduce file size for theme and app assets.',
        priority: 'medium',
        category: 'Performance',
      },
      {
        title: 'Consider a CDN for static assets',
        description: 'Improve global delivery for scripts, styles, and images.',
        priority: 'medium',
        category: 'Performance',
      },
    ];
  }
  return [
    {
      title: 'Great performance! Monitor regularly',
      description: 'Schedule monthly PageSpeed checks after theme or app changes.',
      priority: 'low',
      category: 'Performance',
    },
    {
      title: 'Consider next-gen image formats',
      description: 'Adopt AVIF/WebP where supported for hero and product images.',
      priority: 'low',
      category: 'Performance',
    },
    {
      title: 'Keep your app list lean',
      description: 'Remove unused Shopify apps that inject scripts.',
      priority: 'low',
      category: 'Performance',
    },
  ];
}

function auditDisplay(
  audits: Record<string, { displayValue?: string }> | undefined,
  id: string,
): string | null {
  const value = audits?.[id]?.displayValue;
  return value && value.length > 0 ? value : null;
}

async function runPageSpeed(storeUrl: string) {
  const apiUrl = new URL('https://www.googleapis.com/pagespeedonline/v5/runPagespeed');
  apiUrl.searchParams.set('url', storeUrl);
  apiUrl.searchParams.set('strategy', 'mobile');
  apiUrl.searchParams.set('category', 'performance');

  const res = await fetch(apiUrl.toString(), {
    signal: AbortSignal.timeout(90000),
  });

  if (!res.ok) {
    throw new Error('Could not reach this store. Check the URL and try again.');
  }

  const data = await res.json();

  if (data.error) {
    throw new Error('Could not reach this store. Check the URL and try again.');
  }

  const lighthouse = data.lighthouseResult;
  if (!lighthouse) {
    throw new Error('Could not reach this store. Check the URL and try again.');
  }

  const perfScoreRaw = lighthouse.categories?.performance?.score;
  if (perfScoreRaw == null) {
    throw new Error('Could not reach this store. Check the URL and try again.');
  }

  const performanceScore = Math.round(Number(perfScoreRaw) * 100);
  const audits = lighthouse.audits as Record<string, { displayValue?: string }> | undefined;

  return {
    performanceScore,
    fcp: auditDisplay(audits, 'first-contentful-paint'),
    lcp: auditDisplay(audits, 'largest-contentful-paint'),
    tbt: auditDisplay(audits, 'total-blocking-time'),
    speedIndex: auditDisplay(audits, 'speed-index'),
  };
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get('Authorization');
    if (!authHeader) {
      return new Response(JSON.stringify({ error: 'Unauthorized' }), {
        status: 401,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    const supabase = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_ANON_KEY') ?? '',
      { global: { headers: { Authorization: authHeader } } },
    );

    const { data: { user }, error: userError } = await supabase.auth.getUser();
    if (userError || !user) {
      return new Response(JSON.stringify({ error: 'Invalid session' }), {
        status: 401,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    const { data: subOk } = await supabase.rpc('has_active_subscription');
    if (!subOk) {
      return new Response(
        JSON.stringify({ error: 'Active subscription required' }),
        { status: 403, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const body: AuditRequest = await req.json();
    if (!body.store_url || body.store_url.length > 500) {
      return new Response(JSON.stringify({ error: 'Invalid store_url' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    if (!body.client_id) {
      return new Response(JSON.stringify({ error: 'Client is required' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    const storeUrl = normalizeStoreUrl(body.store_url);

    const { data: clientRow, error: clientError } = await supabase
      .from('clients')
      .select('id')
      .eq('id', body.client_id)
      .eq('user_id', user.id)
      .maybeSingle();

    if (clientError || !clientRow) {
      return new Response(JSON.stringify({ error: 'Client not found' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    const { data: audit, error: auditInsertError } = await supabase
      .from('audits')
      .insert({
        user_id: user.id,
        client_id: body.client_id,
        store_url: storeUrl,
        status: 'running',
        started_at: new Date().toISOString(),
      })
      .select()
      .single();

    if (auditInsertError || !audit) {
      throw auditInsertError ?? new Error('Failed to create audit');
    }

    let metrics;
    try {
      metrics = await runPageSpeed(storeUrl);
    } catch (pageSpeedError) {
      const message = pageSpeedError instanceof Error
        ? pageSpeedError.message
        : 'Could not reach this store. Check the URL and try again.';

      await supabase.from('audits').update({
        status: 'failed',
        error_message: message,
        completed_at: new Date().toISOString(),
      }).eq('id', audit.id);

      return new Response(JSON.stringify({ error: message }), {
        status: 422,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    const recommendations = recommendationsForScore(metrics.performanceScore);
    const summary = `PageSpeed mobile performance: ${metrics.performanceScore}/100 for ${storeUrl}.`;

    await supabase.from('audits').update({
      status: 'completed',
      overall_score: metrics.performanceScore,
      speed_score: metrics.performanceScore,
      seo_score: null,
      ux_score: null,
      conversion_score: null,
      mobile_score: metrics.performanceScore,
      fcp: metrics.fcp,
      lcp: metrics.lcp,
      tbt: metrics.tbt,
      speed_index: metrics.speedIndex,
      completed_at: new Date().toISOString(),
    }).eq('id', audit.id);

    await supabase.from('audit_reports').insert({
      user_id: user.id,
      audit_id: audit.id,
      summary,
      recommendations,
      raw_analysis: metrics,
    });

    await supabase.from('activity_logs').insert({
      user_id: user.id,
      action: 'audit.completed',
      resource_type: 'audit',
      resource_id: audit.id,
      metadata: {
        store_url: storeUrl,
        overall_score: metrics.performanceScore,
        client_id: body.client_id,
      },
    });

    const serviceClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
    );
    await serviceClient.rpc('increment_audit_usage', { p_user_id: user.id }).catch(() => {});

    const { data: fullAudit } = await supabase
      .from('audits')
      .select('*, audit_reports(*)')
      .eq('id', audit.id)
      .single();

    return new Response(JSON.stringify({ audit: fullAudit }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  } catch (e) {
    const message = e instanceof Error ? e.message : 'Audit failed';
    return new Response(JSON.stringify({ error: message }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
});
