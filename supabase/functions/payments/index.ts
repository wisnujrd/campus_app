// KampusOne · server side of the tuition checkout, with a simulated gateway.
//
// The app may only read its own bills and payments (RLS). This function holds
// the service role. It takes the caller from the JWT, requires an active
// student who owns the bill, and then starts, checks, cancels or, in the
// sandbox only, settles a transaction. It writes through the grants of
// migration 20261216000005 alone: insert of chosen columns of payments, and
// public.apply_verified_payment for every final outcome, which also stamps the
// bill as paid and notifies the student. Replies carry a stable error code,
// never database text.
//
// Runtime env: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY and SUPABASE_ANON_KEY.
// PAYMENT_SANDBOX=true enables the "simulate" action; without it, 403.
//
// Request: POST {"action": "info" | "start" | "check" | "cancel" | "simulate",
//   "bill_id", "method": "va" | "qris", "checkout_key", "payment_id",
//   "outcome": "success" | "failed"}
// Reply: {"sandbox": bool, "payment"?: {...}} or {"sandbox": bool, "error"}.

type Row = Record<string, unknown>;

interface Payment {
  id: string;
  bill_id: string;
  amount_rp: number;
  method: string;
  status: string;
  gateway_reference: string | null;
  created_at: string;
  expires_at: string;
  finished_at: string | null;
}

interface Bill {
  id: string;
  amount_rp: number;
  paid_at: string | null;
}

const url = Deno.env.get('SUPABASE_URL') ?? '';
const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
const anonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? serviceKey;
const sandbox = Deno.env.get('PAYMENT_SANDBOX') === 'true';

/** How long a checkout stays payable. */
const checkoutMinutes = 15;
const fields =
  'id,bill_id,amount_rp,method,status,gateway_reference,created_at,expires_at,finished_at';
const uuidPattern =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

/** A refusal the caller may see: an HTTP status and a stable code. */
class Refusal extends Error {
  constructor(readonly status: number, readonly code: string) {
    super(code);
  }
}

function reply(status: number, body: Row = {}): Response {
  return new Response(JSON.stringify({ ...body, sandbox }), {
    status,
    headers: { ...cors, 'Content-Type': 'application/json' },
  });
}

/** PostgREST as the service role. Paths only hold validated UUIDs. */
async function rest(path: string, init: RequestInit = {}): Promise<Response> {
  const headers = new Headers(init.headers);
  headers.set('apikey', serviceKey);
  headers.set('Authorization', `Bearer ${serviceKey}`);
  headers.set('Content-Type', 'application/json');
  return await fetch(`${url}/rest/v1/${path}`, { ...init, headers });
}

async function select<T>(path: string): Promise<T[]> {
  const response = await rest(path);
  if (!response.ok) {
    await response.body?.cancel();
    throw new Error(`select failed with ${response.status}`);
  }
  return (await response.json()) as T[];
}

/** The caller's user id, from a session that Auth still accepts. */
async function caller(request: Request): Promise<string> {
  const header = request.headers.get('Authorization') ?? '';
  const token = /^Bearer\s+(\S+)$/i.exec(header)?.[1];
  if (!token) throw new Refusal(401, 'unauthorized');
  const response = await fetch(`${url}/auth/v1/user`, {
    headers: { apikey: anonKey, Authorization: `Bearer ${token}` },
  });
  if (!response.ok) {
    await response.body?.cancel();
    throw new Refusal(401, 'unauthorized');
  }
  const user = (await response.json()) as Row;
  if (typeof user.id !== 'string' || !uuidPattern.test(user.id)) {
    throw new Refusal(401, 'unauthorized');
  }
  return user.id;
}

/** Only an active student with a student record may pay. */
async function requireStudent(id: string): Promise<void> {
  const [profiles, students] = await Promise.all([
    select<{ role: string; active: boolean }>(
      `profiles?id=eq.${id}&select=role,active`,
    ),
    select<{ id: string }>(`students?id=eq.${id}&select=id`),
  ]);
  const profile = profiles[0];
  if (
    !profile || profile.role !== 'student' || profile.active !== true ||
    students.length !== 1
  ) {
    throw new Refusal(403, 'forbidden');
  }
}

async function readBody(request: Request): Promise<Row> {
  const text = await request.text();
  if (text.length <= 4096) {
    try {
      const value = JSON.parse(text);
      if (value && typeof value === 'object' && !Array.isArray(value)) {
        return value as Row;
      }
    } catch {
      // Answered below.
    }
  }
  throw new Refusal(400, 'invalid_request');
}

function uuid(value: unknown): string {
  if (typeof value === 'string' && uuidPattern.test(value)) {
    return value.toLowerCase();
  }
  throw new Refusal(400, 'invalid_request');
}

/** A unique, plainly simulated reference that cannot receive money. */
function reference(method: string): string {
  const bytes = crypto.getRandomValues(new Uint8Array(10));
  const digits = Array.from(bytes, (b) => (b % 100).toString().padStart(2, '0'))
    .join('');
  return method === 'va' ? `SIM-VA-${digits}` : `SIM-QRIS-${digits}`;
}

const lapsed = (payment: Payment) =>
  Date.now() >= Date.parse(payment.expires_at);

/**
 * Records a final outcome through apply_verified_payment. "final": another
 * outcome was recorded first. "refused": the database rejects the transition,
 * for example because by its clock the deadline has passed, or not yet.
 */
async function record(
  payment: string,
  event: string,
  outcome: string,
): Promise<'recorded' | 'final' | 'refused'> {
  const response = await rest('rpc/apply_verified_payment', {
    method: 'POST',
    body: JSON.stringify({ target_payment: payment, event_key: event, outcome }),
  });
  if (response.ok) {
    await response.body?.cancel();
    return 'recorded';
  }
  const error = (await response.json().catch(() => ({}))) as Row;
  if (error.code === '23514') {
    return error.message === 'payment_already_final' ? 'final' : 'refused';
  }
  throw new Error(
    `apply_verified_payment failed with ${response.status} ${error.code ?? ''}`,
  );
}

async function expire(payment: Payment): Promise<void> {
  await record(payment.id, `expire:${payment.id}`, 'expired');
}

async function byId(id: string): Promise<Payment | undefined> {
  const [payment] = await select<Payment>(`payments?id=eq.${id}&select=${fields}`);
  return payment;
}

/** The transaction as the gateway sees it now: a pending one past its
 * deadline is recorded as expired first. */
async function current(payment: Payment): Promise<Payment> {
  if (payment.status !== 'pending' || !lapsed(payment)) return payment;
  await expire(payment);
  return (await byId(payment.id)) ?? payment;
}

/** The student's transaction, or not_found, also for another student's. */
async function ownPayment(id: string, student: string): Promise<Payment> {
  const [row] = await select<Payment & { bills?: unknown }>(
    `payments?id=eq.${id}&bills.student_id=eq.${student}` +
      `&select=${fields},bills!inner(student_id)`,
  );
  if (!row) throw new Refusal(404, 'not_found');
  const { bills: _owner, ...payment } = row;
  return payment;
}

async function billPaid(bill: string): Promise<boolean> {
  const [row] = await select<Bill>(`bills?id=eq.${bill}&select=id,amount_rp,paid_at`);
  return Boolean(row?.paid_at);
}

/** The transaction an earlier request with this key created, if any. A key
 * names one checkout, so reusing it for another bill or method is refused. */
async function byKey(
  key: string,
  bill: Bill,
  method: string,
): Promise<Payment | undefined> {
  const [earlier] = await select<Payment>(
    `payments?checkout_key=eq.${key}&select=${fields}`,
  );
  if (!earlier) return undefined;
  if (earlier.bill_id !== bill.id || earlier.method !== method) {
    throw new Refusal(409, 'idempotency_conflict');
  }
  return await current(earlier);
}

/** The bill's pending transaction while it can still be paid. A lapsed one
 * is recorded as expired, so that a new checkout may start. */
async function livePending(bill: string): Promise<Payment | undefined> {
  const [pending] = await select<Payment>(
    `payments?bill_id=eq.${bill}&status=eq.pending&select=${fields}`,
  );
  if (!pending) return undefined;
  const now = await current(pending);
  return now.status === 'pending' ? now : undefined;
}

async function start(student: string, body: Row): Promise<Response> {
  const billId = uuid(body.bill_id);
  const key = uuid(body.checkout_key);
  const method = body.method;
  if (method !== 'va' && method !== 'qris') {
    throw new Refusal(400, 'invalid_request');
  }
  // The amount comes from the bill; the request carries none.
  const [bill] = await select<Bill>(
    `bills?id=eq.${billId}&student_id=eq.${student}&select=id,amount_rp,paid_at`,
  );
  if (!bill) throw new Refusal(404, 'not_found');
  const replay = await byKey(key, bill, method);
  if (replay) return reply(200, { payment: replay });
  if (bill.paid_at) throw new Refusal(409, 'bill_paid');
  const live = await livePending(bill.id);
  if (live) return reply(200, { payment: live });
  for (let attempt = 0; attempt < 3; attempt++) {
    const response = await rest(`payments?select=${fields}`, {
      method: 'POST',
      headers: { Prefer: 'return=representation' },
      body: JSON.stringify({
        bill_id: bill.id,
        amount_rp: bill.amount_rp,
        method,
        checkout_key: key,
        gateway_reference: reference(method),
        expires_at: new Date(Date.now() + checkoutMinutes * 60_000)
          .toISOString(),
      }),
    });
    if (response.ok) {
      const [created] = (await response.json()) as Payment[];
      return reply(201, { payment: created });
    }
    const error = (await response.json().catch(() => ({}))) as Row;
    if (error.code !== '23505') {
      throw new Error(`insert failed with ${response.status} ${error.code ?? ''}`);
    }
    // A concurrent request won: the same key, or another live transaction
    // for this bill. A clash of references is simply tried again.
    const winner = (await byKey(key, bill, method)) ?? (await livePending(bill.id));
    if (winner) return reply(200, { payment: winner });
    if (await billPaid(bill.id)) throw new Refusal(409, 'bill_paid');
  }
  throw new Error('insert kept clashing');
}

async function check(student: string, body: Row): Promise<Response> {
  const payment = await ownPayment(uuid(body.payment_id), student);
  return reply(200, { payment: await current(payment) });
}

/** Records a final outcome for the student's pending transaction. Asking for
 * the outcome it already has returns the transaction unchanged. */
async function finish(
  student: string,
  id: string,
  outcome: string,
  event: string,
): Promise<Response> {
  let payment = await current(await ownPayment(id, student));
  if (payment.status === 'pending') {
    if ((await record(id, event, outcome)) === 'refused') {
      if (outcome === 'success' && (await billPaid(payment.bill_id))) {
        throw new Refusal(409, 'bill_paid');
      }
      // By the database clock the deadline has passed.
      await expire(payment);
    }
    payment = await ownPayment(id, student);
  }
  if (payment.status === outcome) return reply(200, { payment });
  if (payment.status === 'expired') throw new Refusal(409, 'payment_expired');
  throw new Refusal(
    409,
    payment.status === 'pending' ? 'invalid_transition' : 'payment_final',
  );
}

async function cancel(student: string, body: Row): Promise<Response> {
  const id = uuid(body.payment_id);
  return await finish(student, id, 'cancelled', `cancel:${id}`);
}

async function simulate(student: string, body: Row): Promise<Response> {
  if (!sandbox) throw new Refusal(403, 'sandbox_disabled');
  const id = uuid(body.payment_id);
  const outcome = body.outcome;
  if (outcome !== 'success' && outcome !== 'failed') {
    throw new Refusal(400, 'invalid_request');
  }
  return await finish(student, id, outcome, `sandbox:${id}:${outcome}`);
}

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') {
    return new Response('ok', { headers: cors });
  }
  try {
    if (request.method !== 'POST') throw new Refusal(405, 'method_not_allowed');
    if (!url || !serviceKey) throw new Error('service configuration missing');
    const student = await caller(request);
    await requireStudent(student);
    const body = await readBody(request);
    switch (body.action) {
      case 'info':
        return reply(200);
      case 'start':
        return await start(student, body);
      case 'check':
        return await check(student, body);
      case 'cancel':
        return await cancel(student, body);
      case 'simulate':
        return await simulate(student, body);
      default:
        throw new Refusal(400, 'invalid_request');
    }
  } catch (error) {
    if (error instanceof Refusal) {
      return reply(error.status, { error: error.code });
    }
    // Details stay in the function log; the caller only learns it failed.
    console.error(
      'payments:',
      error instanceof Error ? error.message : 'unknown failure',
    );
    return reply(500, { error: 'server_error' });
  }
});
