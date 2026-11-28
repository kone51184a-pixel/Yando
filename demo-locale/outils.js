// Outils de la démo en réseau local (voir docs/DEMO_LOCALE.md).
// À lancer depuis la racine du dépôt, émulateurs démarrés avec firebase.demo.json :
//   node demo-locale/outils.js seed        -> tarifs, config et repères
//   node demo-locale/outils.js chauffe     -> charge toutes les fonctions (évite les échecs au 1er appel)
//   node demo-locale/outils.js codes       -> codes SMS en attente (connexion par téléphone)
//   node demo-locale/outils.js validate    -> valide le dernier dossier chauffeur « pending »
//   node demo-locale/outils.js order       -> un faux passager commande une course
// Ne touche JAMAIS au vrai projet : tout vise 127.0.0.1 (émulateurs).
const path = require("node:path");
const { spawnSync } = require("node:child_process");

const FN = path.resolve(__dirname, "../backend/functions");
const LIB = path.join(FN, "lib");
if (process.argv.includes("--prod")) {
  console.error("Refusé : ces outils ne servent qu'aux émulateurs.");
  process.exit(1);
}
process.env.GCLOUD_PROJECT = "demo-vtc-bamako";
process.env.FIRESTORE_EMULATOR_HOST = "127.0.0.1:8085";
process.env.FIREBASE_AUTH_EMULATOR_HOST = "127.0.0.1:9099";
process.env.FIREBASE_DATABASE_EMULATOR_HOST = "127.0.0.1:9000";
process.env.FIREBASE_STORAGE_EMULATOR_HOST = "127.0.0.1:9199";

const GRAND_MARCHE = { lat: 12.6497, lng: -8.0003, label: "Grand Marché", landmarkId: "grand-marche" };
const ACI = { lat: 12.623, lng: -8.023, label: "ACI 2000", landmarkId: "aci-2000" };

async function main() {
  const [cmd, arg] = process.argv.slice(2);
  if (cmd === "seed") {
    const r = spawnSync(process.execPath, [path.join(LIB, "src/scripts/seed.js")], { stdio: "inherit", env: process.env });
    process.exit(r.status ?? 1);
  }
  if (cmd === "codes") {
    const res = await fetch("http://127.0.0.1:9099/emulator/v1/projects/demo-vtc-bamako/verificationCodes");
    const { verificationCodes = [] } = await res.json();
    if (!verificationCodes.length) return console.log("Aucun code en attente (demandez d'abord le code dans l'app).");
    for (const c of verificationCodes.slice(-5)) console.log(c.phoneNumber, "->", c.code);
    return;
  }
  require(path.join(LIB, "dev/emulatorEnv"));
  const { signInAs } = require(path.join(LIB, "dev/client"));
  const { db } = require(path.join(LIB, "src/shared/firebase"));
  if (cmd === "validate") {
    const snap = await db.collection("drivers").where("status", "==", "pending").get();
    if (snap.empty) throw new Error("Aucun dossier chauffeur en attente.");
    const doc = snap.docs[snap.docs.length - 1];
    const admin = await signInAs("admin-demo", { admin: true });
    await admin.call("validateDriver", { driverId: doc.id, approve: true });
    console.log("Dossier validé :", doc.get("name") || doc.id);
  } else if (cmd === "order") {
    const p = await signInAs("faux-passager");
    await db.doc("users/faux-passager").set({ name: "Awa Diallo", phone: "+22370999999", language: "fr", createdAt: new Date() }, { merge: true });
    const r = await p.call("createRide", { pickup: GRAND_MARCHE, dropoff: ACI, vehicleClass: arg || "standard", paymentMethod: "cash" });
    console.log("Course demandée :", r.rideId, "- prix", r.price, "FCFA");
  } else if (cmd === "chauffe") {
    // Les émulateurs chargent chaque fonction à son premier appel (5 à 20 s, parfois en échec
    // sur un PC chargé). On les appelle une fois à vide : les erreurs « paramètre manquant » sont normales.
    const c = await signInAs("chauffe-fonctions");
    const noms = ["estimatePrice", "createRide", "cancelRide", "rateRide", "acceptRide", "declineRide",
      "driverArrived", "startRide", "completeRide", "deleteAccount"];
    for (const nom of noms) {
      const t = Date.now();
      for (let essai = 1; essai <= 3; essai++) {
        try { await c.call(nom, {}); } catch (e) { /* attendu */ }
        if (Date.now() - t < 3000 || essai === 3) break;
      }
      console.log(`  ${nom} prête (${Math.round((Date.now() - t) / 1000)} s)`);
    }
    console.log("Fonctions chargées : la démo peut commencer.");
  } else {
    console.log("Commandes : seed | chauffe | codes | validate | order [moto|standard|confort]");
  }
}
main().then(() => process.exit(0)).catch((e) => { console.error("Erreur :", e.code || "", e.message); process.exit(1); });
