import { HttpsError } from "firebase-functions/v2/https";
import { db } from "./firebase";

/**
 * Limite le nombre d'appels d'une même personne sur une période (anti-abus).
 * Exemple : rateLimit(uid, "createRide", 5, 10 * 60) → 5 commandes max par tranche de 10 minutes.
 * Stocké dans rateLimits/{uid}_{action}, illisible depuis les téléphones (voir firestore.rules).
 */
export async function rateLimit(uid: string, action: string, max: number, windowSeconds: number): Promise<void> {
  const ref = db.doc(`rateLimits/${uid}_${action}`);
  const now = Date.now();
  await db.runTransaction(async (t) => {
    const snap = await t.get(ref);
    const start = (snap.get("windowStart") as number | undefined) ?? 0;
    const count = (snap.get("count") as number | undefined) ?? 0;
    if (now - start > windowSeconds * 1000) {
      t.set(ref, { windowStart: now, count: 1 });
      return;
    }
    if (count >= max) {
      throw new HttpsError("resource-exhausted", "Trop de demandes. Réessayez dans quelques minutes.");
    }
    t.update(ref, { count: count + 1 });
  });
}
