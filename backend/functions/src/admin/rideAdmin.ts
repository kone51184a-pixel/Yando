import { FieldValue } from "firebase-admin/firestore";
import { logger } from "firebase-functions/v2";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { stopTracking } from "../matching/tracking";
import { finishRide } from "../rides/driverActions";
import { getAppConfig } from "../shared/config";
import { db } from "../shared/firebase";
import { notify } from "../shared/notify";
import { ACTIVE_STATUSES, RideStatus } from "../shared/types";
import { parseRideId, requireAdmin } from "../shared/validate";

function reasonOf(value: unknown): string | null {
  return typeof value === "string" && value.trim() ? value.trim().slice(0, 300) : null;
}

/**
 * Annule n'importe quelle course active (y compris "in_progress", que l'app ne peut pas annuler).
 * Sert à débloquer une course coincée. Aucun frais pour le passager. Libère le chauffeur.
 * Entrée : { rideId, reason? }
 */
export async function cancelRideAsSystem(
  rideId: string,
  by: "admin" | "system",
  reason: string | null,
  adminId?: string,
): Promise<{ driverId: string | null; passengerId: string }> {
  const rideRef = db.doc(`rides/${rideId}`);
  return db.runTransaction(async (t) => {
    const ride = (await t.get(rideRef)).data();
    if (!ride) throw new HttpsError("not-found", "Course introuvable.");
    if (!ACTIVE_STATUSES.includes(ride.status as RideStatus)) {
      throw new HttpsError("failed-precondition", "Cette course n'est plus active.");
    }
    // Firestore exige toutes les lectures AVANT la première écriture dans une transaction.
    const driverRef = ride.driverId ? db.doc(`drivers/${ride.driverId}`) : null;
    const driver = driverRef ? await t.get(driverRef) : null;
    t.update(rideRef, {
      status: "cancelled",
      cancelledBy: by,
      cancelReason: reason,
      cancellationFee: 0,
      offer: null,
      cancelledAdminId: adminId ?? null,
      cancelledAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    // On ne libère le chauffeur que s'il est bien encore sur CETTE course.
    if (driverRef && driver?.get("currentRideId") === rideId) t.update(driverRef, { currentRideId: null });
    return { driverId: (ride.driverId as string | null) ?? null, passengerId: ride.passengerId as string };
  });
}

export const adminCancelRide = onCall(async (request) => {
  const adminUid = requireAdmin(request);
  const data = (request.data ?? {}) as { rideId?: unknown; reason?: unknown };
  const rideId = parseRideId(data.rideId);
  const reason = reasonOf(data.reason) ?? "Annulée par l'administration";
  const { driverId, passengerId } = await cancelRideAsSystem(rideId, "admin", reason, adminUid);
  await stopTracking(driverId);
  await notify("users", passengerId, { type: "ride_cancelled", rideId }, { title: "Course annulée", body: reason });
  if (driverId) await notify("drivers", driverId, { type: "ride_cancelled", rideId });
  logger.info("Course annulée par l'admin", { rideId, adminUid });
  return { ok: true };
});

/**
 * Termine à la place du chauffeur une course restée "in_progress" (téléphone éteint, oubli...).
 * Même calcul que completeRide (commission, frais, paiement). Entrée : { rideId }
 */
export const adminCompleteRide = onCall(async (request) => {
  const adminUid = requireAdmin(request);
  const rideId = parseRideId((request.data as { rideId?: unknown })?.rideId);
  const result = await finishRide(rideId, { adminId: adminUid });
  await stopTracking(result.driverId);
  await notify("users", result.passengerId, { type: "ride_completed", rideId }, { title: "Course terminée", body: `Montant : ${result.price + result.feesDue} FCFA` });
  logger.info("Course terminée par l'admin", { rideId, adminUid });
  return { ok: true, price: result.price, driverEarnings: result.driverEarnings };
});

/**
 * Nettoyage automatique (toutes les 15 min) des courses oubliées :
 * - "searching" depuis plus de 10 min (la recherche a planté) ;
 * - toute autre course active sans aucune activité depuis `stuckRideHours` (4 h par défaut).
 * Elles sont annulées sans frais et le chauffeur est libéré.
 */
export const cleanupStuckRides = onSchedule({ schedule: "every 15 minutes", timeZone: "UTC" }, async () => {
  const config = await getAppConfig();
  const now = Date.now();
  const searchingCutoff = now - 10 * 60 * 1000;
  const activeCutoff = now - config.stuckRideHours * 3600 * 1000;
  // Un seul champ filtré (updatedAt) : pas d'index composite à créer.
  const old = await db.collection("rides").where("updatedAt", "<", new Date(searchingCutoff)).limit(200).get();
  for (const doc of old.docs) {
    const status = doc.get("status") as RideStatus;
    if (!ACTIVE_STATUSES.includes(status)) continue;
    const updated = doc.get("updatedAt").toMillis() as number;
    if (status !== "searching" && updated > activeCutoff) continue;
    try {
      const { driverId } = await cancelRideAsSystem(doc.id, "system", "Course clôturée automatiquement (sans activité).");
      await stopTracking(driverId);
      logger.info("Course bloquée clôturée", { rideId: doc.id, status });
    } catch (err) {
      logger.warn("Nettoyage impossible", { rideId: doc.id, err: String(err) });
    }
  }
});
