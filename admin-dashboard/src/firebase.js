import { initializeApp } from "firebase/app";
import { connectAuthEmulator, getAuth } from "firebase/auth";
import { connectFirestoreEmulator, getFirestore } from "firebase/firestore";
import { connectStorageEmulator, getStorage } from "firebase/storage";
import { connectFunctionsEmulator, getFunctions, httpsCallable } from "firebase/functions";

const useEmulator = import.meta.env.VITE_USE_EMULATOR === "true";

const app = initializeApp(
  useEmulator
    ? { apiKey: "fake-api-key-for-emulator", projectId: "demo-vtc-bamako", appId: "demo-app", storageBucket: "demo-vtc-bamako.appspot.com" }
    : {
        apiKey: import.meta.env.VITE_FIREBASE_API_KEY,
        authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN,
        projectId: import.meta.env.VITE_FIREBASE_PROJECT_ID,
        appId: import.meta.env.VITE_FIREBASE_APP_ID,
        storageBucket: import.meta.env.VITE_FIREBASE_STORAGE_BUCKET,
      },
);

export const auth = getAuth(app);
export const db = getFirestore(app);
export const storage = getStorage(app);
const functions = getFunctions(app, "europe-west1");

if (useEmulator) {
  connectAuthEmulator(auth, "http://127.0.0.1:9099", { disableWarnings: true });
  connectFirestoreEmulator(db, "127.0.0.1", 8085);
  connectFunctionsEmulator(functions, "127.0.0.1", 5001);
  connectStorageEmulator(storage, "127.0.0.1", 9199);
}

/** Appelle une fonction du serveur : call("adminCancelRide", { rideId }) */
export const call = async (name, data) => (await httpsCallable(functions, name)(data)).data;

/** Messages d'erreur du serveur en français (le serveur les écrit déjà en français). */
export const errorText = (e) => (e && e.message ? e.message.replace(/^functions\//, "") : "Erreur inconnue.");
