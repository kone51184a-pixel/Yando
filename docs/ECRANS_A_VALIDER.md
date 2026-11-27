# Écrans à valider (sans maquette)

Ces écrans n'ont pas de maquette du designer. Ils ont été créés **dans le style existant** (mêmes composants, même
thème, aucune nouvelle couleur) pour que la version 1 fonctionne de bout en bout. Ils doivent être validés par le
client / le designer, ou remplacés par de vraies maquettes.

Version 1 : Android seulement, espèces seulement. Pas de chat, de partage, de reçu, de pourboire ni de Mobile Money.

| # | App | Écran | Statut | Capture |
|---|---|---|---|---|
| — | Passager | « Sécurité et confidentialité » + suppression du compte | créé, à valider | à ajouter |
| — | Passager | Feuille « Modifier mon nom » (profil) | créé, à valider | à ajouter |
| A1 | Passager | Commande : recherche de lieu et repères, choix de la gamme avec prix (`estimatePrice`), paiement espèces, frais d'annulation en attente. Depuis l'accueil, toucher une destination populaire ou le champ « Destination » ouvre cet écran | créé, à valider | à ajouter |
| A2 | Passager | Recherche du chauffeur (compte à rebours, résumé, annulation) ; « Aucun chauffeur disponible » avec « Recommander » ; « Course annulée » | créé, à valider | à ajouter |
| A3 | Passager | Chauffeur en route / arrivé / course en cours : carte en direct, fiche chauffeur (nom, note, véhicule, plaque), code PIN, prix, annulation avec avertissement sur les frais (feuille de confirmation) | créé, à valider | à ajouter |
| A4 | Passager | Fin de course : montant à payer en espèces, note de 1 à 5 étoiles (« Envoyer ma note » / « Passer »). Pas de pourboire, pas de reçu | créé, à valider | à ajouter |
| A5 | Passager | « Votre nom » : demandé après la première connexion (nom obligatoire, 80 caractères max), sans bouton retour | créé, à valider | à ajouter |

*(Les écrans de la version 1 sont ajoutés ici au fur et à mesure, avec leur capture dans `docs/captures/`.)*

## À trancher avec le client
- Code SMS à **6 chiffres** (la maquette en montrait 4).
- Texte du sous-titre des notifications (« Recevoir les alertes de vos courses »).
- Bouton « Obtenir de l'aide » : message provisoire en attendant WhatsApp.
