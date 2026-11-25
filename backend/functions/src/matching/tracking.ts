import { rtdb } from "../shared/firebase";

/**
 * Suivi du chauffeur par le passager.
 * driverTrackers/{driverId} = uid du passager autorisé à voir la position du chauffeur.
 * Écrit uniquement par les fonctions : posé à l'acceptation de la course, retiré à la fin ou à l'annulation.
 * Les règles de la base temps réel (database.rules.json) s'appuient dessus : un passager ne peut
 * donc plus lire la position de tous les chauffeurs, seulement celle de son chauffeur.
 */
export async function allowTracking(driverId: string, passengerId: string): Promise<void> {
  await rtdb.ref(`driverTrackers/${driverId}`).set(passengerId);
}

export async function stopTracking(driverId: string | null | undefined): Promise<void> {
  if (!driverId) return;
  await rtdb.ref(`driverTrackers/${driverId}`).remove();
}
