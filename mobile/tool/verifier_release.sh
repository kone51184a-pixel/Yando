#!/usr/bin/env bash
# Vérifie qu'une release NORMALE (sans --dart-define=DEMO=true) ne contient
# aucun bouton démo ni mention « simulé » / « prototype ».
# Méthode : on compile la release web puis on cherche ces textes dans le code
# compilé (main.dart.js). Les accents y sont écrits en \xe9, \xe0 : on cherche
# donc des fragments ASCII ou avec ces échappements.
# Usage : bash tool/verifier_release.sh
set -e
cd "$(dirname "$0")/.."
flutter build web --release
F=build/web/main.dart.js
bad=0
for pat in \
  'Continuer avec le compte d' \
  'der \xe0 la d\xe9mo' \
  'simul' 'PROTOTYPE' 'TESTER LE' 'Aucun SMS r' 'Aucune r'; do
  if grep -q -F -- "$pat" "$F"; then
    echo "TROUVÉ dans la release : $pat"
    bad=1
  fi
done
if [ "$bad" = "0" ]; then
  echo "OK : aucune mention démo ou « simulé » dans la release normale."
else
  echo "ÉCHEC : la release contient du texte de démonstration."
  exit 1
fi
