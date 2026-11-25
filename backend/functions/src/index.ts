import { setGlobalOptions } from "firebase-functions/v2";

// Région la plus proche de Bamako parmi les régions courantes de Firebase.
// App Check : refuse les appels qui ne viennent pas de la vraie application (anti-bots).
// À activer (ENFORCE_APP_CHECK=true dans functions/.env) une fois App Check configuré dans l'app Flutter.
setGlobalOptions({ region: "europe-west1", maxInstances: 10, enforceAppCheck: process.env.ENFORCE_APP_CHECK === "true" });

export { estimatePrice } from "./pricing/estimatePrice";
export { createRide } from "./rides/createRide";
export { dispatchRide } from "./matching/dispatch";
export { acceptRide, declineRide, driverArrived, startRide, completeRide } from "./rides/driverActions";
export { cancelRide, rateRide, createShareLink, sharedTrip } from "./rides/passengerActions";
export { initiateMobileMoneyPayment, mobileMoneyWebhook } from "./payments/mobileMoney";
export { validateDriver, suspendDriver, requestProfileChange, reviewProfileChange } from "./admin/adminActions";
export { adminCancelRide, adminCompleteRide, cleanupStuckRides } from "./admin/rideAdmin";
export { recordCommissionPayment, confirmPaymentManually } from "./admin/moneyAdmin";
export { deleteAccount } from "./rides/deleteAccount";
