import { createHmac, timingSafeEqual } from "node:crypto";
import { initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { getStorage } from "firebase-admin/storage";
import { onCall, onRequest, HttpsError } from "firebase-functions/v2/https";
import { onDocumentWritten } from "firebase-functions/v2/firestore";
import { defineSecret } from "firebase-functions/params";
import { setGlobalOptions } from "firebase-functions/v2";

initializeApp();
setGlobalOptions({ region: "africa-south1", maxInstances: 10 });

const db = getFirestore();
const paystackSecret = defineSecret("PAYSTACK_SECRET_KEY");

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
