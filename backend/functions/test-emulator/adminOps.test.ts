// Fonctions admin (débloquer une course, commissions, paiement manuel), frais d'annulation,
// Mobile Money désactivé et suppression de compte, avec les vraies Cloud Functions.
// Lancer avec : npm run test:emulator   (non exécuté lors de l'écriture : à lancer sur ta machine)
import "../dev/emulatorEnv";
import assert from "node:assert/strict";
import { after, before, test } from "node:test";
import { deleteApp } from "firebase/app";
import { FunctionsError } from "firebase/functions";
import { FieldValue } from "firebase-admin/firestore";
import { deleteApp as deleteAdminApp, getApp as getAdminApp } from "firebase-admin/app";
import { auth as adminAuth, db as adminDb, rtdb as adminRtdb } from "../src/shared/firebase";
import { signInAs, TestClient } from "../dev/client";

const GRAND_MARCHE = { lat: 12.6497, lng: -8.0003, label: "Grand Marché" };
const ACI_2000 = { lat: 12.623, lng: -8.023, label: "ACI 2000" };
const DRIVER = "ops-chauffeur";
const PASSENGER = "ops-passager";

let admin: TestClient;
let passenger: TestClient;
let driver: TestClient;

async function expectError(promise: Promise<unknown>, code: string) {
  await assert.rejects(promise, (err: unknown) => {
    assert.ok(err instanceof FunctionsError, `erreur inattendue : ${String(err)}`);
    assert.equal(err.code, `functions/${code}`);
    return true;
  });
}

/** Crée directement une course dans l'état voulu (sans passer par la recherche de chauffeur). */
async function seedRide(id: string, status: string, extra: Record<string, unknown> = {}) {
  await adminDb.doc(`rides/${id}`).set({
    passengerId: PASSENGER,
    passengerName: "Awa",
    driverId: DRIVER,
    pickup: GRAND_MARCHE,
    dropoff: ACI_2000,
    vehicleClass: "moto",
    paymentMethod: "cash",
    price: 2000,
    feesDue: 0,
    status,
    startedAt: FieldValue.serverTimestamp(),
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
    ...extra,
  });
  await adminDb.doc(`drivers/${DRIVER}`).set({ currentRideId: id }, { merge: true });
}

before(async () => {
  await adminDb.doc("config/app").set({ surge: 1, commissionRate: 0.15 });
  await adminDb.doc(`drivers/${DRIVER}`).set({
    name: "Moussa", status: "approved", vehicleClass: "moto", currentRideId: null, commissionDue: 0, ratingSum: 0, ratingCount: 0,
  });
  await adminDb.doc(`users/${PASSENGER}`).set({ name: "Awa", pendingFees: 0 });
  admin = await signInAs("ops-admin", { admin: true });
  passenger = await signInAs(PASSENGER);
  driver = await signInAs(DRIVER, { driver: true });
});

after(async () => {
  await Promise.all([deleteApp(admin.app), deleteApp(passenger.app), deleteApp(driver.app)]);
  await deleteAdminApp(getAdminApp());
});

test("seul l'admin peut annuler/terminer une course à la place des autres", async () => {
  await seedRide("ops-1", "in_progress");
  await expectError(passenger.call("adminCancelRide", { rideId: "ops-1" }), "permission-denied");
  await expectError(driver.call("adminCompleteRide", { rideId: "ops-1" }), "permission-denied");
});

test("adminCancelRide débloque une course en cours et libère le chauffeur, sans frais", async () => {
  await seedRide("ops-2", "in_progress");
  await adminRtdb.ref(`driverTrackers/${DRIVER}`).set(PASSENGER);
  await admin.call("adminCancelRide", { rideId: "ops-2", reason: "Téléphone du chauffeur éteint" });
  const ride = (await adminDb.doc("rides/ops-2").get()).data()!;
  assert.equal(ride.status, "cancelled");
  assert.equal(ride.cancelledBy, "admin");
  assert.equal(ride.cancellationFee, 0);
  assert.equal((await adminDb.doc(`drivers/${DRIVER}`).get()).get("currentRideId"), null);
  assert.equal((await adminRtdb.ref(`driverTrackers/${DRIVER}`).get()).exists(), false);
  await expectError(admin.call("adminCancelRide", { rideId: "ops-2" }), "failed-precondition");
});

test("adminCompleteRide termine la course, calcule la commission et la met à la charge du chauffeur", async () => {
  await adminDb.doc(`drivers/${DRIVER}`).set({ commissionDue: 0 }, { merge: true });
  await seedRide("ops-3", "in_progress");
  await admin.call("adminCompleteRide", { rideId: "ops-3" });
  const ride = (await adminDb.doc("rides/ops-3").get()).data()!;
  assert.equal(ride.status, "completed");
  assert.equal(ride.completedBy, "admin");
  assert.equal(ride.commission, 300);
  const d = (await adminDb.doc(`drivers/${DRIVER}`).get()).data()!;
  assert.equal(d.commissionDue, 300);
  assert.equal(d.currentRideId, null);
});

test("recordCommissionPayment : réduit la dette, refuse un montant trop grand ou invalide", async () => {
  await expectError(admin.call("recordCommissionPayment", { driverId: DRIVER, amount: 5000 }), "failed-precondition");
  await expectError(admin.call("recordCommissionPayment", { driverId: DRIVER, amount: -1 }), "invalid-argument");
  await expectError(driver.call("recordCommissionPayment", { driverId: DRIVER, amount: 100 }), "permission-denied");
  const res = await admin.call<{ balance: number }>("recordCommissionPayment", { driverId: DRIVER, amount: 200, note: "Orange Money" });
  assert.equal(res.balance, 100);
  const pays = await adminDb.collection("commissionPayments").where("driverId", "==", DRIVER).get();
  assert.equal(pays.size, 1);
});

test("frais d'annulation : ajoutés à la course suivante puis soldés à la fin", async () => {
  await adminDb.doc(`users/${PASSENGER}`).set({ pendingFees: 500 }, { merge: true });
  await adminDb.doc(`drivers/${DRIVER}`).set({ commissionDue: 0 }, { merge: true });
  await seedRide("ops-4", "in_progress", { feesDue: 500 });
  const done = await driver.call<{ totalToCollect: number }>("completeRide", { rideId: "ops-4" });
  assert.equal(done.totalToCollect, 2500);
  assert.equal((await adminDb.doc(`users/${PASSENGER}`).get()).get("pendingFees"), 0);
  // Le chauffeur doit reverser la commission (300) + les frais encaissés pour la plateforme (500).
  assert.equal((await adminDb.doc(`drivers/${DRIVER}`).get()).get("commissionDue"), 800);
});

test("une course trop courte est signalée (flag too_short) mais pas bloquée", async () => {
  await seedRide("ops-5", "in_progress");
  await driver.call("completeRide", { rideId: "ops-5" });
  const ride = (await adminDb.doc("rides/ops-5").get()).data()!;
  assert.ok((ride.flags as string[]).includes("too_short"));
});

test("Mobile Money refusé tant qu'il n'est pas activé", async () => {
  await expectError(
    passenger.call("createRide", { pickup: GRAND_MARCHE, dropoff: ACI_2000, vehicleClass: "moto", paymentMethod: "orange_money" }),
    "failed-precondition",
  );
});

test("confirmPaymentManually exige une référence, puis marque payé (une seule fois)", async () => {
  await adminDb.doc("payments/ops-pay").set({ rideId: "ops-pay", passengerId: PASSENGER, driverId: DRIVER, amount: 2000, status: "pending" });
  await expectError(admin.call("confirmPaymentManually", { rideId: "ops-pay", reference: "" }), "invalid-argument");
  await admin.call("confirmPaymentManually", { rideId: "ops-pay", reference: "OM-123456" });
  assert.equal((await adminDb.doc("payments/ops-pay").get()).get("status"), "paid");
  await expectError(admin.call("confirmPaymentManually", { rideId: "ops-pay", reference: "OM-123456" }), "already-exists");
});

test("suspendDriver retire les droits ; un chauffeur suspendu ne peut plus terminer de course", async () => {
  await seedRide("ops-6", "in_progress");
  await admin.call("suspendDriver", { driverId: DRIVER, suspend: true, reason: "Test" });
  assert.equal((await adminDb.doc(`drivers/${DRIVER}`).get()).get("status"), "suspended");
  assert.equal((await adminAuth.getUser(DRIVER)).customClaims?.driver, false);
  // Le token déjà émis est encore valide quelques minutes, mais Firestore dit "suspended" : refusé tout de suite.
  await expectError(driver.call("completeRide", { rideId: "ops-6" }), "permission-denied");
  await admin.call("suspendDriver", { driverId: DRIVER, suspend: false });
  assert.equal((await adminDb.doc(`drivers/${DRIVER}`).get()).get("status"), "approved");
});

test("deleteAccount : refusé avec une course active, puis supprime et anonymise", async () => {
  await expectError(passenger.call("deleteAccount", { confirm: true }), "failed-precondition"); // ops-6 est active
  await expectError(passenger.call("deleteAccount", {}), "invalid-argument");
  await admin.call("adminCancelRide", { rideId: "ops-6" });
  await admin.call("adminCancelRide", { rideId: "ops-1" });
  await passenger.call("deleteAccount", { confirm: true });
  assert.equal((await adminDb.doc(`users/${PASSENGER}`).get()).exists, false);
  assert.equal((await adminDb.doc("rides/ops-3").get()).get("passengerName"), "Compte supprimé");
});
