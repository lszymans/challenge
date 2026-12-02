// Asks Claude to draft ticket themes, the internal "watch out for" line and a meeting agenda.
//
// Anthropic has no data processing agreement with Ledgerline, so only categories, counts, dates,
// usage figures and the customer ID may leave. This function is the gate: it accepts exactly the
// shape below, where every string is a date, a customer ID or a value from a fixed list, so no
// free text, name, contact detail or amount can pass, whatever the client sends.
import Anthropic from 'npm:@anthropic-ai/sdk@1.16.0';
import { createClient } from 'npm:@supabase/supabase-js@2';

type Check = (value: unknown) => boolean;

const int: Check = (v) => Number.isInteger(v) && (v as number) >= 0 && (v as number) < 100000;
const num: Check = (v) => typeof v === 'number' && v >= 0 && v < 10000;
const bool: Check = (v) => typeof v === 'boolean';
const match = (pattern: RegExp): Check => (v) => typeof v === 'string' && pattern.test(v);
const date = match(/^\d{4}-\d{2}-\d{2}$/);
const month = match(/^\d{4}-\d{2}$/);
const oneOf = (...values: string[]): Check => (v) => values.includes(v as string);
const nullable = (check: Check): Check => (v) => v === null || check(v);
const list = (check: Check, max = 200): Check => (v) =>
  Array.isArray(v) && v.length <= max && v.every(check);
// Exact keys: an extra field rejects the whole request.
const object = (shape: Record<string, Check>): Check => (v) =>
  typeof v === 'object' && v !== null && !Array.isArray(v) &&
  Object.keys(v).length === Object.keys(shape).length &&
  Object.entries(shape).every(([key, check]) =>
    Object.hasOwn(v, key) && check((v as Record<string, unknown>)[key])
  );

const isSummary = object({
  customerId: match(/^C\d{4}$/),
  plan: oneOf('Core', 'Growth', 'Enterprise', 'Unknown'),
  asOf: date,
  renewalDate: nullable(date),
  seatsLicensed: int,
  usage: list(
    object({ month, seatsLicensed: int, activeUsers: int, logins: int, invoicesSent: int }),
    18,
  ),
  features: object({
    retainers: bool,
    milestones: bool,
    clientPortal: bool,
    accountingIntegration: bool,
  }),
  tickets: object({
    total: int,
    unresolved: int,
    byMonth: list(
      object({
        month,
        category: oneOf('How-to', 'Billing', 'Bug', 'Account change', 'Uncategorised', 'Other'),
        priority: oneOf('low', 'normal', 'high', 'urgent', 'other'),
        count: int,
      }),
    ),
    signals: list(
      object({
        signal: oneOf('cancellation', 'legal', 'dataExposure', 'chargeback', 'ownershipChange'),
        date,
      }),
    ),
    featureRequests: list(
      object({
        feature: oneOf('sso', 'api', 'multiEntity', 'retainers', 'milestones', 'seats', 'upgrade'),
        date,
      }),
    ),
    medianFirstResponseHours: nullable(num),
    missedResponseCommitment: int,
    csatRatings: list(int),
  }),
  billing: object({
    pastDueInvoices: int,
    oldestPastDueDays: nullable(int),
    possibleUnappliedPayments: int,
  }),
  nps: list(object({ date, score: int }), 40),
});

const system = `You help a Ledgerline Account Manager prepare a business review for a customer.
Ledgerline sells billing software to professional services firms.

You receive only aggregated, anonymised data: no names, no ticket text, no contact details and no
amounts of money. The customer is identified by an ID.

Write:
- ticketThemes: up to 4 short statements about what support contact has been about, using only the
  categories, counts, priorities, dates and signals given. You have not read any ticket, so never
  describe a specific problem, cause or quote. With no tickets, return an empty list. A median
  first response of 0 hours only means replies came before business hours began: leave it out.
- watchOut: a short list for the Account Manager only, of the risks in the data, most urgent
  first. One risk per entry, at most 15 words each, without numbering or bullet characters.
  Check each of these and include every one that applies:
  1. a cancellation, legal, data exposure, chargeback or ownership change signal (they come from
     keyword matching, so say they need checking);
  2. pastDueInvoices above 0 (unconfirmed records: say "confirm with Finance");
  3. a latest NPS score of 6 or lower (state the score);
  4. missedResponseCommitment above 0 (state the number; the figure is approximate);
  5. a 1 in csatRatings (state how many 1-star ratings there are);
  6. falling active users, or active users well below licensed seats;
  7. a renewal within 90 days of asOf.
  Mention Finance, invoices or payments only if pastDueInvoices or possibleUnappliedPayments is
  above 0. If none of these applies, return one entry saying nothing is flagged in the data.
- agenda: 4 to 6 agenda items the customer will see. Keep them constructive and never mention
  risks, invoices, payments owed, churn, NPS scores, internal signals, response times or response
  commitments or satisfaction ratings. In "features", true means the customer already uses it: only suggest trying a
  feature whose value is false. If all are true, do not suggest new features.

Do not invent facts or figures. Do not include the customer ID in the text.`;

const schema = {
  type: 'object',
  properties: {
    ticketThemes: { type: 'array', items: { type: 'string' } },
    watchOut: { type: 'array', items: { type: 'string' } },
    agenda: { type: 'array', items: { type: 'string' } },
  },
  required: ['ticketThemes', 'watchOut', 'agenda'],
  additionalProperties: false,
};

// Haiku is on trial to see whether its drafts are useful enough (claude-opus-5-5 before).
const model = 'claude-haiku-5-5';

// USD per million tokens (input, output), for prompts up to 100K tokens; the summary is far
// smaller. Unknown models report no cost rather than a guess.
const prices: Record<string, [number, number]> = {
  'claude-haiku-5-5': [0.1, 0.5],
};

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

const reply = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, 'Content-Type': 'application/json' },
  });

// The signed-in staff member and a database client acting as them, or null.
async function staffSession(request: Request) {
  const token = request.headers.get('Authorization')?.replace(/^Bearer /, '');
  if (!token) return null;
  const client = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_ANON_KEY')!, {
    global: { headers: { Authorization: `Bearer ${token}` } },
  });
  const { data } = await client.auth.getUser(token);
  if (!['account_manager', 'head_of_cs'].includes(data.user?.app_metadata?.role)) return null;
  return { client, name: String(data.user!.app_metadata.full_name ?? '') };
}

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (request.method !== 'POST') return reply(405, { error: 'POST only' });
  const session = await staffSession(request);
  if (!session) return reply(403, { error: 'Customer Success staff only' });

  const summary = await request.json().catch(() => null);
  if (!isSummary(summary)) {
    return reply(400, { error: 'Rejected: only the anonymised summary may be sent.' });
  }

  const apiKey = Deno.env.get('ANTHROPIC_API_KEY');
  if (!apiKey) return reply(503, { error: 'AI help is not configured (no API key).' });

  try {
    const client = new Anthropic({ apiKey });
    // No refusal fallback: Haiku does not support it, so a refusal is reported to the AM.
    const response = await client.messages.create({
      model,
      max_tokens: 16000,
      system,
      output_config: { effort: 'medium', format: { type: 'json_schema', schema } },
      messages: [{ role: 'user', content: JSON.stringify(summary) }],
    });

    const price = prices[response.model];
    const { input_tokens: input, output_tokens: output } = response.usage;
    const costUsd = price ? (input * price[0] + output * price[1]) / 1_000_000 : null;
    // Logged before looking at the answer: an unusable answer is billed too.
    const { error: logError } = await session.client.from('ai_usage').insert({
      customer_id: (summary as { customerId: string }).customerId,
      called_by: session.name,
      model: response.model,
      input_tokens: input,
      output_tokens: output,
      cost_usd: costUsd,
    });
    if (logError) console.error('ai_usage insert failed:', logError.code);

    if (response.stop_reason !== 'end_turn') {
      return reply(502, { error: `Claude did not finish (${response.stop_reason}).` });
    }
    const text = response.content.flatMap((b) => b.type === 'text' ? [b.text] : []).join('');
    const draft = JSON.parse(text);

    return reply(200, {
      ...draft,
      model: response.model,
      inputTokens: input,
      outputTokens: output,
      costUsd,
    });
  } catch (error) {
    // The message may echo the request, so only the status is reported.
    const status = error instanceof Anthropic.APIError ? error.status : undefined;
    return reply(502, { error: `Claude request failed${status ? ` (${status})` : ''}.` });
  }
});
