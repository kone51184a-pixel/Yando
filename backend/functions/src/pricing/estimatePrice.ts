import { db } from "../shared/firebase";
import { onCall } from "firebase-functions/v2/https";
import { getAllPricing, getAppConfig } from "../shared/config";
import { VEHICLE_CLASSES } from "../shared/types";
import { parseLatLng, requireAuth } from "../shared/validate";
import { clampSurge, computeFare } from "./formula";
import { getRoute } from "./route";

/**
 * Estimation du prix pour les 3 gammes, avant la commande.
 * Entrée : { pickup: {lat,lng}, dropoff: {lat,lng} }
 */
export const estimatePrice = onCall(async (request) => {
  const data = (request.data ?? {}) as Record<string, unknown>;
  const pickup = parseLatLng(data.pickup, "pickup");
  const dropoff = parseLatLng(data.dropoff, "dropoff");

  const uid = requireAuth(request);
  const [route, config, pricing, userSnap] = await Promise.all([
    getRoute(pickup, dropoff),
    getAppConfig(),
    getAllPricing(),
    db.doc(`users/${uid}`).get(),
  ]);
  const surge = clampSurge(config.surge);

  return {
    distanceKm: route.distanceKm,
    durationMin: route.durationMin,
    routeSource: route.source,
    surge,
    currency: "XOF",
    pendingFees: Math.max(0, Number(userSnap.get("pendingFees")) || 0), // frais d'annulation ajoutés à la prochaine course
    mobileMoneyEnabled: config.mobileMoneyEnabled,
    estimates: VEHICLE_CLASSES.map((vehicleClass) => ({
      vehicleClass,
      price: computeFare(pricing[vehicleClass], route.distanceKm, route.durationMin, surge),
    })),
  };
});
