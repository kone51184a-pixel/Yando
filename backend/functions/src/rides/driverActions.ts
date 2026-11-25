import { FieldValue, Timestamp } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { distanceBetween } from "geofire-common";
import { computeCommission } from "../pricing/formula";
import { getAppConfig } from "../shared/config";
import { db, rtdb } from "../shared/firebase";
import { notify } from "../shared/notify";
import { allowTracking, stopTracking } from "../matching/tracking";
import { parseRideId, requireActiveDriver, requireDriver } from "../shared/validate";

const MAX_PIN_ATTEMPTS = 5;
// Au-delà de cette distance entre le chauffeur et la destination, la fin de course est signalée à l'admin.
const MAX_DROPOFF_GAP_KM = 3;

/** Le chauffeur accepte la course qu'on lui propose. Transaction : un seul chauffeur peut gagner. */
export const acceptRide = onCall(async (request) => {
  const uid = requireDriver(request);
  const rideId = parseRideId((request.data as { rideId?: unknown })?.rideId);
  const rideRef = db.doc(`rides/${rideId}`);
  const driverRef = db.doc(`drivers/${uid}`);

  const passengerId = await db.runTransaction(async (t) => {
    const [rideSnap, driverSnap] = await Promise.all([t.get(rideRef), t.get(driverRef)]);
    const ride = rideSnap.data();
    const driver = driverSnap.data();
    if (!ride) throw new HttpsError("not-found", "Course introuvable.");
    if (!driver || driver.status !== "approved") throw new HttpsError("permission-denied", "Compte chauffeur non validé.");
    if (driver.currentRideId) throw new HttpsError("failed-precondition", "Vous avez déjà une course.");
    if (driver.vehicleClass !== ride.vehicleClass) {
      throw new HttpsError("failed-precondition", "Cette course demande une autre gamme de véhicule.");
    }
    if (ride.status !== "searching" || ride.offer?.driverId !== uid) {
      throw new HttpsError("failed-precondition", "Cette course n'est plus disponible.");
    }
    // 2 s de tolérance pour les réseaux lents.
    if ((ride.offer.expiresAt as Timestamp).toMillis() + 2000 < Date.now()) {
      throw new HttpsError("deadline-exceeded", "Le délai pour accepter est dépassé.");
    }

    const ratingCount = (driver.ratingCount as number) ?? 0;
    t.update(rideRef, {
      status: "driver_assigned",
      driverId: uid,
      driver: {
        name: driver.name ?? "",
        photoUrl: driver.photoUrl ?? null,
        rating: ratingCount > 0 ? Math.round((driver.ratingSum / ratingCount) * 10) / 10 : null,
        vehicle: driver.vehicle ?? null, // { model, color, plate }
      },
      offer: null,
      assignedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    t.update(driverRef, { currentRideId: rideId });
    return ride.passengerId as string;
  });

  await allowTracking(uid, passengerId);
  await notify(
    "users",
    passengerId,
    { type: "driver_assigned", rideId },
    { title: "Chauffeur trouvé", body: "Votre chauffeur arrive." },
  );
  return { ok: true };
});

/** Le chauffeur refuse : la recherche passe tout de suite au chauffeur suivant. */
export const declineRide = onCall(async (request) => {
  const uid = requireDriver(request);
  const rideId = parseRideId((request.data as { rideId?: unknown })?.rideId);
  const rideRef = db.doc(`rides/${rideId}`);
  await db.runTransaction(async (t) => {
    const ride = (await t.get(rideRef)).data();
    if (ride?.status === "searching" && ride.offer?.driverId === uid) {
      t.update(rideRef, { "offer.declined": true, updatedAt: FieldValue.serverTimestamp() });
    }
  });
  return { ok: true };
});

/** Le chauffeur signale qu'il est au point de départ. */
export const driverArrived = onCall(async (request) => {
  const uid = await requireActiveDriver(request);
  const rideId = parseRideId((request.data as { rideId?: unknown })?.rideId);
  const rideRef = db.doc(`rides/${rideId}`);
  const passengerId = await db.runTransaction(async (t) => {
    const ride = (await t.get(rideRef)).data();
    if (!ride || ride.driverId !== uid) throw new HttpsError("permission-denied", "Ce n'est pas votre course.");
    if (ride.status !== "driver_assigned") throw new HttpsError("failed-precondition", "Statut incorrect.");
    t.update(rideRef, {
      status: "driver_arrived",
      arrivedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    return ride.passengerId as string;
  });
  await notify(
    "users",
    passengerId,
    { type: "driver_arrived", rideId },
    { title: "Votre chauffeur est là", body: "Donnez-lui votre code à 4 chiffres." },
  );
  return { ok: true };
});

/** Démarrage de la course avec le code PIN donné par le passager. */
export const startRide = onCall(async (request) => {
  const uid = await requireActiveDriver(request);
  const data = (request.data ?? {}) as { rideId?: unknown; pin?: unknown };
  const rideId = parseRideId(data.rideId);
  const pin = typeof data.pin === "string" ? data.pin.trim() : "";
  if (!/^\d{4}$/.test(pin)) throw new HttpsError("invalid-argument", "Le code doit avoir 4 chiffres.");

  const rideRef = db.doc(`rides/${rideId}`);
  const pinRef = rideRef.collection("private").doc("pin");

  // On ne lance pas d'erreur dans la transaction en cas de mauvais code,
  // sinon le compteur de tentatives ne serait pas enregistré.
  const outcome = await db.runTransaction(async (t) => {
    const [rideSnap, pinSnap] = await Promise.all([t.get(rideRef), t.get(pinRef)]);
    const ride = rideSnap.data();
    if (!ride || ride.driverId !== uid) throw new HttpsError("permission-denied", "Ce n'est pas votre course.");
    if (ride.status !== "driver_assigned" && ride.status !== "driver_arrived") {
      throw new HttpsError("failed-precondition", "La course ne peut pas démarrer.");
    }
    const attempts = (ride.pinAttempts as number) ?? 0;
    if (attempts >= MAX_PIN_ATTEMPTS) return "locked" as const;
    if (pinSnap.get("pin") !== pin) {
      t.update(rideRef, { pinAttempts: attempts + 1 });
      return "wrong" as const;
    }
    t.update(rideRef, {
      status: "in_progress",
      startedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    return "ok" as const;
  });

  if (outcome === "locked") {
    throw new HttpsError("resource-exhausted", "Trop de codes faux. Contactez le support.");
  }
  if (outcome === "wrong") throw new HttpsError("permission-denied", "Code incorrect.");
  return { ok: true };
});

/**
 * Clôture une course "in_progress" (utilisée par le chauffeur ET par l'admin, voir adminCompleteRide).
 * Le prix facturé est le prix annoncé à la commande (enregistré dans la course).
 * - Espèces : le chauffeur encaisse tout. Il doit ensuite reverser la commission (+ les éventuels frais
 *   d'annulation d'une course précédente du passager) : on l'ajoute à drivers/{id}.commissionDue.
 *   L'admin l'enregistre quand il est payé (recordCommissionPayment).
 * - Mobile Money : paiement "pending" jusqu'à la confirmation (confirmPaymentManually ou webhook).
 * - Course suspecte (très courte, ou chauffeur loin de l'arrivée) : drapeau dans ride.flags, à vérifier par l'admin.
 * Le pourboire n'est PAS compté dans les gains de la course : il arrive plus tard (rateRide) et va dans "tips".
 */
export async function finishRide(rideId: string, actor: { driverId?: string; adminId?: string }) {
  const config = await getAppConfig();
  const rideRef = db.doc(`rides/${rideId}`);
  const paymentRef = db.doc(`payments/${rideId}`);
  const day = new Date().toISOString().slice(0, 10); // Bamako = UTC

  // Position du chauffeur, pour détecter une fin de course loin de la destination (lecture hors transaction).
  const rideForCheck = (await rideRef.get()).data();
  let farFromDropoff = false;
  if (!actor.adminId && rideForCheck?.dropoff && rideForCheck.driverId) {
    const loc = (await rtdb.ref(`driverLocations/${rideForCheck.driverId}`).get()).val() as
      | { lat: number; lng: number }
      | null;
    if (loc) {
      const d = distanceBetween([loc.lat, loc.lng], [rideForCheck.dropoff.lat, rideForCheck.dropoff.lng]);
      farFromDropoff = d > MAX_DROPOFF_GAP_KM;
    }
  }

  return db.runTransaction(async (t) => {
    const rideSnap = await t.get(rideRef);
    const ride = rideSnap.data();
    if (!ride) throw new HttpsError("not-found", "Course introuvable.");
    if (actor.driverId && ride.driverId !== actor.driverId) {
      throw new HttpsError("permission-denied", "Ce n'est pas votre course.");
    }
    if (ride.status !== "in_progress") throw new HttpsError("failed-precondition", "La course n'est pas en cours.");
    const driverId = ride.driverId as string;
    const driverRef = db.doc(`drivers/${driverId}`);
    const userRef = db.doc(`users/${ride.passengerId}`);
    const statsRef = driverRef.collection("dailyStats").doc(day);

    const price = ride.price as number;
    const feesDue = (ride.feesDue as number | undefined) ?? 0;
    const { commission, driverEarnings } = computeCommission(price, config.commissionRate);
    const isCash = ride.paymentMethod === "cash";

    const flags: string[] = [];
    const startedAt = ride.startedAt instanceof Timestamp ? ride.startedAt.toMillis() : null;
    if (!actor.adminId && startedAt !== null && Date.now() - startedAt < config.minRideSeconds * 1000) {
      flags.push("too_short");
    }
    if (farFromDropoff) flags.push("far_from_dropoff");

    t.update(rideRef, {
      status: "completed",
      commission,
      driverEarnings,
      feesCollected: feesDue,
      flags,
      completedBy: actor.adminId ? "admin" : "driver",
      completedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    t.set(paymentRef, {
      rideId,
      passengerId: ride.passengerId,
      driverId,
      method: ride.paymentMethod,
      amount: price,
      feesCollected: feesDue,
      tip: 0,
      commission,
      currency: "XOF",
      status: isCash ? "paid" : "pending",
      createdAt: FieldValue.serverTimestamp(),
      paidAt: isCash ? FieldValue.serverTimestamp() : null,
    });
    // Le chauffeur doit reverser à la plateforme la commission (+ frais d'annulation encaissés pour elle).
    t.update(driverRef, {
      currentRideId: null,
      ...(isCash ? { commissionDue: FieldValue.increment(commission + feesDue) } : {}),
    });
    if (feesDue > 0) t.set(userRef, { pendingFees: FieldValue.increment(-feesDue) }, { merge: true });
    t.set(statsRef, { rides: FieldValue.increment(1), earnings: FieldValue.increment(driverEarnings) }, { merge: true });
    return { passengerId: ride.passengerId as string, driverId, price, feesDue, driverEarnings, flags };
  });
}

export const completeRide = onCall(async (request) => {
  const uid = await requireActiveDriver(request);
  const rideId = parseRideId((request.data as { rideId?: unknown })?.rideId);
  const result = await finishRide(rideId, { driverId: uid });
  await stopTracking(result.driverId);
  const total = result.price + result.feesDue;
  await notify(
    "users",
    result.passengerId,
    { type: "ride_completed", rideId },
    { title: "Course terminée", body: `Montant : ${total} FCFA` },
  );
  // totalToCollect = prix de la course + frais d'annulation en attente du passager.
  return { ok: true, price: result.price, feesDue: result.feesDue, totalToCollect: total, driverEarnings: result.driverEarnings };
});
