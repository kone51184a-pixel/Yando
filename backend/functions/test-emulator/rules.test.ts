// Tests des règles de sécurité Firestore et Realtime Database.
// Lancer avec : npm run test:emulator   (démarre les émulateurs tout seul)
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { after, before, beforeEach, describe, test } from "node:test";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
  RulesTestEnvironment,
} from "@firebase/rules-unit-testing";
import { get, ref, set } from "firebase/database";
import { doc, getDoc, serverTimestamp, setDoc, updateDoc } from "firebase/firestore";

const backendDir = resolve(__dirname, "../../..");
let env: RulesTestEnvironment;

const PASSENGER = "passager-1";
const OTHER = "passager-2";
const DRIVER = "chauffeur-1";
const OTHER_DRIVER = "chauffeur-2";
const ADMIN = "admin-1";

const passenger = () => env.authenticatedContext(PASSENGER).firestore();
const other = () => env.authenticatedContext(OTHER).firestore();
const driver = () => env.authenticatedContext(DRIVER, { driver: true }).firestore();
const otherDriver = () => env.authenticatedContext(OTHER_DRIVER, { driver: true }).firestore();
const admin = () => env.authenticatedContext(ADMIN, { admin: true }).firestore();

before(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-vtc-bamako",
    firestore: { rules: readFileSync(resolve(backendDir, "firestore.rules"), "utf8"), host: "127.0.0.1", port: 8085 },
    database: { rules: readFileSync(resolve(backendDir, "database.rules.json"), "utf8"), host: "127.0.0.1", port: 9000 },
  });
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, `users/${PASSENGER}`), { name: "Awa" });
    await setDoc(doc(db, `drivers/${DRIVER}`), { name: "Moussa", status: "approved", ratingSum: 0, ratingCount: 0 });
    await setDoc(doc(db, "rides/r1"), {
      passengerId: PASSENGER,
      driverId: DRIVER,
      status: "driver_assigned",
      offer: null,
      price: 2000,
    });
    await setDoc(doc(db, "rides/r1/private/pin"), { pin: "1234" });
    await setDoc(doc(db, "rides/r2"), {
      passengerId: OTHER,
      driverId: null,
      status: "searching",
      offer: { driverId: OTHER_DRIVER },
      price: 1500,
    });
    await setDoc(doc(db, "pricing/moto"), { base: 300, perKm: 150, perMinute: 15, minimum: 500 });
  });
});

describe("Passagers (users)", () => {
  test("lit son profil, pas celui d'un autre", async () => {
    await assertSucceeds(getDoc(doc(passenger(), `users/${PASSENGER}`)));
    await assertFails(getDoc(doc(other(), `users/${PASSENGER}`)));
  });
  test("ne peut pas se donner un rôle à la création", async () => {
    await assertFails(setDoc(doc(other(), `users/${OTHER}`), { name: "Ibrahim", role: "admin" }));
    await assertSucceeds(setDoc(doc(other(), `users/${OTHER}`), { name: "Ibrahim" }));
  });
});

describe("Chauffeurs (drivers)", () => {
  test("inscription seulement avec le statut pending", async () => {
    const ctx = env.authenticatedContext("nouveau").firestore();
    await assertFails(setDoc(doc(ctx, "drivers/nouveau"), { name: "X", status: "approved" }));
    await assertSucceeds(setDoc(doc(ctx, "drivers/nouveau"), { name: "X", status: "pending", vehicleClass: "standard" }));
    // La gamme est obligatoire et doit être valide.
    await assertFails(setDoc(doc(ctx, "drivers/nouveau"), { name: "X", status: "pending" }));
    await assertFails(setDoc(doc(ctx, "drivers/nouveau"), { name: "X", status: "pending", vehicleClass: "camion" }));
  });
  test("ne peut pas modifier son statut ni sa note", async () => {
    await assertFails(updateDoc(doc(driver(), `drivers/${DRIVER}`), { status: "suspended" }));
    await assertFails(updateDoc(doc(driver(), `drivers/${DRIVER}`), { ratingSum: 500 }));
    await assertSucceeds(updateDoc(doc(driver(), `drivers/${DRIVER}`), { fcmToken: "abc" }));
  });
  test("un passager ne lit pas la fiche complète d'un chauffeur", async () => {
    await assertFails(getDoc(doc(passenger(), `drivers/${DRIVER}`)));
  });
});

describe("Courses (rides)", () => {
  test("le téléphone ne peut jamais créer ni modifier une course", async () => {
    await assertFails(setDoc(doc(passenger(), "rides/fausse"), { passengerId: PASSENGER, price: 25 }));
    await assertFails(updateDoc(doc(passenger(), "rides/r1"), { price: 25 }));
    await assertFails(updateDoc(doc(driver(), "rides/r1"), { status: "completed" }));
  });
  test("chacun ne voit que ses courses", async () => {
    await assertSucceeds(getDoc(doc(passenger(), "rides/r1")));
    await assertSucceeds(getDoc(doc(driver(), "rides/r1")));
    await assertFails(getDoc(doc(other(), "rides/r1")));
    await assertFails(getDoc(doc(otherDriver(), "rides/r1")));
  });
  test("le chauffeur sollicité voit la proposition", async () => {
    await assertSucceeds(getDoc(doc(otherDriver(), "rides/r2")));
    await assertFails(getDoc(doc(driver(), "rides/r2")));
  });
  test("l'admin voit tout", async () => {
    await assertSucceeds(getDoc(doc(admin(), "rides/r1")));
    await assertSucceeds(getDoc(doc(admin(), "rides/r2")));
  });
  test("le PIN n'est lisible que par le passager", async () => {
    await assertSucceeds(getDoc(doc(passenger(), "rides/r1/private/pin")));
    await assertFails(getDoc(doc(driver(), "rides/r1/private/pin")));
  });
});

describe("Chat", () => {
  test("les participants écrivent, les autres non", async () => {
    const msg = (sender: string) => ({ senderId: sender, text: "Je suis sur place", quick: "arrived", createdAt: serverTimestamp() });
    await assertSucceeds(setDoc(doc(driver(), "rides/r1/messages/m1"), msg(DRIVER)));
    await assertSucceeds(setDoc(doc(passenger(), "rides/r1/messages/m2"), msg(PASSENGER)));
    await assertFails(setDoc(doc(other(), "rides/r1/messages/m3"), msg(OTHER)));
  });
  test("impossible d'écrire au nom de l'autre", async () => {
    await assertFails(
      setDoc(doc(passenger(), "rides/r1/messages/m4"), { senderId: DRIVER, text: "faux", quick: null, createdAt: serverTimestamp() }),
    );
  });
});

describe("Tarifs", () => {
  test("lecture par tous, modification par l'admin seulement", async () => {
    await assertSucceeds(getDoc(doc(passenger(), "pricing/moto")));
    await assertFails(setDoc(doc(passenger(), "pricing/moto"), { base: 0, perKm: 0, perMinute: 0, minimum: 0 }));
    await assertSucceeds(setDoc(doc(admin(), "pricing/moto"), { base: 400, perKm: 150, perMinute: 15, minimum: 500 }));
  });
});

describe("Positions GPS (Realtime Database)", () => {
  const loc = { lat: 12.65, lng: -8.0, g: "efr3x0000", online: true, vehicleClass: "moto", ts: Date.now() };

  test("un chauffeur validé écrit sa propre position", async () => {
    const rtdb = env.authenticatedContext(DRIVER, { driver: true }).database();
    await assertSucceeds(set(ref(rtdb, `driverLocations/${DRIVER}`), { ...loc, ts: Date.now() }));
  });
  test("ni la position d'un autre, ni sans être validé", async () => {
    const rtdb = env.authenticatedContext(DRIVER, { driver: true }).database();
    await assertFails(set(ref(rtdb, `driverLocations/${OTHER_DRIVER}`), { ...loc, ts: Date.now() }));
    const notValidated = env.authenticatedContext("pas-valide").database();
    await assertFails(set(ref(notValidated, "driverLocations/pas-valide"), { ...loc, ts: Date.now() }));
  });
  test("refuse une gamme inconnue", async () => {
    const rtdb = env.authenticatedContext(DRIVER, { driver: true }).database();
    await assertFails(set(ref(rtdb, `driverLocations/${DRIVER}`), { ...loc, vehicleClass: "camion", ts: Date.now() }));
  });
});

describe("Signalements (reports)", () => {
  const report = { reporterId: PASSENGER, rideId: "r1", text: "Le chauffeur a pris un autre chemin", status: "open", createdAt: serverTimestamp() };

  test("un utilisateur crée son signalement avec le statut open", async () => {
    await assertSucceeds(setDoc(doc(passenger(), `reports/${PASSENGER}_r1`), report));
  });
  test("un seul signalement par course (identifiant imposé) et seulement pour sa propre course", async () => {
    await assertFails(setDoc(doc(passenger(), "reports/n-importe-quoi"), report));
    await assertFails(setDoc(doc(passenger(), `reports/${PASSENGER}_r2`), { ...report, rideId: "r2" })); // course d'un autre
    await assertFails(setDoc(doc(passenger(), `reports/${PASSENGER}_`), { reporterId: PASSENGER, text: "Sans course", status: "open" }));
  });
  test("refuse un statut autre que open à la création", async () => {
    await assertFails(setDoc(doc(passenger(), `reports/${PASSENGER}_r1`), { ...report, status: "resolved" }));
    await assertFails(setDoc(doc(passenger(), `reports/${PASSENGER}_r1`), { reporterId: PASSENGER, rideId: "r1", text: "Sans statut" }));
  });
  test("refuse les champs en trop", async () => {
    await assertFails(setDoc(doc(passenger(), `reports/${PASSENGER}_r1`), { ...report, resolvedBy: "admin-1" }));
  });
  test("impossible de signaler au nom d'un autre", async () => {
    await assertFails(setDoc(doc(other(), `reports/${OTHER}_r1`), report));
  });
  test("lecture : le sien ou admin ; modification : admin seulement", async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), "reports/s7"), { reporterId: PASSENGER, text: "x", status: "open" });
    });
    await assertSucceeds(getDoc(doc(passenger(), "reports/s7")));
    await assertFails(getDoc(doc(other(), "reports/s7")));
    await assertSucceeds(getDoc(doc(admin(), "reports/s7")));
    await assertFails(updateDoc(doc(passenger(), "reports/s7"), { status: "resolved" }));
    await assertSucceeds(updateDoc(doc(admin(), "reports/s7"), { status: "resolved" }));
  });
});

describe("Positions GPS : lecture de la liste (carte admin)", () => {
  const loc = { lat: 12.65, lng: -8.0, g: "efr3x0000", online: true, vehicleClass: "moto" };

  test("l'admin lit toutes les positions, ni un passager ni un chauffeur", async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await set(ref(ctx.database(), `driverLocations/${DRIVER}`), { ...loc, ts: Date.now() });
    });
    const list = (ctx: ReturnType<RulesTestEnvironment["authenticatedContext"]>) => get(ref(ctx.database(), "driverLocations"));
    await assertSucceeds(list(env.authenticatedContext(ADMIN, { admin: true })));
    await assertFails(list(env.authenticatedContext(PASSENGER)));
    await assertFails(list(env.authenticatedContext(DRIVER, { driver: true })));
    // Un passager NE peut PLUS lire la position d'un chauffeur au hasard...
    await assertFails(get(ref(env.authenticatedContext(PASSENGER).database(), `driverLocations/${DRIVER}`)));
    // ... ni écrire lui-même l'autorisation de suivi.
    await assertFails(set(ref(env.authenticatedContext(PASSENGER).database(), `driverTrackers/${DRIVER}`), PASSENGER));
    // Le chauffeur lit la sienne.
    await assertSucceeds(get(ref(env.authenticatedContext(DRIVER, { driver: true }).database(), `driverLocations/${DRIVER}`)));
    // Une fois la course acceptée (la fonction pose driverTrackers), SON passager voit SON chauffeur, pas un autre.
    await env.withSecurityRulesDisabled(async (ctx) => {
      await set(ref(ctx.database(), `driverTrackers/${DRIVER}`), PASSENGER);
    });
    await assertSucceeds(get(ref(env.authenticatedContext(PASSENGER).database(), `driverLocations/${DRIVER}`)));
    await assertFails(get(ref(env.authenticatedContext(OTHER).database(), `driverLocations/${DRIVER}`)));
  });
});

describe("Profil chauffeur : champs verrouillés après validation", () => {
  test("un chauffeur validé ne change ni sa gamme, ni son véhicule, ni sa photo, ni son statut", async () => {
    await assertFails(updateDoc(doc(driver(), `drivers/${DRIVER}`), { vehicleClass: "confort" }));
    await assertFails(updateDoc(doc(driver(), `drivers/${DRIVER}`), { vehicle: { model: "X", color: "noir", plate: "ABC" } }));
    await assertFails(updateDoc(doc(driver(), `drivers/${DRIVER}`), { photoUrl: "https://exemple.com/a.jpg" }));
    await assertFails(updateDoc(doc(driver(), `drivers/${DRIVER}`), { status: "approved", commissionDue: 0 }));
    await assertSucceeds(updateDoc(doc(driver(), `drivers/${DRIVER}`), { fcmToken: "abc" }));
  });
  test("un chauffeur en attente peut corriger son dossier", async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), `drivers/${OTHER_DRIVER}`), { name: "Ibrahim", status: "pending" });
    });
    await assertSucceeds(updateDoc(doc(otherDriver(), `drivers/${OTHER_DRIVER}`), { vehicle: { model: "Dacia", color: "blanc", plate: "AB123" } }));
    await assertFails(updateDoc(doc(otherDriver(), `drivers/${OTHER_DRIVER}`), { status: "approved" }));
  });
  test("un lien de photo piégé (javascript:, data:) est refusé", async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), `drivers/${OTHER_DRIVER}`), { name: "Ibrahim", status: "pending" });
    });
    await assertFails(updateDoc(doc(otherDriver(), `drivers/${OTHER_DRIVER}`), { photoUrl: "javascript:alert(1)" }));
    await assertFails(updateDoc(doc(otherDriver(), `drivers/${OTHER_DRIVER}`), { photoUrl: "data:text/html,<script>alert(1)</script>" }));
    await assertSucceeds(updateDoc(doc(otherDriver(), `drivers/${OTHER_DRIVER}`), { photoUrl: "https://firebasestorage.googleapis.com/v0/b/x/o/p.jpg" }));
    await assertFails(setDoc(doc(env.authenticatedContext("nouveau2").firestore(), "drivers/nouveau2"), { name: "X", status: "pending", vehicleClass: "moto", photoUrl: "javascript:alert(1)" }));
  });
  test("un passager ne peut ni se donner de frais ni mettre un nom énorme", async () => {
    await assertFails(updateDoc(doc(passenger(), `users/${PASSENGER}`), { pendingFees: -5000 }));
    await assertFails(updateDoc(doc(passenger(), `users/${PASSENGER}`), { name: "x".repeat(500) }));
    await assertSucceeds(updateDoc(doc(passenger(), `users/${PASSENGER}`), { name: "Awa Koné" }));
  });
});

describe("Commissions", () => {
  test("lecture : l'admin ou le chauffeur concerné seulement ; écriture : personne", async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), "commissionPayments/c1"), { driverId: DRIVER, amount: 1000 });
    });
    await assertSucceeds(getDoc(doc(driver(), "commissionPayments/c1")));
    await assertSucceeds(getDoc(doc(admin(), "commissionPayments/c1")));
    await assertFails(getDoc(doc(otherDriver(), "commissionPayments/c1")));
    await assertFails(setDoc(doc(driver(), "commissionPayments/c2"), { driverId: DRIVER, amount: 1 }));
  });
});
