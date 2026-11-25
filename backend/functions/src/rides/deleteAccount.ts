import { getStorage } from "firebase-admin/storage";
import { logger } from "firebase-functions/v2";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { auth, db, rtdb } from "../shared/firebase";
import { ACTIVE_STATUSES } from "../shared/types";
import { requireAuth } from "../shared/validate";

/**
 * Suppression de son propre compte (obligatoire pour Google Play / App Store, et pour la vie privée).
 * Entrée : { confirm: true }
 * - Refusée si une course est en cours, ou si un chauffeur doit encore de la commission.
 * - Supprime : profil, documents et photos (Storage), position, liens de partage, signalements écrits,
 *   compte de connexion.
 * - Garde, rendues anonymes : les courses et paiements terminés (obligation comptable) — le nom
 *   est remplacé par "Compte supprimé" et le jeton de notification retiré.
 */
export const deleteAccount = onCall(async (request) => {
  const uid = requireAuth(request);
  if ((request.data as { confirm?: unknown } | undefined)?.confirm !== true) {
    throw new HttpsError("invalid-argument", "Confirmation obligatoire (confirm: true).");
  }

  const asPassenger = await db.collection("rides").where("passengerId", "==", uid).get();
  const asDriver = await db.collection("rides").where("driverId", "==", uid).get();
  if ([...asPassenger.docs, ...asDriver.docs].some((d) => ACTIVE_STATUSES.includes(d.get("status")))) {
    throw new HttpsError("failed-precondition", "Terminez ou annulez votre course en cours avant de supprimer le compte.");
  }
  const driverSnap = await db.doc(`drivers/${uid}`).get();
  if (driverSnap.exists && ((driverSnap.get("commissionDue") as number | undefined) ?? 0) > 0) {
    throw new HttpsError("failed-precondition", "Une commission reste à régler. Contactez l'administration.");
  }

  // Courses : anonymisation (on garde le montant et les trajets pour la comptabilité).
  const batch = db.batch();
  for (const d of asPassenger.docs) batch.update(d.ref, { passengerName: "Compte supprimé" });
  for (const d of asDriver.docs) batch.update(d.ref, { driver: { name: "Compte supprimé", photoUrl: null, rating: null, vehicle: null } });
  await batch.commit();

  // Liens de partage et signalements écrits par la personne.
  for (const col of ["shareLinks", "reports"]) {
    const field = col === "shareLinks" ? "passengerId" : "reporterId";
    const q = await db.collection(col).where(field, "==", uid).get();
    await Promise.all(q.docs.map((d) => d.ref.delete()));
  }

  // Profils (+ sous-collections dailyStats).
  await db.recursiveDelete(db.doc(`users/${uid}`));
  await db.recursiveDelete(db.doc(`drivers/${uid}`));
  await rtdb.ref(`driverLocations/${uid}`).remove();
  await rtdb.ref(`driverTrackers/${uid}`).remove();

  // Fichiers (documents du chauffeur, photo de profil). Un échec ne doit pas bloquer la suppression du compte.
  try {
    const bucket = getStorage().bucket();
    await Promise.all([bucket.deleteFiles({ prefix: `drivers/${uid}/` }), bucket.deleteFiles({ prefix: `profiles/${uid}/` })]);
  } catch (err) {
    logger.warn("Fichiers non supprimés", { uid, err: String(err) });
  }

  await auth.deleteUser(uid);
  logger.info("Compte supprimé", { uid });
  return { ok: true };
});
