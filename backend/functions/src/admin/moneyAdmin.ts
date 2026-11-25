import { FieldValue } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { db } from "../shared/firebase";
import { notify } from "../shared/notify";
import { parseRideId, requireAdmin } from "../shared/validate";

/**
 * L'admin enregistre qu'un chauffeur a reversé de l'argent (commission des courses payées en espèces).
 * Entrée : { driverId, amount (FCFA entier > 0), note? }
 * Diminue drivers/{id}.commissionDue et garde une trace dans commissionPayments (historique).
 * Le montant ne peut pas dépasser ce que le chauffeur doit.
 */
export const recordCommissionPayment = onCall(async (request) => {
  const adminUid = requireAdmin(request);
  const data = (request.data ?? {}) as { driverId?: unknown; amount?: unknown; note?: unknown };
  if (typeof data.driverId !== "string" || !data.driverId) throw new HttpsError("invalid-argument", "driverId manquant.");
  if (typeof data.amount !== "number" || !Number.isInteger(data.amount) || data.amount <= 0) {
    throw new HttpsError("invalid-argument", "Le montant doit être un nombre entier positif (FCFA).");
  }
  const amount = data.amount;
  const note = typeof data.note === "string" ? data.note.slice(0, 200) : null;
  const driverRef = db.doc(`drivers/${data.driverId}`);
  const paymentRef = db.collection("commissionPayments").doc();

  const balance = await db.runTransaction(async (t) => {
    const driver = await t.get(driverRef);
    if (!driver.exists) throw new HttpsError("not-found", "Chauffeur introuvable.");
    const due = (driver.get("commissionDue") as number | undefined) ?? 0;
    if (amount > due) throw new HttpsError("failed-precondition", `Ce chauffeur doit ${due} FCFA, pas ${amount}.`);
    t.update(driverRef, { commissionDue: FieldValue.increment(-amount) });
    t.set(paymentRef, {
      driverId: data.driverId,
      amount,
      note,
      recordedBy: adminUid,
      balanceAfter: due - amount,
      createdAt: FieldValue.serverTimestamp(),
    });
    return due - amount;
  });
  await notify("drivers", data.driverId as string, { type: "commission_received" }, { title: "Paiement reçu", body: `${amount} FCFA enregistrés. Reste à payer : ${balance} FCFA.` });
  return { ok: true, balance };
});

/**
 * Paiement Mobile Money ou virement confirmé À LA MAIN par l'admin (en attendant l'agrégateur) :
 * il a vérifié le SMS / la capture de transaction. Entrée : { rideId, reference }
 */
export const confirmPaymentManually = onCall(async (request) => {
  const adminUid = requireAdmin(request);
  const data = (request.data ?? {}) as { rideId?: unknown; reference?: unknown };
  const rideId = parseRideId(data.rideId);
  if (typeof data.reference !== "string" || data.reference.trim().length < 3) {
    throw new HttpsError("invalid-argument", "Indiquez la référence de la transaction (SMS ou reçu).");
  }
  const paymentRef = db.doc(`payments/${rideId}`);
  await db.runTransaction(async (t) => {
    const payment = (await t.get(paymentRef)).data();
    if (!payment) throw new HttpsError("not-found", "Paiement introuvable.");
    if (payment.status === "paid") throw new HttpsError("already-exists", "Déjà payé.");
    t.update(paymentRef, {
      status: "paid",
      manualReference: data.reference,
      confirmedBy: adminUid,
      paidAt: FieldValue.serverTimestamp(),
    });
  });
  return { ok: true };
});
