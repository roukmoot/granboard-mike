# Sacoche Darts — prototype V8 🎯

**Sacoche Darts**, le logiciel 100 % local pour Granboard 3S
(nom choisi par Mike le 2027-01-01 ; identifiant technique inchangé
`fr.mike.granboard`, donc comptes et records conservés).

Logiciel 100 % local pour la **Granboard 3S** de Mike : l'iPhone lit chaque
fléchette en Bluetooth, tient les comptes joueurs et les moyennes, pilote les
**Philips Hue** du réseau local, et l'écran se recopie sur la TV via
l'Apple TV (recopie d'écran). Aucun jeu sur internet, aucun compte en ligne.

## Ce que contient cette V8

- **50 jeux**, le meilleur de chaque marque, **tous jouables
  jusqu'à 10 joueurs** (les jeux en camps — Freeze 01, X01 Duo,
  Cricket Duo, Cricket Anglais — opposent les positions impaires
  aux paires, à 4, 6, 8 ou 10 joueurs), choisis après étude des
  catalogues officiels (Gran, Dartslive, cibles électroniques, applis
  des champions). **Aucun jeu d'entraînement** : que des jeux à jouer
  entre amis ou en solo. De 1 à 10 joueurs selon le jeu (sélection
  dans l'onglet Joueurs, dans l'ordre de lancer), bouton « Annuler »
  pour corriger une fléchette. À l'écran, les scores se répartissent
  des deux côtés, équilibrés : 2 joueurs = 1 de chaque côté,
  10 joueurs = 5 de chaque côté, et le joueur en cours s'affiche en
  grand au centre.
- **Identité « Sacoche Darts » intégrée** : logo officiel
  validé par Mike (cible façon Granboard 3S — cadre noir,
  numéros éclairés dans l'ordre officiel, segments noir/blanc,
  anneaux rouge/vert — typo serif or champagne) en **icône
  d'appli**, en **écran d'accueil** à l'ouverture (2 s), et en
  bandeau de marque en haut de l'écran de partie.
- **Retour au lancement** : un bouton « 🏁 Retour au
  lancement » ramène à l'écran de lancement (et à son Top 10
  mis à jour) après une partie.
- **Mode paysage** : l'écran recopié sur la TV est en
  paysage — l'appli autorise la rotation (portrait + paysage)
  et l'écran de partie s'adapte automatiquement au paysage :
  colonnes de joueurs élargies et score central géant,
  lisible depuis le canapé.
- **Classement Top 10 par jeu** : sur l'écran de LANCEMENT
  uniquement (avant de lancer la partie, jamais pendant la
  partie), l'écran affiche les 10 meilleurs
  joueurs pour CE jeu, d'après les records de leurs comptes
  (le plus haut score, ou le plus bas pour Golf / Golf 18 /
  Low Score / Cut-Throat ; pour les X01, classement par moyenne,
  et par victoires pour Killer / Killer Aveugle / Knockout /
  Suis le Chef). Médailles pour les 3 premiers.
- **Comptes joueurs avec records** : chaque compte garde ses
  meilleurs scores par jeu (le plus haut, ou le plus bas pour le
  Golf et le Low Score), affichés dans l'onglet Joueurs.
  - **Compétition** : X01 (301 / 501 / 701 / 901, sortie en double,
    sorties conseillées), Cricket, Cricket Cut-Throat,
    Tactics (Mickey Mouse, le Cricket XXL), Cricket Sans Points,
    Hidden Cricket (cibles secrètes, façon Gran), et les jeux en
    équipes de 2 (à 4 joueurs, équipes = joueurs 1+3 contre 2+4) :
    Freeze 01 (le jeu d'équipe de Gran : impossible de sortir si ton
    partenaire est « gelé »), X01 Duo et Cricket Duo (score et marques
    partagés par équipe), Grand Prix 501 (le format du World
    Grand Prix : double entrée, double sortie).
  - **Classiques des pubs** : Horloge, Shanghai, Killer, Golf
    9 et 18 trous, Baseball, All Fives (51 par 5), Scram,
    Split Score (départ 40, rater divise par deux), et les jeux de
    score des bars Gran / Dartslive : Count-Up, Cricket Count-Up,
    Eagle's Eye, Shoot Out, Half-It, Bermuda Triangle,
    Count-Up Multiple (2e fléchette ×2, 3e ×3), Grand Shanghai
    (le Shanghai en 20 manches), Cricket Anglais (batte et lancer,
    à 2 ou en équipes de 2).
  - **Fun** : Morpion, Knockout, Gotcha 301, Fun Mission (façon Gran),
    Chasse au trésor (indices de chaleur sur la cible), Survivor
    (les centres enlèvent des points aux adversaires), Football
    (le centre donne le ballon, les doubles sont des buts),
    Lucky Balloon (le ballon commun éclate… éliminé !),
    Mort Subite (le plus petit total de la manche sort),
    Blackjack 21 (21 pile = 30 points, plus = 0), Low Score
    (le plus petit total gagne, un raté coûte 60), Chasse au Renard
    (la poursuite autour du cadran), Suis le Chef (copie le segment
    du chef ou perds une vie), Bingo (carte de 6 numéros), Course de
    Chevaux, Conquête (3 touches pour prendre un territoire),
    Horloge à Vies, Beyond Top (façon Gran : bats le score précédent
    ou perds une de tes 6 vies), Bataille Navale (5 bateaux secrets
    à couler), Bowling (10 manches, des quilles), Killer Aveugle
    (ton numéro est secret, même pour toi), Cricket Joker
    (un numéro joker par manche qui marque où tu veux).
- **Cible Granboard en Bluetooth** : chaque impact est lu automatiquement
  (table complète des 82 segments : simples, doubles, triples, 25, BULL).
  Le bouton reset de la cible passe au joueur suivant.
  L'onglet **Cible** montre le journal brut reçu : c'est l'outil de
  diagnostic du premier test.
- **Comptes joueurs locaux** : prénom, couleur personnelle, moyenne pour
  3 fléchettes, manches gagnées — sauvegardés sur l'iPhone.
- **Philips Hue** : association au pont en local (bouton rond du pont),
  choix des lumières de la cible, couleur du joueur dont c'est le tour,
  flash doré sur un 180 ou une victoire, rouge sur un bust.
- **Saisie manuelle** de secours (simple/double/triple + numéro) si la
  cible n'est pas connectée.

## Compiler sans Mac, avec GitHub (gratuit)

Le code vit sur GitHub ; à chaque envoi, GitHub Actions lance un Mac dans
le cloud qui compile l'application et produit le fichier `GranboardMike.ipa`
(onglet **Actions** du dépôt → dernier passage vert → artefact
**GranboardMike-ipa** à télécharger).

Première mise en place, depuis le PC Windows :

1. Sur github.com, créer un dépôt **public** nommé `granboard-mike`
   (public = minutes Mac gratuites ; le code ne contient aucune donnée
   personnelle).
2. Installer **GitHub Desktop** (gratuit) et cloner le dépôt.
3. Copier **tout le contenu** de ce dossier dans le dépôt cloné
   (y compris le dossier caché `.github` : c'est lui qui lance la
   compilation automatique).
4. Dans GitHub Desktop : écrire un résumé, **Commit**, puis **Push**.
5. Sur github.com, onglet **Actions** : la compilation démarre toute
   seule. Au bout de quelques minutes, télécharger l'artefact
   **GranboardMike-ipa** et le dézipper pour obtenir `GranboardMike.ipa`.

Si la compilation échoue (croix rouge), ouvrir le passage en échec et
envoyer une capture du journal d'erreur : la correction se fait dans le
code, puis un nouveau Push relance tout.

## Installer sur l'iPhone, sans Mac : SideStore (gratuit)

Apple exige une signature pour installer une appli hors App Store.
**SideStore** (sidestore.io) signe l'appli avec ton identifiant Apple,
gratuitement, depuis le PC Windows la première fois ; ensuite tout se fait
sur l'iPhone.

- Signature gratuite = **7 jours**. Passé ce délai, l'appli ne s'ouvre plus
  tant qu'on ne la « rafraîchit » pas dans SideStore (un appui, en Wi-Fi).
  **Les comptes joueurs et les statistiques sont conservés.**
- Maximum 3 applis de ce type sur l'iPhone : on n'en a qu'une.

## Premier test de la cible

1. Allumer la Granboard, **fermer l'appli Granboard officielle**
   (la cible ne parle qu'à une seule appli à la fois).
2. Dans Granboard Mike, onglet **Cible** → « Connecter la cible »,
   accepter l'autorisation Bluetooth.
3. Lancer quelques fléchettes et vérifier l'onglet Partie.
   Si un impact affiche « Code inconnu », noter le code du journal brut
   (ou faire une capture) : la table des segments sera corrigée.

## Notes techniques

- Service Bluetooth Granboard : `442f1570-8a00-9a28-cbe1-e1d4212d53eb`,
  une notification ASCII par impact (ex. `3.4@` = triple 20, `BTN@` =
  bouton reset). Protocole documenté par la communauté.
- Hue : API locale du pont (`http://<ip>/api`), aucun cloud.
- iOS 17 minimum. Écran maintenu allumé pendant les parties.
  Penser au mode Concentration « Fléchettes » pour éviter qu'un appel
  coupe la recopie sur la TV.
