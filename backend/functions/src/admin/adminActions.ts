import { FieldValue } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { auth, db, rtdb } from "../shared/firebase";
import { notify } from "../shared/notify";
import { VEHICLE_CLASSES } from "../shared/types";
import { rateLimit } from "../shared/rateLimit";
import { requireAdmin, requireDriver } from "../shared/validate";

/**
 * Validation d'un chauffeur par l'admin après vérification des documents.
 * Entrée : { driverId, approve: boolean, reason? }
 * Donne le "custom claim" driver:true, nécessaire pour toutes les fonctions chauffeur.
 * Le chauffeur doit rafraîchir son token (getIdToken(true)) pour en profiter.
 */
export const validateDriver = onCall(async (request) => {
  const adminUid = requireAdmin(request);
  const data = (request.data ?? {}) as { driverId?: unknown; approve?: unknown; reason?: unknown };
  if (typeof data.driverId !== "string" || typeof data.approve !== "boolean") {
    throw new HttpsError("invalid-argument", "driverId et approve sont obligatoires.");
  }
  const driverId = data.driverId;
  const approve = data.approve;
  const reason = typeof data.reason === "string" ? data.reason.slice(0, 300) : null;

  const driverRef = db.doc(`drivers/${driverId}`);
  if (!(await driverRef.get()).exists) throw new HttpsError("not-found", "Chauffeur introuvable.");

  const user = await auth.getUser(driverId).catch((err: { code?: string }) => {
    if (err.code === "auth/user-not-found") {
      throw new HttpsError("failed-precondition", "Ce chauffeur n'a pas de compte de connexion.");
    }
    throw err;
  });
  await auth.setCustomUserClaims(driverId, { ...(user.customClaims ?? {}), driver: approve });
  // Un refus (ou un retrait) coupe aussi les sessions déjà ouvertes : le token garde sinon ses droits ~1 h.
  if (!approve) await auth.revokeRefreshTokens(driverId);
  await driverRef.update({
    status: approve ? "approved" : "rejected",
    rejectionReason: approve ? null : reason,
    reviewedBy: adminUid,
    reviewedAt: FieldValue.serverTimestamp(),
  });

  await notify(
    "drivers",
    driverId,
    { type: approve ? "driver_approved" : "driver_rejected" },
    approve
      ? { title: "Compte validé", body: "Vous pouvez passer en ligne." }
      : { title: "Compte refusé", body: reason ?? "Vérifiez vos documents." },
  );
  return { ok: true };
});

/**
 * Suspend ou réactive un chauffeur. Entrée : { driverId, suspend: boolean, reason? }
 * Suspension : droits chauffeur retirés, sessions coupées, mis hors ligne tout de suite.
 * Si le chauffeur a une course en cours, l'admin la traite avec adminCancelRide / adminCompleteRide.
 */
export const suspendDriver = onCall(async (request) => {
  const adminUid = requireAdmin(request);
  const data = (request.data ?? {}) as { driverId?: unknown; suspend?: unknown; reason?: unknown };
  if (typeof data.driverId !== "string" || typeof data.suspend !== "boolean") {
    throw new HttpsError("invalid-argument", "driverId et suspend sont obligatoires.");
  }
  const driverId = data.driverId;
  const suspend = data.suspend;
  const driverRef = db.doc(`drivers/${driverId}`);
  const snap = await driverRef.get();
  if (!snap.exists) throw new HttpsError("not-found", "Chauffeur introuvable.");
  if (suspend && snap.get("status") !== "approved") throw new HttpsError("failed-precondition", "Ce chauffeur n'est pas actif.");
  if (!suspend && snap.get("status") !== "suspended") throw new HttpsError("failed-precondition", "Ce chauffeur n'est pas suspendu.");

  const user = await auth.getUser(driverId);
  await auth.setCustomUserClaims(driverId, { ...(user.customClaims ?? {}), driver: !suspend });
  if (suspend) {
    await auth.revokeRefreshTokens(driverId);
    await rtdb.ref(`driverLocations/${driverId}`).update({ online: false });
  }
  await driverRef.update({
    status: suspend ? "suspended" : "approved",
    suspensionReason: suspend && typeof data.reason === "string" ? data.reason.slice(0, 300) : null,
    reviewedBy: adminUid,
    reviewedAt: FieldValue.serverTimestamp(),
  });
  await notify(
    "drivers",
    driverId,
    { type: suspend ? "driver_suspended" : "driver_reactivated" },
    suspend
      ? { title: "Compte suspendu", body: "Contactez le support." }
      : { title: "Compte réactivé", body: "Vous pouvez de nouveau passer en ligne." },
  );
  return { ok: true };
});

/**
 * Un chauffeur validé demande à changer son profil (véhicule, photo, nom, documents).
 * Rien n'est modifié tout de suite : l'admin approuve avec reviewProfileChange.
 * Seule la gamme (moto/standard/confort) est réservée à l'admin.
 * Entrée : { name?, photoUrl?, vehicle?: {model,color,plate}, documents? }
 */
export const requestProfileChange = onCall(async (request) => {
  const uid = requireDriver(request);
  const data = (request.data ?? {}) as Record<string, unknown>;
  const changes: Record<string, unknown> = {};
  if (typeof data.name === "string" && data.name.trim()) changes.name = data.name.trim().slice(0, 80);
  if (typeof data.photoUrl === "string" && data.photoUrl.startsWith("https://")) changes.photoUrl = data.photoUrl.slice(0, 500);
  if (data.vehicle && typeof data.vehicle === "object") {
    const v = data.vehicle as Record<string, unknown>;
    const clean = (x: unknown) => (typeof x === "string" ? x.trim().slice(0, 40) : "");
    changes.vehicle = { model: clean(v.model), color: clean(v.color), plate: clean(v.plate) };
  }
  if (data.documents && typeof data.documents === "object" && !Array.isArray(data.documents)) {
    const docs: Record<string, string> = {};
    for (const [k, v] of Object.entries(data.documents as Record<string, unknown>).slice(0, 10)) {
      if (typeof v === "string") docs[k.slice(0, 30)] = v.slice(0, 500);
    }
    changes.documents = docs;
  }
  if (Object.keys(changes).length === 0) throw new HttpsError("invalid-argument", "Rien à modifier.");
  await rateLimit(uid, "requestProfileChange", 5, 3600);
  const ref = db.collection("profileChangeRequests").doc();
  await ref.set({ driverId: uid, changes, status: "pending", createdAt: FieldValue.serverTimestamp() });
  return { ok: true, requestId: ref.id };
});

/** L'admin approuve ou refuse une demande de changement. Entrée : { requestId, approve, vehicleClass? } */
export const reviewProfileChange = onCall(async (request) => {
  const adminUid = requireAdmin(request);
  const data = (request.data ?? {}) as { requestId?: unknown; approve?: unknown; vehicleClass?: unknown };
  if (typeof data.requestId !== "string" || typeof data.approve !== "boolean") {
    throw new HttpsError("invalid-argument", "requestId et approve sont obligatoires.");
  }
  const reqRef = db.doc(`profileChangeRequests/${data.requestId}`);
  await db.runTransaction(async (t) => {
    const snap = await t.get(reqRef);
    if (!snap.exists || snap.get("status") !== "pending") throw new HttpsError("failed-precondition", "Demande introuvable ou déjà traitée.");
    if (data.approve) {
      const changes = { ...(snap.get("changes") as Record<string, unknown>) };
      if (data.vehicleClass !== undefined) {
        if (typeof data.vehicleClass !== "string" || !(VEHICLE_CLASSES as readonly string[]).includes(data.vehicleClass)) {
          throw new HttpsError("invalid-argument", "Gamme invalide.");
        }
        changes.vehicleClass = data.vehicleClass;
      }
      t.update(db.doc(`drivers/${snap.get("driverId")}`), changes);
    }
    t.update(reqRef, { status: data.approve ? "approved" : "rejected", reviewedBy: adminUid, reviewedAt: FieldValue.serverTimestamp() });
  });
  return { ok: true };
});
