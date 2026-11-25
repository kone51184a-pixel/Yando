import { timingSafeEqual } from "node:crypto";
import { FieldValue } from "firebase-admin/firestore";
import { logger } from "firebase-functions/v2";
import { HttpsError, onCall, onRequest } from "firebase-functions/v2/https";
import { db } from "../shared/firebase";
import { getAppConfig } from "../shared/config";
import { parseRideId, requireAuth } from "../shared/validate";

/**
 * Paiement Orange Money / Moov Money : À BRANCHER quand l'agrégateur sera choisi
 * (CinetPay, PayDunya, ou accord direct avec l'opérateur — point à valider avec le professeur).
 *
 * Principe (cahier des charges, section 7) : le paiement n'est JAMAIS validé par le téléphone.
 * 1. L'app appelle initiateMobileMoneyPayment → le serveur demande un lien/USSD à l'agrégateur.
 * 2. Le passager valide sur son téléphone (code secret Orange/Moov).
 * 3. L'agrégateur appelle mobileMoneyWebhook → on vérifie auprès de lui, puis payments/{rideId}.status = "paid".
 */
export const initiateMobileMoneyPayment = onCall(async (request) => {
  const uid = requireAuth(request);
  const rideId = parseRideId((request.data as { rideId?: unknown })?.rideId);
  if (!(await getAppConfig()).mobileMoneyEnabled) {
    throw new HttpsError("failed-precondition", "Le paiement Mobile Money n'est pas activé. Payez en espèces.");
  }
  const payment = (await db.doc(`payments/${rideId}`).get()).data();
  if (!payment || payment.passengerId !== uid) throw new HttpsError("not-found", "Paiement introuvable.");
  if (payment.status === "paid") return { status: "paid" };

  // TODO : appeler l'API de l'agrégateur ici et renvoyer { paymentUrl } ou les instructions USSD.
  throw new HttpsError("unimplemented", "Paiement Mobile Money pas encore disponible. Payez en espèces.");
});

export const mobileMoneyWebhook = onRequest(async (req, res) => {
  if (req.method !== "POST") {
    res.status(405).send("Method Not Allowed");
    return;
  }
  if (!(await getAppConfig()).mobileMoneyEnabled) {
    res.status(503).send("Mobile Money désactivé");
    return;
  }
  const secret = process.env.MOBILE_MONEY_WEBHOOK_SECRET ?? "";
  const received = String(req.get("x-webhook-secret") ?? "");
  if (!secret || !safeEqual(secret, received)) {
    res.status(401).send("Unauthorized");
    return;
  }

  const { rideId, transactionId, status, amount } = (req.body ?? {}) as Record<string, unknown>;
  if (typeof rideId !== "string" || !/^[A-Za-z0-9_-]{1,64}$/.test(rideId) || typeof transactionId !== "string") {
    res.status(400).send("Bad Request");
    return;
  }

  const paymentRef = db.doc(`payments/${rideId}`);
  const payment = (await paymentRef.get()).data();
  // Le paiement doit exister, être en attente et être de type Mobile Money (un webhook ne touche jamais une course payée en espèces).
  if (!payment || payment.status !== "pending" || payment.method === "cash") {
    res.status(409).send("Paiement non modifiable");
    return;
  }
  if (status === "SUCCESS") {
    // Le montant annoncé doit correspondre à la course (prix + frais d'annulation encaissés).
    const expected = (payment.amount as number) + ((payment.feesCollected as number | undefined) ?? 0);
    if (typeof amount !== "number" || amount !== expected) {
      logger.warn("Montant Mobile Money inattendu", { rideId, amount, expected });
      res.status(409).send("Montant inattendu");
      return;
    }
    // On ne croit pas le message seul : on redemande le statut à l'agrégateur.
    if (!(await verifyTransactionWithProvider(transactionId, expected))) {
      logger.warn("Transaction non confirmée par l'agrégateur", { rideId, transactionId });
      res.status(409).send("Transaction non confirmée");
      return;
    }
    await paymentRef.update({ status: "paid", transactionId, paidAt: FieldValue.serverTimestamp() });
  } else {
    logger.info("Paiement Mobile Money non abouti", { rideId, transactionId, status });
    await paymentRef.update({ status: "failed", transactionId });
  }
  res.status(200).send("OK");
});

/**
 * À BRANCHER avec l'API de l'agrégateur choisi (CinetPay, PayDunya...) : demander le statut de la
 * transaction et vérifier montant + statut. Tant que ce n'est pas fait, on refuse (sécurité par défaut).
 */
async function verifyTransactionWithProvider(_transactionId: string, _expectedAmount: number): Promise<boolean> {
  return false;
}

function safeEqual(a: string, b: string): boolean {
  const ba = Buffer.from(a);
  const bb = Buffer.from(b);
  return ba.length === bb.length && timingSafeEqual(ba, bb);
}
