// Builds the editable customer deck (.pptx) for an approved business review.
//
// The request carries only customer-facing content: the schema below has no field for internal
// data, and unknown fields are ignored. Nothing is sent to any outside service.
import { createClient } from 'npm:@supabase/supabase-js@2';
import PptxGenJS from 'npm:pptxgenjs@3.12.0';

interface Chart {
  title: string;
  type: 'bar' | 'line';
  labels: string[];
  values: number[];
  format: string;
}

interface Slide {
  title: string;
  bullets: string[];
  chart?: Chart;
}

interface Deck {
  customerName: string;
  preparedBy: string;
  date: string;
  asOf: string;
  slides: Slide[];
}

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

const staffRoles = ['account_manager', 'head_of_cs'];

const fail = (status: number, error: string) =>
  new Response(JSON.stringify({ error }), {
    status,
    headers: { ...cors, 'Content-Type': 'application/json' },
  });

async function isStaff(request: Request): Promise<boolean> {
  const token = request.headers.get('Authorization')?.replace(/^Bearer /, '');
  if (!token) return false;
  const client = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_ANON_KEY')!);
  const { data } = await client.auth.getUser(token);
  return staffRoles.includes(data.user?.app_metadata?.role);
}

const isText = (value: unknown): value is string => typeof value === 'string';

function isDeck(value: unknown): value is Deck {
  const deck = value as Deck;
  return !!deck && [deck.customerName, deck.preparedBy, deck.date, deck.asOf].every(isText) &&
    Array.isArray(deck.slides) && deck.slides.length <= 30 &&
    deck.slides.every((slide) =>
      isText(slide.title) && Array.isArray(slide.bullets) && slide.bullets.every(isText) &&
      (!slide.chart ||
        (Array.isArray(slide.chart.labels) && Array.isArray(slide.chart.values) &&
          slide.chart.labels.length === slide.chart.values.length))
    );
}

const dark = '151517';
const accent = 'FC5D19';
const grey = '6B6E76';

async function build(deck: Deck): Promise<Uint8Array> {
  const pptx = new PptxGenJS();
  pptx.layout = 'LAYOUT_16x9'; // 10 x 5.625 inches
  pptx.title = `Business review: ${deck.customerName}`;
  pptx.author = deck.preparedBy;
  pptx.company = 'Ledgerline';

  const cover = pptx.addSlide();
  cover.background = { color: dark };
  cover.addText('Business review', { x: 0.6, y: 1.4, w: 8.8, h: 0.5, color: accent, fontSize: 18 });
  cover.addText(deck.customerName, {
    x: 0.6, y: 1.95, w: 8.8, h: 1, color: 'FFFFFF', fontSize: 36, bold: true, fit: 'shrink',
  });
  cover.addText(`${deck.preparedBy}, Ledgerline · ${deck.date}`, {
    x: 0.6, y: 3.2, w: 8.8, h: 0.4, color: 'FFFFFF', fontSize: 14,
  });

  for (const content of deck.slides) {
    const slide = pptx.addSlide();
    slide.addText(content.title, {
      x: 0.5, y: 0.3, w: 9, h: 0.6, fontSize: 26, bold: true, color: dark,
    });
    const chart = content.chart;
    if (content.bullets.length > 0) {
      slide.addText(
        content.bullets.map((text) => ({ text, options: { bullet: true, breakLine: true } })),
        {
          x: 0.5, y: 1.05, w: 9, h: chart ? 1.5 : 3.9, fontSize: chart ? 13 : 15, color: dark,
          valign: 'top', fit: 'shrink', paraSpaceAfter: 6,
        },
      );
    }
    if (chart && chart.labels.length > 1) {
      slide.addChart(
        chart.type === 'bar' ? pptx.ChartType.bar : pptx.ChartType.line,
        [{ name: chart.title, labels: chart.labels, values: chart.values }],
        {
          x: 0.5, y: 2.65, w: 9, h: 2.45, chartColors: [accent], showTitle: true,
          title: chart.title, titleFontSize: 12, titleColor: grey, catAxisLabelFontSize: 9,
          valAxisLabelFontSize: 9, valAxisLabelFormatCode: chart.format, valAxisMinVal: 0,
          showLegend: false,
        },
      );
    }
    slide.addText(`Figures from Ledgerline records as of ${deck.asOf}.`, {
      x: 0.5, y: 5.2, w: 9, h: 0.3, fontSize: 9, color: grey,
    });
  }

  return await pptx.write({ outputType: 'uint8array' }) as Uint8Array;
}

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (request.method !== 'POST') return fail(405, 'POST only');
  if (!await isStaff(request)) return fail(403, 'Customer Success staff only');

  const deck = await request.json().catch(() => null);
  if (!isDeck(deck)) return fail(400, 'Invalid deck');

  return new Response(await build(deck), {
    headers: { ...cors, 'Content-Type': 'application/octet-stream' },
  });
});
