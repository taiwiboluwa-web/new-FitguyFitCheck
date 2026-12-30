import { createHmac, timingSafeEqual, randomUUID } from "node:crypto";
import { initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { getFirestore, FieldValue, Timestamp, type DocumentReference, type DocumentData } from "firebase-admin/firestore";
import { getStorage } from "firebase-admin/storage";
import { onCall, onRequest, HttpsError } from "firebase-functions/v2/https";
import { onDocumentWritten } from "firebase-functions/v2/firestore";
import { defineSecret } from "firebase-functions/params";
import { setGlobalOptions } from "firebase-functions/v2";
import { onSchedule } from "firebase-functions/v2/scheduler";

initializeApp();
setGlobalOptions({ region: "africa-south1", maxInstances: 10 });

const db = getFirestore();
const paystackSecret = defineSecret("PAYSTACK_SECRET_KEY");
const falSecret = defineSecret("FAL_KEY");

function requireUser(request: { auth?: { uid: string; token: Record<string, unknown> } | null }) {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in to continue.");
  return request.auth;
}
function requireAdmin(request: { auth?: { uid: string; token: Record<string, unknown> } | null }) {
  const auth = requireUser(request);
  if (auth.token.admin !== true) throw new HttpsError("permission-denied", "Platform admin access is required.");
  return auth;
}
function asText(value: unknown, field: string, max = 180): string {
  if (typeof value !== "string" || !value.trim() || value.length > max) {
    throw new HttpsError("invalid-argument", `Invalid ${field}.`);
  }
  return value.trim();
}
function asAmount(value: unknown): number {
  if (!Number.isSafeInteger(value) || (value as number) < 1000 || (value as number) > 50000000) {
    throw new HttpsError("invalid-argument", "Enter a valid estimate between ₦1,000 and ₦50,000,000.");
  }
  return value as number;
}

/** A booking request is created server-side; the client cannot set payment or approval states. */
export const createBooking = onCall(async (request) => {
  const auth = requireUser(request);
  const tailorId = asText(request.data?.tailorId, "tailor");
  const styleId = asText(request.data?.styleId, "style");
  const appointmentAt = new Date(asText(request.data?.appointmentAt, "appointment date"));
  const quoteAmount = asAmount(request.data?.quoteAmount);
  if (!Number.isFinite(appointmentAt.getTime()) || appointmentAt.getTime() < Date.now() + 60 * 60 * 1000) {
    throw new HttpsError("invalid-argument", "Choose an appointment at least one hour in the future.");
  }

  const tailorSnap = await db.collection("tailors").doc(tailorId).get();
  if (!tailorSnap.exists || tailorSnap.get("isVerified") !== true || tailorSnap.get("isActive") !== true) {
    throw new HttpsError("failed-precondition", "This designer is not approved for bookings yet.");
  }
  const shareMeasurements = request.data?.shareMeasurements === true;
  let measurementSnapshot: Record<string, unknown> = {};
  if (shareMeasurements) {
    const profile = await db.collection("users").doc(auth.uid).collection("measurements").doc("profile").get();
    const values = profile.data()?.values;
    if (values && typeof values === "object" && !Array.isArray(values)) {
      measurementSnapshot = values as Record<string, unknown>;
    }
  }

  // Do not invent platform or delivery fees. The designer confirms the final price.
  const serviceFee = 0;
  const deliveryFee = 0;
  const total = quoteAmount;
  const ref = db.collection("orders").doc();
  await ref.create({
    customerId: auth.uid,
    tailorId,
    styleId,
    appointmentDate: appointmentAt.toISOString(),
    measurementSnapshot,
    measurementShareConsent: shareMeasurements,
    tailoringPrice: quoteAmount,
    serviceFee,
    deliveryFee,
    totalPrice: total,
    depositAmount: Math.ceil(total / 2),
    status: "awaiting_tailor_confirmation",
    paymentStatus: "unpaid",
    paymentProvider: "paystack",
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
    statusHistory: [{ status: "awaiting_tailor_confirmation", actorUid: auth.uid, at: new Date().toISOString() }]
  });
  return { orderId: ref.id, status: "awaiting_tailor_confirmation", totalPrice: total, depositAmount: Math.ceil(total / 2) };
});

/** Tailors can accept or decline only their own incoming booking requests. */
export const respondToBooking = onCall(async (request) => {
  const auth = requireUser(request);
  const orderId = asText(request.data?.orderId, "order ID");
  const decision = request.data?.decision;
  if (decision !== "accepted" && decision !== "declined") {
    throw new HttpsError("invalid-argument", "Choose accept or decline.");
  }
  const ref = db.collection("orders").doc(orderId);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists || snap.get("tailorId") !== auth.uid) throw new HttpsError("not-found", "Booking not found.");
    if (snap.get("status") !== "awaiting_tailor_confirmation") throw new HttpsError("failed-precondition", "This booking has already been reviewed.");
    const acceptedPrice = decision === "accepted"
      ? (request.data?.finalPrice == null ? Number(snap.get("tailoringPrice")) : asAmount(request.data.finalPrice))
      : Number(snap.get("tailoringPrice"));
    if (decision === "accepted" && (!Number.isSafeInteger(acceptedPrice) || acceptedPrice < 1000)) {
      throw new HttpsError("invalid-argument", "The accepted tailoring price is invalid.");
    }
    tx.update(ref, {
      status: decision,
      ...(decision === "accepted" ? {
        tailoringPrice: acceptedPrice,
        totalPrice: acceptedPrice,
        depositAmount: acceptedPrice
      } : {}),
      updatedAt: FieldValue.serverTimestamp(),
      statusHistory: FieldValue.arrayUnion({ status: decision, actorUid: auth.uid, at: new Date().toISOString() })
    });
  });
  return { orderId, status: decision };
});

/** Tailor advances paid bookings through production and collection milestones. */
export const updateOrderProgress = onCall(async (request) => {
  const auth = requireUser(request);
  const orderId = asText(request.data?.orderId, "order ID");
  const nextStatus = request.data?.status;
  if (!["in_progress", "ready_for_collection"].includes(nextStatus)) {
    throw new HttpsError("invalid-argument", "Invalid order progress status.");
  }
  const ref = db.collection("orders").doc(orderId);
  await db.runTransaction(async (tx) => {
    const order = await tx.get(ref);
    if (!order.exists || order.get("tailorId") !== auth.uid) throw new HttpsError("not-found", "Order not found.");
    if (order.get("paymentStatus") !== "paid") throw new HttpsError("failed-precondition", "The deposit must be confirmed before production begins.");
    const current = order.get("status");
    const allowed = (current === "accepted" && nextStatus === "in_progress") ||
      (current === "in_progress" && nextStatus === "ready_for_collection");
    if (!allowed) throw new HttpsError("failed-precondition", "This order cannot move to that stage yet.");
    tx.update(ref, {
      status: nextStatus,
      updatedAt: FieldValue.serverTimestamp(),
      statusHistory: FieldValue.arrayUnion({ status: nextStatus, actorUid: auth.uid, at: new Date().toISOString() })
    });
  });
  return { orderId, status: nextStatus };
});

/** Customer confirms collection/completion; this is the final customer-visible order state. */
export const confirmOrderCompletion = onCall(async (request) => {
  const auth = requireUser(request);
  const orderId = asText(request.data?.orderId, "order ID");
  const ref = db.collection("orders").doc(orderId);
  await db.runTransaction(async (tx) => {
    const order = await tx.get(ref);
    if (!order.exists || order.get("customerId") !== auth.uid) throw new HttpsError("not-found", "Order not found.");
    if (order.get("status") !== "ready_for_collection") throw new HttpsError("failed-precondition", "The designer has not marked this order ready yet.");
    tx.update(ref, {
      status: "completed",
      completedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
      statusHistory: FieldValue.arrayUnion({ status: "completed", actorUid: auth.uid, at: new Date().toISOString() })
    });
  });
  return { orderId, status: "completed" };
});

/** Customer cancellation is a request; paid refunds remain controlled by the payment webhook/admin. */
export const requestBookingCancellation = onCall(async (request) => {
  const auth = requireUser(request);
  const orderId = asText(request.data?.orderId, "order ID");
  const ref = db.collection("orders").doc(orderId);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists || snap.get("customerId") !== auth.uid) throw new HttpsError("not-found", "Booking not found.");
    if (!["awaiting_tailor_confirmation", "accepted"].includes(snap.get("status"))) {
      throw new HttpsError("failed-precondition", "This booking can no longer be cancelled in-app.");
    }
    tx.update(ref, {
      status: "cancellation_requested",
      updatedAt: FieldValue.serverTimestamp(),
      statusHistory: FieldValue.arrayUnion({ status: "cancellation_requested", actorUid: auth.uid, at: new Date().toISOString() })
    });
  });
  return { orderId, status: "cancellation_requested" };
});
/** Tailor reviews a customer's cancellation request. Refunds are handled separately. */
export const reviewCancellationRequest = onCall(async (request) => {
  const auth = requireUser(request);
  const orderId = asText(request.data?.orderId, "order ID");
  const decision = request.data?.decision;
  if (decision !== "approved" && decision !== "declined") throw new HttpsError("invalid-argument", "Invalid cancellation decision.");
  const ref = db.collection("orders").doc(orderId);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists || snap.get("tailorId") !== auth.uid) throw new HttpsError("not-found", "Booking not found.");
    if (snap.get("status") !== "cancellation_requested") throw new HttpsError("failed-precondition", "There is no pending cancellation request.");
    const status = decision === "approved" ? "cancelled" : "accepted";
    tx.update(ref, {
      status,
      cancellationDecision: decision,
      updatedAt: FieldValue.serverTimestamp(),
      statusHistory: FieldValue.arrayUnion({ status, actorUid: auth.uid, at: new Date().toISOString() })
    });
  });
  return { orderId, decision };
});

/** Either booking participant can open a dispute after a deposit has been paid. */
export const openOrderDispute = onCall(async (request) => {
  const auth = requireUser(request);
  const orderId = asText(request.data?.orderId, "order ID");
  const category = asText(request.data?.category, "dispute category", 60);
  const description = asText(request.data?.description, "dispute description", 2000);
  const ref = db.collection("orders").doc(orderId);
  const order = await ref.get();
  if (!order.exists || ![order.get("customerId"), order.get("tailorId")].includes(auth.uid)) {
    throw new HttpsError("not-found", "Booking not found.");
  }
  if (order.get("paymentStatus") !== "paid") throw new HttpsError("failed-precondition", "A dispute can be opened after payment is confirmed.");
  const dispute = await db.collection("order_disputes").add({
    orderId, customerId: order.get("customerId"), tailorId: order.get("tailorId"),
    openedBy: auth.uid, category, description, status: "open",
    createdAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp()
  });
  await ref.update({ status: "disputed", activeDisputeId: dispute.id, updatedAt: FieldValue.serverTimestamp() });
  return { disputeId: dispute.id, status: "open" };
});

/** Only a platform administrator can request a Paystack refund. */
export const resolveOrderDispute = onCall(async (request) => {
  requireAdmin(request);
  const disputeId = asText(request.data?.disputeId, "dispute ID");
  const decision = request.data?.decision;
  const resolutionNote = asText(request.data?.resolutionNote, "resolution note", 1000);
  if (!["resolved", "closed"].includes(decision)) throw new HttpsError("invalid-argument", "Choose resolved or closed.");
  const disputeRef = db.collection("order_disputes").doc(disputeId);
  const dispute = await disputeRef.get();
  if (!dispute.exists || dispute.get("status") !== "open") throw new HttpsError("not-found", "Open dispute not found.");
  const batch = db.batch();
  batch.update(disputeRef, {
    status: decision,
    resolutionNote,
    resolvedBy: request.auth!.uid,
    resolvedAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp()
  });
  const orderId = String(dispute.get("orderId") ?? "");
  if (orderId) {
    const orderRef = db.collection("orders").doc(orderId);
    batch.update(orderRef, {
      status: decision === "resolved" ? "completed" : "closed",
      disputeResolvedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp()
    });
  }
  await batch.commit();
  return { disputeId, status: decision };
});

export const issuePaystackRefund = onCall({ secrets: [paystackSecret] }, async (request) => {
  requireAdmin(request);
  const orderId = asText(request.data?.orderId, "order ID");
  const reason = asText(request.data?.reason, "refund reason", 500);
  const ref = db.collection("orders").doc(orderId);
  const order = await ref.get();
  if (!order.exists || order.get("paymentStatus") !== "paid" || !order.get("paystackReference")) {
    throw new HttpsError("failed-precondition", "This booking has no confirmed Paystack payment to refund.");
  }
  const response = await fetch("https://api.paystack.co/refund", {
    method: "POST",
    headers: { Authorization: `Bearer ${paystackSecret.value()}`, "Content-Type": "application/json" },
    body: JSON.stringify({ transaction: order.get("paystackReference"), amount: Number(order.get("depositAmount")) * 100, customer_note: reason })
  });
  const result = await response.json() as { status?: boolean; message?: string; data?: { id?: number; status?: string } };
  if (!response.ok || result.status !== true) throw new HttpsError("unavailable", result.message ?? "Paystack could not accept the refund request.");
  await ref.update({
    refundStatus: "requested",
    refundReference: String(result.data?.id ?? ""),
    refundReason: reason,
    updatedAt: FieldValue.serverTimestamp()
  });
  return { orderId, refundStatus: "requested" };
});


/** Initialize a Paystack deposit only after a tailor has accepted the booking. */
export const initializeBookingPayment = onCall({ secrets: [paystackSecret] }, async (request) => {
  const auth = requireUser(request);
  const orderId = asText(request.data?.orderId, "order ID");
  const email = asText(request.data?.email, "email", 254);
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new HttpsError("invalid-argument", "Enter a valid payment email.");
  const ref = db.collection("orders").doc(orderId);
  const snap = await ref.get();
  if (!snap.exists || snap.get("customerId") !== auth.uid) throw new HttpsError("not-found", "Booking not found.");
  if (snap.get("status") !== "accepted" || snap.get("paymentStatus") === "paid") {
    throw new HttpsError("failed-precondition", "This booking is not ready for payment.");
  }
  if (snap.get("paymentStatus") === "initialized" && snap.get("paystackAuthorizationUrl")) {
    return {
      authorizationUrl: snap.get("paystackAuthorizationUrl"),
      reference: snap.get("paystackReference")
    };
  }
  const amountNaira = Number(snap.get("depositAmount"));
  if (!Number.isSafeInteger(amountNaira) || amountNaira < 1) throw new HttpsError("failed-precondition", "Booking amount is invalid.");
  const reference = `fitcheck_${orderId}_${Date.now()}`;
  const response = await fetch("https://api.paystack.co/transaction/initialize", {
    method: "POST",
    headers: { Authorization: `Bearer ${paystackSecret.value()}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      email,
      amount: amountNaira * 100,
      currency: "NGN",
      reference,
      metadata: { orderId, customerId: auth.uid, tailorId: snap.get("tailorId") }
    })
  });
  const result = await response.json() as { status?: boolean; message?: string; data?: { authorization_url?: string; access_code?: string; reference?: string } };
  if (!response.ok || result.status !== true || !result.data?.authorization_url) {
    throw new HttpsError("unavailable", result.message ?? "Paystack could not initialize this payment.");
  }
  await ref.update({
    paystackReference: reference,
    paystackAuthorizationUrl: result.data.authorization_url,
    paymentStatus: "initialized",
    paymentEmail: email,
    updatedAt: FieldValue.serverTimestamp()
  });
  return { authorizationUrl: result.data.authorization_url, reference };
});

/** Paystack signs the exact raw request body with HMAC-SHA512. */
export const paystackWebhook = onRequest({ secrets: [paystackSecret], invoker: "public" }, async (req, res) => {
  if (req.method !== "POST") { res.status(405).send("Method not allowed"); return; }
  const signature = req.header("x-paystack-signature") ?? "";
  const raw = req.rawBody;
  const expected = createHmac("sha512", paystackSecret.value()).update(raw).digest();
  let received: Buffer;
  try { received = Buffer.from(signature, "hex"); } catch { res.status(401).send("Invalid signature"); return; }
  if (received.length !== expected.length || !timingSafeEqual(received, expected)) {
    res.status(401).send("Invalid signature"); return;
  }
  const event = req.body as { event?: string; data?: { reference?: string; amount?: number; currency?: string; status?: string; transaction?: { reference?: string } } };
  if (event.event === "charge.success" && event.data?.reference) {
    const query = await db.collection("orders").where("paystackReference", "==", event.data.reference).limit(1).get();
    if (!query.empty) {
      const order = query.docs[0];
      const expectedKobo = Number(order.get("depositAmount")) * 100;
      if (event.data.currency === "NGN" && event.data.amount === expectedKobo && event.data.status === "success") {
        await db.runTransaction(async (tx) => {
          const current = await tx.get(order.ref);
          if (current.get("paymentStatus") !== "paid") {
            tx.update(order.ref, { paymentStatus: "paid", paymentPaidAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp() });
          }
        });
      }
    }
  }
  if (event.event === "charge.failed" && event.data?.reference) {
    const query = await db.collection("orders").where("paystackReference", "==", event.data.reference).limit(1).get();
    if (!query.empty && query.docs[0].get("paymentStatus") !== "paid") {
      await query.docs[0].ref.update({
        paymentStatus: "failed",
        paystackAuthorizationUrl: FieldValue.delete(),
        updatedAt: FieldValue.serverTimestamp()
      });
    }
  }
  const refundTransactionReference = event.data?.transaction?.reference ?? event.data?.reference;
  if (event.event === "refund.processed" && refundTransactionReference) {
    const query = await db.collection("orders").where("paystackReference", "==", refundTransactionReference).limit(1).get();
    if (!query.empty) {
      await query.docs[0].ref.update({
        paymentStatus: "refunded",
        refundStatus: "processed",
        refundedAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp()
      });
    }
  }
  res.status(200).send("OK");
});


// -----------------------------------------------------------------------------
// FitCheck Marketplace: trusted order creation, split payments and AI fitting.
// -----------------------------------------------------------------------------

const FASHN_MODEL = "fal-ai/fashn/tryon/v1.6";
const FLUX_KONTEXT_MODEL = "fal-ai/flux-pro/kontext";
const MARKETPLACE_PLATFORM_PERCENT = 20;
const MARKETPLACE_ORDER_TTL_MINUTES = 30;

type MarketplaceItemType = "outfit" | "asset";

function safeHttpUrl(value: unknown, field: string): string {
  const url = asText(value, field, 2048);
  let parsed: URL;
  try { parsed = new URL(url); } catch { throw new HttpsError("invalid-argument", "Invalid " + field + "."); }
  if (parsed.protocol !== "https:") throw new HttpsError("invalid-argument", field + " must use HTTPS.");
  return url;
}

async function paystackJson(path: string, init: RequestInit): Promise<Record<string, any>> {
  const response = await fetch("https://api.paystack.co" + path, {
    ...init,
    headers: {
      Authorization: "Bearer " + paystackSecret.value(),
      "Content-Type": "application/json",
      ...(init.headers ?? {})
    }
  });
  const payload = await response.json() as Record<string, any>;
  if (!response.ok || payload.status !== true) {
    throw new HttpsError("unavailable", String(payload.message ?? "Paystack request failed."));
  }
  return payload;
}

async function verifiedMarketplaceSubaccount(sellerId: string): Promise<string> {
  const seller = await db.collection("users").doc(sellerId).get();
  const code = seller.get("paystackSubaccountCode");
  if (typeof code !== "string" || !/^ACCT_[A-Za-z0-9]+$/.test(code)) {
    throw new HttpsError("failed-precondition", "This seller has not completed Paystack payout setup.");
  }
  const subaccount = await paystackJson("/subaccount/" + encodeURIComponent(code), { method: "GET" });
  const data = subaccount.data as Record<string, any>;
  if (data.active !== true || data.currency !== "NGN" ||
      Number(data.percentage_charge) !== MARKETPLACE_PLATFORM_PERCENT) {
    throw new HttpsError("failed-precondition",
      "Seller payout settings must be active, use NGN, and have a 20% platform percentage charge in Paystack.");
  }
  return code;
}

async function releaseMarketplaceInventory(orderRef: DocumentReference): Promise<void> {
  await db.runTransaction(async (tx) => {
    const order = await tx.get(orderRef);
    if (!order.exists || ["paid", "refund_initiating", "refund_pending", "refunded"].includes(String(order.get("paymentStatus")))) return;
    if (order.get("inventoryReserved") === true && order.get("itemType") === "asset") {
      const itemId = String(order.get("itemId") ?? "");
      const quantity = Number(order.get("quantity") ?? 0);
      if (itemId && Number.isSafeInteger(quantity) && quantity > 0) {
        const assetRef = db.collection("tailoring_assets").doc(itemId);
        const asset = await tx.get(assetRef);
        if (asset.exists) tx.update(assetRef, {
          stockCount: Number(asset.get("stockCount") ?? 0) + quantity,
          updatedAt: FieldValue.serverTimestamp()
        });
      }
    }
    tx.update(orderRef, {
      inventoryReserved: false,
      paymentStatus: "failed",
      orderStatus: "payment_failed",
      updatedAt: FieldValue.serverTimestamp()
    });
  });
}

async function markMarketplaceOrderPaid(orderRef: DocumentReference, reference: string): Promise<void> {
  await db.runTransaction(async (tx) => {
    const order = await tx.get(orderRef);
    if (!order.exists || order.get("paystackReference") !== reference ||
        order.get("paymentStatus") === "paid") return;
    tx.update(orderRef, {
      paymentStatus: "paid",
      orderStatus: order.get("itemType") === "outfit" ? "deposit_paid" : "paid",
      inventoryReserved: false,
      paymentPaidAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp()
    });
  });
}

async function verifyPaystackReference(reference: string): Promise<Record<string, any>> {
  const result = await paystackJson("/transaction/verify/" + encodeURIComponent(reference), { method: "GET" });
  return result.data as Record<string, any>;
}

function paymentCompletedBeforeExpiry(transaction: Record<string, any>, order: DocumentData): boolean {
  const expiresAt = order.expiresAt as Timestamp | undefined;
  if (!expiresAt) return false;
  const paidAtValue = transaction.paid_at;
  const paidAt = typeof paidAtValue === "string" ? Date.parse(paidAtValue) : NaN;
  return Number.isFinite(paidAt) && paidAt <= expiresAt.toMillis();
}

async function refundExpiredMarketplacePayment(orderRef: DocumentReference, reference: string, amountKobo: number): Promise<void> {
  const shouldRefund = await db.runTransaction(async (tx) => {
    const order = await tx.get(orderRef);
    if (!order.exists || ["paid", "refund_initiating", "refund_pending", "refunded"].includes(String(order.get("paymentStatus")))) return false;
    if (order.get("inventoryReserved") === true && order.get("itemType") === "asset") {
      const itemRef = db.collection("tailoring_assets").doc(String(order.get("itemId") ?? ""));
      const item = await tx.get(itemRef);
      if (item.exists) tx.update(itemRef, {
        stockCount: Number(item.get("stockCount") ?? 0) + Number(order.get("quantity") ?? 0),
        updatedAt: FieldValue.serverTimestamp()
      });
    }
    tx.update(orderRef, {
      inventoryReserved: false,
      paymentStatus: "refund_initiating",
      orderStatus: "refund_pending",
      updatedAt: FieldValue.serverTimestamp()
    });
    return true;
  });
  if (!shouldRefund) return;
  try {
    const refund = await paystackJson("/refund", {
      method: "POST",
      body: JSON.stringify({
        transaction: reference,
        amount: amountKobo,
        customer_note: "FitCheck marketplace checkout expired before the order could be confirmed."
      })
    });
    await orderRef.update({
      paymentStatus: "refund_pending",
      refundStatus: "requested",
      refundReference: String(refund.data?.id ?? ""),
      refundRequestedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp()
    });
  } catch (error) {
    await orderRef.update({
      paymentStatus: "payment_review",
      refundStatus: "manual_review",
      refundFailure: String(error).slice(0, 500),
      updatedAt: FieldValue.serverTimestamp()
    });
    throw error;
  }
}

/**
 * Creates a marketplace order from server-owned listing data. Asset stock is
 * reserved atomically and released on payment failure or checkout expiry.
 * Custom outfits take a 50% booking deposit; physical supplies are paid in full.
 */
export const createMarketplaceOrder = onCall(async (request) => {
  const auth = requireUser(request);
  const itemType = request.data?.itemType as MarketplaceItemType;
  if (itemType !== "outfit" && itemType !== "asset") throw new HttpsError("invalid-argument", "Choose an outfit or a tailoring asset.");
  const itemId = asText(request.data?.itemId, "listing ID");
  const quantity = request.data?.quantity == null ? 1 : Number(request.data.quantity);
  if (!Number.isSafeInteger(quantity) || quantity < 1 || quantity > 20 || (itemType === "outfit" && quantity !== 1)) {
    throw new HttpsError("invalid-argument", "Invalid item quantity.");
  }
  const shareMeasurements = itemType === "outfit" && request.data?.shareMeasurements === true;
  const orderRef = db.collection("orders").doc();
  const itemRef = db.collection(itemType === "outfit" ? "outfits" : "tailoring_assets").doc(itemId);
  const buyerRef = db.collection("users").doc(auth.uid);
  const expiresAt = Timestamp.fromMillis(Date.now() + MARKETPLACE_ORDER_TTL_MINUTES * 60 * 1000);

  const result = await db.runTransaction(async (tx) => {
    const item = await tx.get(itemRef);
    const buyer = await tx.get(buyerRef);
    if (!item.exists || item.get("isActive") !== true) throw new HttpsError("not-found", "This listing is no longer available.");
    if (!buyer.exists) throw new HttpsError("failed-precondition", "Complete your FitCheck profile before ordering.");

    const sellerId = String(itemType === "outfit" ? item.get("tailorId") ?? "" : item.get("supplierId") ?? "");
    if (!sellerId || sellerId === auth.uid) throw new HttpsError("failed-precondition", "This listing has an invalid seller.");
    let reservedStockAfter: number | null = null;
    if (itemType === "outfit") {
      const sellerProfile = await tx.get(db.collection("tailors").doc(sellerId));
      if (!sellerProfile.exists || sellerProfile.get("isVerified") !== true || sellerProfile.get("isActive") !== true) {
        throw new HttpsError("failed-precondition", "Only verified active designers can receive outfit orders.");
      }
    } else {
      const sellerProfile = await tx.get(db.collection("users").doc(sellerId));
      if (!sellerProfile.exists || sellerProfile.get("role") !== "supplier" || sellerProfile.get("isVerifiedVendor") !== true) {
        throw new HttpsError("failed-precondition", "This supplier has not been verified by FitCheck.");
      }
      const stock = Number(item.get("stockCount") ?? 0);
      if (!Number.isSafeInteger(stock) || stock < quantity) throw new HttpsError("failed-precondition", "There is not enough stock for this quantity.");
      reservedStockAfter = stock - quantity;
    }

    const unitPrice = Number(item.get("priceNGN"));
    if (!Number.isSafeInteger(unitPrice) || unitPrice < 1000 || unitPrice > 50000000) {
      throw new HttpsError("failed-precondition", "This listing has an invalid price.");
    }
    const totalAmountNGN = unitPrice * quantity;
    if (!Number.isSafeInteger(totalAmountNGN) || totalAmountNGN > 50000000) {
      throw new HttpsError("invalid-argument", "The order total is above the marketplace limit.");
    }
    const depositAmountNGN = itemType === "outfit" ? Math.ceil(totalAmountNGN * 0.5) : totalAmountNGN;
    let customMeasurements: Record<string, unknown> | undefined;
    if (shareMeasurements) {
      const measurements = await tx.get(buyerRef.collection("measurements").doc("profile"));
      const values = measurements.data()?.values;
      if (values && typeof values === "object" && !Array.isArray(values)) {
        customMeasurements = { unit: "cm", values: values as Record<string, unknown>, sharedAt: Timestamp.now() } as unknown as Record<string, unknown>;
      }
    }
    if (reservedStockAfter !== null) {
      tx.update(itemRef, { stockCount: reservedStockAfter, updatedAt: FieldValue.serverTimestamp() });
    }
    const order = {
      buyerId: auth.uid, sellerId, itemType, itemId,
      itemTitle: String(item.get("title") ?? "FitCheck marketplace item"),
      quantity,
      ...(customMeasurements ? { customMeasurements } : {}),
      measurementShareConsent: shareMeasurements,
      depositAmountNGN, totalAmountNGN,
      paymentStatus: "pending",
      orderStatus: "awaiting_payment",
      inventoryReserved: itemType === "asset",
      expiresAt,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp()
    };
    tx.create(orderRef, order);
    return {
      orderId: orderRef.id, sellerId, itemTitle: order.itemTitle, itemType,
      quantity, depositAmountNGN, totalAmountNGN,
      expiresAt: expiresAt.toDate().toISOString()
    };
  });
  return result;
});

/** Paystack subaccount percentage_charge=20 sends 20% to FitCheck and 80% to seller. */
export const initializeMarketplacePayment = onCall({ secrets: [paystackSecret] }, async (request) => {
  const auth = requireUser(request);
  const orderId = asText(request.data?.orderId, "order ID");
  const email = asText(request.data?.email, "email", 254);
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new HttpsError("invalid-argument", "Enter a valid payment email.");
  const orderRef = db.collection("orders").doc(orderId);
  const order = await orderRef.get();
  if (!order.exists || order.get("buyerId") !== auth.uid) throw new HttpsError("not-found", "Marketplace order not found.");
  if (order.get("paymentStatus") === "paid") throw new HttpsError("failed-precondition", "This order has already been paid.");
  const expiry = order.get("expiresAt") as Timestamp | undefined;
  if (!expiry || expiry.toMillis() <= Date.now()) {
    await releaseMarketplaceInventory(orderRef);
    throw new HttpsError("deadline-exceeded", "This checkout expired. Please create the order again.");
  }
  const subaccountCode = await verifiedMarketplaceSubaccount(String(order.get("sellerId") ?? ""));
  const amountNGN = Number(order.get("depositAmountNGN"));
  if (!Number.isSafeInteger(amountNGN) || amountNGN < 1000) throw new HttpsError("failed-precondition", "The marketplace payment amount is invalid.");

  const existingUrl = order.get("paystackAuthorizationUrl");
  const existingReference = order.get("paystackReference");
  if (order.get("paymentInitializationStatus") === "initialized" &&
      typeof existingUrl === "string" && typeof existingReference === "string") {
    return { authorizationUrl: existingUrl, reference: existingReference, amountNGN };
  }

  const reference = "fitcheck_market_" + orderId + "_" + randomUUID().replaceAll("-", "").slice(0, 12);
  const initialized = await paystackJson("/transaction/initialize", {
    method: "POST",
    body: JSON.stringify({
      email, amount: amountNGN * 100, currency: "NGN", reference,
      subaccount: subaccountCode,
      metadata: {
        orderId, buyerId: auth.uid, sellerId: String(order.get("sellerId")),
        itemType: String(order.get("itemType")),
        platformCommissionPercent: MARKETPLACE_PLATFORM_PERCENT
      }
    })
  });
  const data = initialized.data as Record<string, any>;
  if (typeof data.authorization_url !== "string") throw new HttpsError("unavailable", "Paystack did not return a checkout URL.");
  await orderRef.update({
    paystackReference: reference,
    paystackAuthorizationUrl: data.authorization_url,
    paymentInitializationStatus: "initialized",
    paymentEmail: email,
    updatedAt: FieldValue.serverTimestamp()
  });
  return { authorizationUrl: data.authorization_url, reference, amountNGN };
});

/** Verify against Paystack's transaction API; never trust a client redirect as proof. */
export const verifyMarketplacePayment = onCall({ secrets: [paystackSecret] }, async (request) => {
  const auth = requireUser(request);
  const orderId = asText(request.data?.orderId, "order ID");
  const orderRef = db.collection("orders").doc(orderId);
  const order = await orderRef.get();
  if (!order.exists || order.get("buyerId") !== auth.uid) throw new HttpsError("not-found", "Marketplace order not found.");
  if (order.get("paymentStatus") === "paid") return { orderId, paymentStatus: "paid" };
  const reference = String(order.get("paystackReference") ?? "");
  if (!reference) throw new HttpsError("failed-precondition", "No payment reference exists for this order.");
  const transaction = await verifyPaystackReference(reference);
  const expectedKobo = Number(order.get("depositAmountNGN")) * 100;
  if (transaction.status !== "success" || transaction.currency !== "NGN" ||
      Number(transaction.amount) !== expectedKobo || transaction.reference !== reference) {
    throw new HttpsError("failed-precondition", "Paystack has not confirmed the expected payment for this order yet.");
  }
  const checkoutExpiry = order.get("expiresAt") as Timestamp | undefined;
  const checkoutExpired = checkoutExpiry != null && checkoutExpiry.toMillis() <= Date.now();
  if (order.get("paymentStatus") === "expired" ||
      (checkoutExpired && !paymentCompletedBeforeExpiry(transaction, order.data() ?? {}))) {
    await refundExpiredMarketplacePayment(orderRef, reference, expectedKobo);
    throw new HttpsError("deadline-exceeded", "This payment arrived after the stock reservation expired. A refund has been requested.");
  }
  await markMarketplaceOrderPaid(orderRef, reference);
  return { orderId, paymentStatus: "paid" };
});

/** Sellers advance a paid marketplace order through production and delivery. */
export const updateMarketplaceOrderStatus = onCall(async (request) => {
  const auth = requireUser(request);
  const orderId = asText(request.data?.orderId, "order ID");
  const nextStatus = request.data?.nextStatus;
  if (nextStatus !== "in_progress" && nextStatus !== "delivered") {
    throw new HttpsError("invalid-argument", "Choose in_progress or delivered.");
  }
  const orderRef = db.collection("orders").doc(orderId);
  const order = await orderRef.get();
  if (!order.exists) throw new HttpsError("not-found", "Marketplace order not found.");
  const isAdmin = auth.token.admin === true;
  if (order.get("sellerId") !== auth.uid && !isAdmin) {
    throw new HttpsError("permission-denied", "Only the order seller can update its fulfilment.");
  }
  const current = String(order.get("paymentStatus") ?? "");
  if ((nextStatus === "in_progress" && current !== "paid") ||
      (nextStatus === "delivered" && current !== "in_progress")) {
    throw new HttpsError("failed-precondition", "This order cannot move to that status yet.");
  }
  await orderRef.update({
    paymentStatus: nextStatus,
    orderStatus: nextStatus,
    ...(nextStatus === "in_progress" ? { productionStartedAt: FieldValue.serverTimestamp() } : { deliveredAt: FieldValue.serverTimestamp() }),
    sellerStatusUpdatedAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp()
  });
  return { orderId, paymentStatus: nextStatus };
});

/** HMAC-verified Paystack webhook with server-side transaction verification. */
export const marketplacePaystackWebhook = onRequest({ secrets: [paystackSecret], invoker: "public" }, async (req, res) => {
  if (req.method !== "POST") { res.status(405).send("Method not allowed"); return; }
  const signature = req.header("x-paystack-signature") ?? "";
  const expected = createHmac("sha512", paystackSecret.value()).update(req.rawBody).digest();
  let received: Buffer;
  try { received = Buffer.from(signature, "hex"); } catch { res.status(401).send("Invalid signature"); return; }
  if (received.length !== expected.length || !timingSafeEqual(received, expected)) {
    res.status(401).send("Invalid signature"); return;
  }
  const event = req.body as { event?: string; data?: { reference?: string } };
  const reference = event.data?.reference;
  if (!reference || !["charge.success", "charge.failed"].includes(String(event.event))) {
    res.status(200).send("Ignored"); return;
  }
  const matches = await db.collection("orders").where("paystackReference", "==", reference).limit(1).get();
  if (matches.empty) { res.status(200).send("No marketplace order"); return; }
  const orderRef = matches.docs[0].ref;
  if (event.event === "charge.success") {
    try {
      const transaction = await verifyPaystackReference(reference);
      const order = await orderRef.get();
      const expectedKobo = Number(order.get("depositAmountNGN")) * 100;
      if (transaction.status === "success" && transaction.currency === "NGN" &&
          Number(transaction.amount) === expectedKobo && transaction.reference === reference) {
        const orderData = order.data() ?? {};
        const checkoutExpiry = order.get("expiresAt") as Timestamp | undefined;
        const checkoutExpired = checkoutExpiry != null && checkoutExpiry.toMillis() <= Date.now();
        if (order.get("paymentStatus") === "expired" ||
            (checkoutExpired && !paymentCompletedBeforeExpiry(transaction, orderData))) {
          await refundExpiredMarketplacePayment(orderRef, reference, expectedKobo);
        } else {
          await markMarketplaceOrderPaid(orderRef, reference);
        }
      }
    } catch (error) {
      console.error("Marketplace Paystack verification failed", error);
      res.status(500).send("Verification pending");
      return;
    }
  } else {
    await releaseMarketplaceInventory(orderRef);
  }
  res.status(200).send("OK");
});

/** Release unpaid asset reservations after the 30-minute checkout window. */
export const expireMarketplaceCheckouts = onSchedule({ schedule: "every 15 minutes", secrets: [paystackSecret] }, async () => {
  const expired = await db.collection("orders")
    .where("paymentStatus", "==", "pending")
    .where("expiresAt", "<=", Timestamp.now())
    .limit(100)
    .get();
  for (const order of expired.docs) {
    const reference = order.get("paystackReference");
    if (typeof reference === "string" && reference) {
      try {
        const transaction = await verifyPaystackReference(reference);
        if (transaction.status === "success" && transaction.currency === "NGN" &&
            Number(transaction.amount) === Number(order.get("depositAmountNGN")) * 100 &&
            transaction.reference === reference) {
          const expiresAt = order.get("expiresAt") as Timestamp | undefined;
          const paidInTime = paymentCompletedBeforeExpiry(transaction, order.data() ?? {});
          if (expiresAt && paidInTime) {
            await markMarketplaceOrderPaid(order.ref, reference);
          } else {
            await refundExpiredMarketplacePayment(order.ref, reference, Number(order.get("depositAmountNGN")) * 100);
          }
          continue;
        }
      } catch (error) {
        console.error("Could not reconcile expired marketplace payment", order.id, error);
        continue;
      }
    }
    await db.runTransaction(async (tx) => {
      const current = await tx.get(order.ref);
      if (!current.exists || current.get("paymentStatus") !== "pending") return;
      if (current.get("inventoryReserved") === true && current.get("itemType") === "asset") {
        const assetRef = db.collection("tailoring_assets").doc(String(current.get("itemId") ?? ""));
        const asset = await tx.get(assetRef);
        if (asset.exists) tx.update(assetRef, {
          stockCount: Number(asset.get("stockCount") ?? 0) + Number(current.get("quantity") ?? 0),
          updatedAt: FieldValue.serverTimestamp()
        });
      }
      tx.update(order.ref, {
        inventoryReserved: false, paymentStatus: "expired",
        orderStatus: "checkout_expired", updatedAt: FieldValue.serverTimestamp()
      });
    });
  }
});

async function falQueueSubmit(model: string, input: Record<string, unknown>): Promise<Record<string, any>> {
  const response = await fetch("https://queue.fal.run/" + model, {
    method: "POST",
    headers: { Authorization: "Key " + falSecret.value(), "Content-Type": "application/json" },
    body: JSON.stringify(input)
  });
  const data = await response.json() as Record<string, any>;
  if (!response.ok || typeof data.request_id !== "string" ||
      typeof data.status_url !== "string" || typeof data.response_url !== "string") {
    throw new HttpsError("unavailable", String(data.detail ?? data.message ?? "The AI service could not accept this request."));
  }
  return data;
}

async function getPrivateBodyReferenceUrl(uid: string): Promise<string> {
  const profile = await db.collection("users").doc(uid).get();
  const avatarUrl = profile.get("avatarUrl");
  if (typeof avatarUrl === "string" && avatarUrl.startsWith("https://firebasestorage.googleapis.com/")) return avatarUrl;
  const scans = await db.collection("users").doc(uid).collection("body_scans").get();
  const saved = scans.docs
    .filter((doc) => doc.get("isSavedBodyReference") === true)
    .sort((a, b) => {
      const aTime = (a.get("createdAt") as Timestamp | undefined)?.toMillis() ?? 0;
      const bTime = (b.get("createdAt") as Timestamp | undefined)?.toMillis() ?? 0;
      return bTime - aTime;
    });
  const photoPaths = saved[0]?.get("photoPaths") as Record<string, unknown> | undefined;
  const consent = saved[0]?.get("consent") as Record<string, unknown> | undefined;
  const frontPath = photoPaths?.front;
  if (consent?.privateBodyAnalysis !== true) {
    throw new HttpsError("permission-denied", "Confirm private AI body-image processing in Body Studio before generating an avatar.");
  }
  if (typeof frontPath !== "string" || !frontPath.startsWith("users/" + uid + "/body_scans/")) {
    throw new HttpsError("failed-precondition", "Create and save a private front-view body reference in Body Studio before using AI Try-On.");
  }
  const [url] = await getStorage().bucket().file(frontPath).getSignedUrl({
    action: "read", expires: Date.now() + 2 * 60 * 60 * 1000
  });
  return url;
}

async function saveFalImage(uid: string, sourceUrl: string, folder: "avatars" | "try_ons", fileId: string): Promise<string> {
  const parsed = new URL(sourceUrl);
  if (parsed.protocol !== "https:" ||
      !["cdn.fashn.ai", "fal.media", "v3.fal.media", "storage.googleapis.com"].includes(parsed.hostname)) {
    throw new HttpsError("unavailable", "The AI provider returned an unsupported image host.");
  }
  const response = await fetch(sourceUrl);
  if (!response.ok) throw new HttpsError("unavailable", "The generated image could not be downloaded.");
  if (!["cdn.fashn.ai", "fal.media", "v3.fal.media", "storage.googleapis.com"].includes(new URL(response.url).hostname)) {
    throw new HttpsError("unavailable", "The generated image redirected to an unsupported host.");
  }
  const bytes = Buffer.from(await response.arrayBuffer());
  if (bytes.length === 0 || bytes.length > 20 * 1024 * 1024) throw new HttpsError("resource-exhausted", "The generated image is empty or too large.");
  const contentType = response.headers.get("content-type")?.split(";")[0] ?? "image/png";
  if (!contentType.startsWith("image/")) throw new HttpsError("unavailable", "The AI provider did not return an image.");
  const extension = contentType === "image/jpeg" ? "jpg" : "png";
  const objectPath = "users/" + uid + "/" + folder + "/" + fileId + "." + extension;
  const token = randomUUID();
  const bucket = getStorage().bucket();
  const file = bucket.file(objectPath);
  await file.save(bytes, {
    resumable: false,
    metadata: { contentType, metadata: { firebaseStorageDownloadTokens: token, ownerUid: uid } }
  });
  return "https://firebasestorage.googleapis.com/v0/b/" + bucket.name +
    "/o/" + encodeURIComponent(objectPath) + "?alt=media&token=" + token;
}

/** Start FASHN virtual try-on using the user's saved avatar or private body reference. */
export const startMarketplaceTryOn = onCall({ secrets: [falSecret] }, async (request) => {
  const auth = requireUser(request);
  const outfitId = asText(request.data?.outfitId, "outfit ID");
  const outfit = await db.collection("outfits").doc(outfitId).get();
  if (!outfit.exists || outfit.get("isActive") !== true) throw new HttpsError("not-found", "This outfit is no longer available.");
  const garmentImage = safeHttpUrl(outfit.get("garmentImageUrl"), "garment image");
  if (!["firebasestorage.googleapis.com", "storage.googleapis.com"].includes(new URL(garmentImage).hostname)) {
    throw new HttpsError("failed-precondition", "Marketplace garment images must be hosted in FitCheck Storage.");
  }
  const modelImage = await getPrivateBodyReferenceUrl(auth.uid);
  const queued = await falQueueSubmit(FASHN_MODEL, {
    model_image: modelImage, garment_image: garmentImage,
    category: "auto", mode: "balanced", garment_photo_type: "auto",
    output_format: "png", enable_safety_checker: true
  });
  const ref = db.collection("users").doc(auth.uid).collection("marketplace_ai_jobs").doc();
  await ref.create({
    ownerUid: auth.uid, kind: "try_on", model: FASHN_MODEL, outfitId,
    outfitTitle: String(outfit.get("title") ?? "Marketplace outfit"),
    requestId: queued.request_id, statusUrl: queued.status_url,
    responseUrl: queued.response_url, status: "in_queue",
    createdAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp()
  });
  return { jobId: ref.id, requestId: queued.request_id, status: "in_queue" };
});

/** Generate a stylised reusable avatar from the customer's saved private front photo. */
export const generateMarketplaceAvatar = onCall({ secrets: [falSecret] }, async (request) => {
  const auth = requireUser(request);
  const sourceImage = await getPrivateBodyReferenceUrl(auth.uid);
  const queued = await falQueueSubmit(FLUX_KONTEXT_MODEL, {
    prompt: "Create a photorealistic full-body fashion fitting avatar of the same adult person in the reference photo. Preserve the person's identity, natural body silhouette, apparent height and proportions as faithfully as possible. Show a neutral front-facing standing pose, arms slightly separated from the torso, wearing a plain fitted charcoal t-shirt and fitted dark leggings, barefoot, with the entire body visible from head to feet against a clean neutral studio background. Natural realistic anatomy, even studio lighting, no accessories, no text, no watermark. Do not slim, enlarge, reshape or beautify the person's body.",
    image_url: sourceImage, num_images: 1, output_format: "png", safety_tolerance: "2"
  });
  const ref = db.collection("users").doc(auth.uid).collection("marketplace_ai_jobs").doc();
  await ref.create({
    ownerUid: auth.uid, kind: "avatar", model: FLUX_KONTEXT_MODEL,
    requestId: queued.request_id, statusUrl: queued.status_url,
    responseUrl: queued.response_url, status: "in_queue",
    createdAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp()
  });
  return { jobId: ref.id, requestId: queued.request_id, status: "in_queue" };
});

/** Poll a fal queue job and persist completed output into the owner's Firebase Storage. */
export const getMarketplaceAiJob = onCall({ secrets: [falSecret] }, async (request) => {
  const auth = requireUser(request);
  const jobId = asText(request.data?.jobId, "AI job ID");
  const ref = db.collection("users").doc(auth.uid).collection("marketplace_ai_jobs").doc(jobId);
  const job = await ref.get();
  if (!job.exists || job.get("ownerUid") !== auth.uid) throw new HttpsError("not-found", "AI job not found.");
  if (job.get("status") === "completed") {
    return { jobId, status: "completed", kind: job.get("kind"), resultImageUrl: job.get("resultImageUrl") };
  }
  const statusUrl = safeHttpUrl(job.get("statusUrl"), "AI status URL");
  if (new URL(statusUrl).hostname !== "queue.fal.run") throw new HttpsError("failed-precondition", "Invalid AI status endpoint.");
  const statusResponse = await fetch(statusUrl, { headers: { Authorization: "Key " + falSecret.value() } });
  const status = await statusResponse.json() as Record<string, any>;
  if (!statusResponse.ok) throw new HttpsError("unavailable", "Could not check AI job status.");
  if (status.status === "FAILED" || status.status === "ERROR" || status.error) {
    await ref.update({ status: "failed", error: String(status.error ?? "fal job failed").slice(0, 500), updatedAt: FieldValue.serverTimestamp() });
    throw new HttpsError("internal", "The AI provider could not complete this image. Please try again.");
  }
  if (status.status !== "COMPLETED") {
    return { jobId, status: status.status === "IN_PROGRESS" ? "in_progress" : "in_queue", queuePosition: status.queue_position ?? null };
  }
  if (status.error) {
    await ref.update({ status: "failed", error: String(status.error).slice(0, 500), updatedAt: FieldValue.serverTimestamp() });
    throw new HttpsError("internal", "The AI provider could not complete this image. Please try again.");
  }
  const responseUrl = safeHttpUrl(job.get("responseUrl"), "AI result URL");
  if (new URL(responseUrl).hostname !== "queue.fal.run") throw new HttpsError("failed-precondition", "Invalid AI result endpoint.");
  const resultResponse = await fetch(responseUrl, { headers: { Authorization: "Key " + falSecret.value() } });
  const result = await resultResponse.json() as Record<string, any>;
  if (!resultResponse.ok) throw new HttpsError("unavailable", "The AI result is not ready yet.");
  const imageUrl = result.images?.[0]?.url;
  if (typeof imageUrl !== "string") throw new HttpsError("internal", "The AI provider returned no image.");
  const outputUrl = await saveFalImage(auth.uid, imageUrl, job.get("kind") === "avatar" ? "avatars" : "try_ons", jobId);
  if (job.get("kind") === "avatar") {
    await db.collection("users").doc(auth.uid).set({
      avatarUrl: outputUrl,
      avatarUpdatedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp()
    }, { merge: true });
  }
  await ref.update({
    status: "completed", resultImageUrl: outputUrl,
    completedAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp()
  });
  return { jobId, status: "completed", kind: job.get("kind"), resultImageUrl: outputUrl };
});


/** Designer application is private until reviewed by a platform administrator. */
export const submitTailorVerification = onCall(async (request) => {
  const auth = requireUser(request);
  const profile = await db.collection("users").doc(auth.uid).get();
  if (profile.get("role") !== "tailor") {
    throw new HttpsError("failed-precondition", "Choose a tailor account before applying for designer verification.");
  }
  const name = asText(request.data?.businessName, "business name");
  const phone = asText(request.data?.contactPhone, "contact phone", 30);
  const location = asText(request.data?.location, "location");
  const specialties = request.data?.specialties;
  if (!Array.isArray(specialties) || specialties.length < 1 || specialties.length > 12 ||
      specialties.some((item: unknown) => typeof item !== "string" || item.length > 60)) {
    throw new HttpsError("invalid-argument", "Choose at least one valid specialty.");
  }
  await db.collection("tailor_applications").doc(auth.uid).set({
    uid: auth.uid, businessName: name, contactPhone: phone, location,
    specialties, status: "pending", submittedAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp()
  }, { merge: true });
  return { status: "pending" };
});

export const reviewTailorVerification = onCall(async (request) => {
  requireAdmin(request);
  const uid = asText(request.data?.uid, "designer UID");
  const decision = request.data?.decision;
  if (decision !== "approved" && decision !== "rejected") throw new HttpsError("invalid-argument", "Invalid decision.");
  const application = db.collection("tailor_applications").doc(uid);
  const snap = await application.get();
  if (!snap.exists) throw new HttpsError("not-found", "Application not found.");
  const data = snap.data()!;
  const batch = db.batch();
  batch.set(db.collection("tailors").doc(uid), {
    name: data.businessName, phone: data.contactPhone, location: data.location,
    specialties: data.specialties, isVerified: decision === "approved",
    isActive: decision === "approved", updatedAt: FieldValue.serverTimestamp()
  }, { merge: true });
  batch.update(application, { status: decision, reviewedAt: FieldValue.serverTimestamp() });
  await batch.commit();
  return { uid, status: decision };
});


/** Platform admin attaches an existing Paystack NGN subaccount to an approved marketplace seller. */
export const setMarketplaceSellerSubaccount = onCall({ secrets: [paystackSecret] }, async (request) => {
  requireAdmin(request);
  const uid = asText(request.data?.sellerUid, "seller UID");
  const code = asText(request.data?.subaccountCode, "Paystack subaccount code", 80);
  if (!/^ACCT_[A-Za-z0-9]+$/.test(code)) throw new HttpsError("invalid-argument", "Enter a valid Paystack subaccount code.");
  const sellerRef = db.collection("users").doc(uid);
  const seller = await sellerRef.get();
  if (!seller.exists || !["tailor", "supplier"].includes(String(seller.get("role") ?? ""))) {
    throw new HttpsError("failed-precondition", "Only a registered tailor or supplier can receive a marketplace subaccount.");
  }
  if (seller.get("role") === "supplier" && seller.get("isVerifiedVendor") !== true) {
    throw new HttpsError("failed-precondition", "Verify the supplier before configuring payouts.");
  }
  if (seller.get("role") === "tailor") {
    const tailor = await db.collection("tailors").doc(uid).get();
    if (!tailor.exists || tailor.get("isVerified") !== true || tailor.get("isActive") !== true) {
      throw new HttpsError("failed-precondition", "Verify the designer before configuring payouts.");
    }
  }
  const result = await paystackJson("/subaccount/" + encodeURIComponent(code), { method: "GET" });
  const data = result.data as Record<string, any>;
  if (data.active !== true || data.currency !== "NGN" ||
      Number(data.percentage_charge) !== MARKETPLACE_PLATFORM_PERCENT) {
    throw new HttpsError("failed-precondition", "The Paystack subaccount must be active, use NGN and have percentage_charge set to 20.");
  }
  await sellerRef.update({
    paystackSubaccountCode: code,
    paystackSubaccountConfiguredAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp()
  });
  return { sellerUid: uid, configured: true, platformCommissionPercent: MARKETPLACE_PLATFORM_PERCENT };
});

/** Supplier accounts are application-based; users cannot grant themselves vendor privileges. */
export const submitSupplierApplication = onCall(async (request) => {
  const auth = requireUser(request);
  const businessName = asText(request.data?.businessName, "business name");
  const phone = asText(request.data?.contactPhone, "contact phone", 30);
  const location = asText(request.data?.location, "business location", 120);
  const categories = request.data?.categories;
  if (!Array.isArray(categories) || categories.length < 1 || categories.length > 5 ||
      categories.some((item: unknown) => !["Fabrics", "Sewing Machines", "Threads & Needles", "Mannequins", "Accessories"].includes(String(item)))) {
    throw new HttpsError("invalid-argument", "Choose at least one valid supplier category.");
  }
  const userRef = db.collection("users").doc(auth.uid);
  const user = await userRef.get();
  if (user.exists && user.get("role") === "tailor") {
    throw new HttpsError("failed-precondition", "A tailor account cannot be converted to a supplier account. Contact FitCheck support to review your account.");
  }
  const applicationRef = db.collection("supplier_applications").doc(auth.uid);
  const existing = await applicationRef.get();
  if (existing.exists && existing.get("status") === "pending") {
    throw new HttpsError("already-exists", "Your supplier application is already awaiting review.");
  }
  const batch = db.batch();
  batch.set(applicationRef, {
    uid: auth.uid, businessName, contactPhone: phone, location,
    categories, status: "pending",
    submittedAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp()
  }, { merge: true });
  batch.set(userRef, {
    uid: auth.uid,
    role: "customer",
    fullName: String(user.get("fullName") ?? auth.token.name ?? ""),
    email: String(auth.token.email ?? user.get("email") ?? ""),
    phoneNumber: String(auth.token.phone_number ?? user.get("phoneNumber") ?? phone),
    supplierApplicationStatus: "pending",
    updatedAt: FieldValue.serverTimestamp(),
    ...(user.exists ? {} : { createdAt: FieldValue.serverTimestamp() })
  }, { merge: true });
  await batch.commit();
  return { status: "pending" };
});

/** Platform admin approves a supplier; only this function can grant supplier publishing rights. */
export const reviewSupplierApplication = onCall(async (request) => {
  requireAdmin(request);
  const uid = asText(request.data?.uid, "supplier UID");
  const decision = request.data?.decision;
  if (decision !== "approved" && decision !== "rejected") {
    throw new HttpsError("invalid-argument", "Choose approved or rejected.");
  }
  const applicationRef = db.collection("supplier_applications").doc(uid);
  const application = await applicationRef.get();
  if (!application.exists || application.get("status") !== "pending") {
    throw new HttpsError("not-found", "Pending supplier application not found.");
  }
  const userRef = db.collection("users").doc(uid);
  const batch = db.batch();
  batch.update(applicationRef, {
    status: decision,
    reviewedAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp()
  });
  batch.set(userRef, {
    ...(decision === "approved" ? { role: "supplier", isVerifiedVendor: true } : { supplierApplicationStatus: "rejected" }),
    supplierApplicationStatus: decision,
    supplierReviewedAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp()
  }, { merge: true });
  await batch.commit();
  return { uid, status: decision };
});

/** Requires recent sign-in. Private user subcollections and uploaded body-scan files are removed. */
export const deleteMyAccount = onCall(async (request) => {
  const auth = requireUser(request);
  const authTime = Number(auth.token.auth_time ?? 0);
  if (!authTime || Date.now() / 1000 - authTime > 5 * 60) {
    throw new HttpsError("failed-precondition", "For your security, sign out and sign in again before deleting your account.");
  }
  const uid = auth.uid;
  const [products, customerOrders, tailorOrders, savedLooks, customerReviews, tailorReviews,
    customerDisputes, tailorDisputes, openedDisputes] = await Promise.all([
    db.collection("tailor_products").where("ownerUid", "==", uid).get(),
    db.collection("orders").where("customerId", "==", uid).get(),
    db.collection("orders").where("tailorId", "==", uid).get(),
    db.collection("saved_looks").where("userId", "==", uid).get(),
    db.collection("reviews").where("customerId", "==", uid).get(),
    db.collection("reviews").where("tailorId", "==", uid).get(),
    db.collection("order_disputes").where("customerId", "==", uid).get(),
    db.collection("order_disputes").where("tailorId", "==", uid).get(),
    db.collection("order_disputes").where("openedBy", "==", uid).get()
  ]);

  try {
    await getStorage().bucket().deleteFiles({ prefix: `users/${uid}/` });
  } catch (error) {
    console.error("Storage cleanup failed during account deletion", error);
    throw new HttpsError("internal", "Some uploaded files could not be removed. Your account data has not yet been deleted; please retry or contact FitCheck support.");
  }

  const writer = db.bulkWriter();
  for (const product of products.docs) writer.delete(product.ref);
  for (const look of savedLooks.docs) writer.delete(look.ref);

  const orderRefs = new Map<string, (typeof customerOrders.docs)[number]>();
  for (const order of [...customerOrders.docs, ...tailorOrders.docs]) orderRefs.set(order.id, order);
  for (const order of orderRefs.values()) {
    const patch: Record<string, unknown> = { updatedAt: FieldValue.serverTimestamp() };
    if (order.get("customerId") === uid) {
      patch.customerId = "deleted_account";
      patch.customerDeleted = true;
      patch.measurementSnapshot = {};
      patch.paymentEmail = FieldValue.delete();
      patch.paystackAuthorizationUrl = FieldValue.delete();
    }
    if (order.get("tailorId") === uid) {
      patch.tailorId = "deleted_account";
      patch.tailorDeleted = true;
    }
    writer.update(order.ref, patch);
  }

  const reviewRefs = new Map<string, (typeof customerReviews.docs)[number]>();
  for (const review of [...customerReviews.docs, ...tailorReviews.docs]) reviewRefs.set(review.id, review);
  for (const review of reviewRefs.values()) writer.delete(review.ref);

  const disputeRefs = new Map<string, (typeof customerDisputes.docs)[number]>();
  for (const dispute of [...customerDisputes.docs, ...tailorDisputes.docs, ...openedDisputes.docs]) {
    disputeRefs.set(dispute.id, dispute);
  }
  for (const dispute of disputeRefs.values()) {
    const patch: Record<string, unknown> = {
      updatedAt: FieldValue.serverTimestamp(),
      description: "[redacted after account deletion]",
      participantDeleted: true
    };
    if (dispute.get("customerId") === uid) patch.customerId = "deleted_account";
    if (dispute.get("tailorId") === uid) patch.tailorId = "deleted_account";
    if (dispute.get("openedBy") === uid) patch.openedBy = "deleted_account";
    writer.update(dispute.ref, patch);
  }

  await writer.close();
  await db.recursiveDelete(db.collection("users").doc(uid));
  await db.recursiveDelete(db.collection("tailors").doc(uid));
  await db.recursiveDelete(db.collection("tailor_applications").doc(uid));
  // Keep a server-only tombstone so a surviving Better Auth credential cannot
  // recreate a deleted Firebase identity through the custom-token bridge.
  await db.collection("deleted_auth_identities").doc(uid).set({
    deletedAt: FieldValue.serverTimestamp(),
  });
  await getAuth().deleteUser(uid);
  return { deleted: true };
});

/** Push notification fan-out for booking/order changes. Tokens are private to each user. */
export const notifyOrderParticipants = onDocumentWritten("orders/{orderId}", async (event) => {
  const before = event.data?.before.data();
  const after = event.data?.after.data();
  if (!after || (before && before.status === after.status && before.paymentStatus === after.paymentStatus)) return;
  const recipients = new Set<string>([String(after.customerId ?? ""), String(after.tailorId ?? "")]);
  recipients.delete("");
  const messages = [];
  for (const uid of recipients) {
    const tokens = await db.collection("users").doc(uid).collection("device_tokens").get();
    const tokensToSend = tokens.docs.map((doc) => doc.id).filter(Boolean);
    if (!tokensToSend.length) continue;
    const status = String(after.status ?? "updated").replaceAll("_", " ");
    const payment = after.paymentStatus === "paid" ? " Payment received." : "";
    const result = await import("firebase-admin/messaging").then(({ getMessaging }) =>
      getMessaging().sendEachForMulticast({
        tokens: tokensToSend,
        notification: { title: "FitCheck booking update", body: `Your booking is now ${status}.${payment}` },
        data: { orderId: event.params.orderId, status: String(after.status ?? "") }
      })
    );
    result.responses.forEach((response, index) => {
      if (!response.success && response.error?.code === "messaging/registration-token-not-registered") {
        void tokens.docs[index]?.ref.delete();
      }
    });
  }
});


/** Exchange a Better Auth session for a Firebase custom token.
 *
 * The Better Auth cookie is validated by the deployed Better Auth API before
 * any Firebase token is minted. Existing Firebase accounts are never silently
 * linked by email: a conflicting legacy identity is rejected to prevent
 * account takeover. Existing Firebase sign-in providers remain available.
 */
export const exchangeBetterAuthSession = onCall({ region: "africa-south1" }, async (request) => {
  const sessionCookie = asText(request.data?.sessionCookie, "session cookie", 4096);
  const cookieName = sessionCookie.slice(0, sessionCookie.indexOf("="));
  if (
    !["better-auth.session_token", "__Secure-better-auth.session_token",
      "__Host-better-auth.session_token"].includes(cookieName) ||
    /[\r\n]/.test(sessionCookie)
  ) {
    throw new HttpsError("unauthenticated", "Your authentication session is invalid. Please sign in again.");
  }

  const authBaseUrl = "https://fitcheck-one-theta.vercel.app";
  const sessionResponse = await fetch(authBaseUrl + "/api/auth/get-session", {
    method: "GET",
    headers: {
      cookie: sessionCookie,
      origin: authBaseUrl,
      accept: "application/json",
    },
    cache: "no-store",
  });

  if (!sessionResponse.ok) {
    throw new HttpsError("unauthenticated", "Your authentication session has expired. Please sign in again.");
  }

  const sessionPayload = await sessionResponse.json() as {
    user?: { id?: string; email?: string; name?: string; emailVerified?: boolean };
  };
  const user = sessionPayload.user;
  const uid = user?.id?.trim();
  const email = user?.email?.trim().toLowerCase();

  if (!uid || !email || uid.length > 128 || !email.includes("@")) {
    throw new HttpsError("unauthenticated", "The Better Auth session does not contain a valid user.");
  }

  const deletedIdentity = await db.collection("deleted_auth_identities").doc(uid).get();
  if (deletedIdentity.exists) {
    throw new HttpsError("permission-denied", "This FitCheck account has been deleted.");
  }

  let firebaseUser: import("firebase-admin/auth").UserRecord;
  try {
    firebaseUser = await getAuth().getUser(uid);
    if (firebaseUser.email?.toLowerCase() !== email) {
      throw new HttpsError("failed-precondition", "This FitCheck identity is already linked to a different email.");
    }
  } catch (error) {
    if (error instanceof HttpsError) throw error;
    if ((error as { code?: string }).code !== "auth/user-not-found") throw error;

    try {
      const existingByEmail = await getAuth().getUserByEmail(email);
      if (existingByEmail.uid !== uid) {
        throw new HttpsError(
          "failed-precondition",
          "This email already belongs to an existing FitCheck sign-in. Use your original Google, Apple, phone or Firebase login method.",
        );
      }
      firebaseUser = existingByEmail;
    } catch (lookupError) {
      if (lookupError instanceof HttpsError) throw lookupError;
      if ((lookupError as { code?: string }).code !== "auth/user-not-found") throw lookupError;
      firebaseUser = await getAuth().createUser({
        uid,
        email,
        displayName: user?.name?.trim() || undefined,
        emailVerified: user?.emailVerified === true,
      });
    }
  }

  if (firebaseUser.disabled) {
    throw new HttpsError("permission-denied", "This FitCheck account is disabled.");
  }

  const firebaseCustomToken = await getAuth().createCustomToken(firebaseUser.uid, {
    betterAuthUserId: uid,
  });
  return { firebaseCustomToken, uid: firebaseUser.uid };
});
