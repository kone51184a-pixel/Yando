# Écrans à valider (sans maquette)

Ces écrans n'ont pas de maquette du designer. Ils ont été créés **dans le style existant** (mêmes composants, même
thème, aucune nouvelle couleur) pour que la version 1 fonctionne de bout en bout. Ils doivent être validés par le
client / le designer, ou remplacés par de vraies maquettes.

Version 1 : Android seulement, espèces seulement. Pas de chat, de partage, de reçu, de pourboire ni de Mobile Money.

| # | App | Écran | Statut | Capture |
|---|---|---|---|---|
| — | Passager | « Sécurité et confidentialité » + suppression du compte | créé, à valider | [sécurité](captures/a7-securite.png), [confirmation](captures/a7-supprimer-confirmation.png) |
| — | Passager | Feuille « Modifier mon nom » (profil) | créé, à valider | [capture](captures/a6-modifier-nom.png) |
| A1 | Passager | Commande : recherche de lieu et repères, choix de la gamme avec prix (`estimatePrice`), paiement espèces, frais d'annulation en attente. Depuis l'accueil, toucher une destination populaire ou le champ « Destination » ouvre cet écran | créé, à valider | [capture](captures/a1-commande.png) |
| A2 | Passager | Recherche du chauffeur (compte à rebours, résumé, annulation) ; « Aucun chauffeur disponible » avec « Recommander » ; « Course annulée » | créé, à valider | [recherche](captures/a2-recherche-chauffeur.png), [aucun chauffeur](captures/a2-aucun-chauffeur.png) |
| A3 | Passager | Chauffeur en route / arrivé / course en cours : carte en direct, fiche chauffeur (nom, note, véhicule, plaque), code PIN, prix, annulation avec avertissement sur les frais (feuille de confirmation) | créé, à valider | [en route + PIN](captures/a3-chauffeur-en-route.png), [en cours](captures/a3-course-en-cours.png), [annulation](captures/a3-annulation-confirmation.png) |
| A4 | Passager | Fin de course : montant à payer en espèces, note de 1 à 5 étoiles (« Envoyer ma note » / « Passer »). Pas de pourboire, pas de reçu | créé, à valider | [capture](captures/a4-fin-de-course.png) |
| A5 | Passager | « Votre nom » : demandé après la première connexion (nom obligatoire, 80 caractères max), sans bouton retour | créé, à valider | [capture](captures/a5-votre-nom.png) |
| B1 | Chauffeur | Connexion par téléphone (mêmes écrans que le passager, titre « Connexion chauffeur », code à 6 chiffres) | créé, à valider | [connexion](captures/b1-connexion-chauffeur.jpg) |
| B2 | Chauffeur | Inscription : nom, véhicule (modèle, couleur, plaque), gamme, 3 documents obligatoires + photo de profil facultative ; « Dossier en cours de vérification » ; « Dossier refusé » / « Compte suspendu » avec motif | créé, à valider | [champs](captures/b2-inscription-champs.jpg), [documents](captures/b2-inscription-documents.jpg), [attente](captures/b2-attente-validation.jpg), [dossier refusé](captures/b2-dossier-refuse.png), [compte suspendu](captures/b2-compte-suspendu.png) |
| B3 | Chauffeur | Accueil : carte, « Vous êtes hors ligne / en ligne », bouton « Passer en ligne / hors ligne », messages si localisation refusée ou GPS éteint | créé, à valider | [hors ligne](captures/b3-accueil-hors-ligne.jpg), [en ligne](captures/b3-accueil-en-ligne.jpg) |
| B4 | Chauffeur | Offre de course : trajet, distance, prix, compte à rebours de 15 s, « Accepter » / « Refuser », message si le délai est dépassé | créé, à valider | [offre](captures/b4-offre-de-course.jpg) |
| B5 | Chauffeur | Course : en route vers le passager (« Je suis arrivé »), saisie du code PIN (4 chiffres) pour démarrer, course en cours (« Terminer la course »), annulation avant le départ ; **fin de course avec le montant à encaisser** (`totalToCollect`), détail et gain | créé, à valider | [en route](captures/b5-en-route-vers-le-passager.jpg), [PIN](captures/b5-passager-sur-place-pin.jpg), [PIN incorrect](captures/b5-pin-incorrect.jpg), [en cours](captures/b5-course-en-cours.jpg), [montant à encaisser](captures/b5-montant-a-encaisser.jpg) |
| B6 | Chauffeur | « Mes gains » : gains du jour, nombre de courses, commission à reverser (`commissionDue`), derniers versements reçus ; accès depuis l'accueil | créé, à valider | [gains](captures/b6-mes-gains.jpg) |
| B7 | Chauffeur | « Sécurité et confidentialité » : « Supprimer mon compte » avec confirmation (`deleteAccount`), message clair si une course est en cours ou une commission reste à régler ; accès depuis l'accueil | créé, à valider | [sécurité](captures/b7-securite.png), [suppression bloquée : commission à régler](captures/b7-suppression-bloquee.png) |

*(Captures prises sur l’émulateur Android Pixel_5, apps branchées sur les émulateurs Firebase, dans `docs/captures/` ; les photos de documents du chauffeur y sont générées pour le test. Les captures « refusé / suspendu » et B7 ont été prises avec des dossiers chauffeur créés directement dans les émulateurs.)*

## À trancher avec le client
- Code SMS à **6 chiffres** (la maquette en montrait 4).
- Texte du sous-titre des notifications (« Recevoir les alertes de vos courses »).
- Bouton « Obtenir de l'aide » : message provisoire en attendant WhatsApp.
