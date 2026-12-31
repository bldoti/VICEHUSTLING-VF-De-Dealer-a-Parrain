![VICEHUSTLING VF – Guerre des Rues](images/banner.png)

# VICEHUSTLING VF – Guerre des Rues

Ajout **non officiel** pour VICEHUSTLING, construit à partir de la version **1.6.1** du mod original
et de sa traduction française **VICEHUSTLING VF 2.0**. Il rend la rue vivante et dangereuse :
la police surveille vos coins, les gangs reviennent pour de vrai, et votre bande vous suit partout.

> Mod original **VICEHUSTLING** par **Sylvester404** · Traduction française par **Vito98** ·
> Licence **CC BY-NC 4.0** · Usage non commercial uniquement. Voir [CREDITS.md](CREDITS.md).

## Ce que le mod apporte

### Descentes de police
- Chaque coin a sa propre **tension** (0 à 100), selon votre façon de le gérer : marchandise laissée
  sur place, argent non récupéré, coups de feu à côté, arrivée avec des étoiles.
- À 40, la police monte un dossier : 4 minutes pour redescendre sous 35, sinon elle vient.
- **3 niveaux** : patrouille (40), perquisition (60), opération complète (85) avec sirènes, gyrophares
  et renforts.
- Pendant l'opération complète, la police vous ignore tant qu'elle ne vous voit pas ; repéré, c'est
  5 étoiles. Tous vos dealers tombés : le coin est fermé 10 minutes.
- Un policier ne vous met en joue que si vous êtes à côté des dealers (1 étoile). Vos hommes ne
  tirent pas tant que vous n'avez pas tiré.

### Guerres de territoire
- **Blocs** : quand un gang revient sur un de vos blocs, alerte et 4 minutes pour y aller, puis
  **22 hommes** d'un coup. Tous à terre : le bloc reste à vous, et 4 étoiles.
- **Coins** : quand un gang s'en prend à un de vos coins, alerte et 4 minutes, puis **30 hommes**
  dès que vous êtes à moins de 45 m. Vos gars du coin restent tels quels et se battent avec vous.
  Pas venu : le coin est braqué ou ses ventes bloquées, comme dans le mod d'origine.
- Attaquants plus précis et plus réactifs ; ceux qui restent plantés sont relancés.

### Votre bande
- Jusqu'à **10 gardes du corps** et **10 coins**.
- En voiture, ceux qui n'ont pas de place prennent le véhicule le plus proche et vous suivent en
  **convoi** (même méthode de filature que Cops Control Overhaul).
- **Bagarres** : à mains nues contre quelqu'un sans arme, votre bande se bat aussi aux poings ;
  arme en main, ils sortent les leurs.

### Et aussi
- Correction des virements vers BuckMe.
- Pas de touche de test dans cette version.

## Installation

**Il faut** : VISE (testé avec 1.2.1 et 1.2.5) et VICEHUSTLING VF 2.0 déjà installés.

1. Fermez le jeu.
2. Téléchargez le zip de la dernière [Release](../../releases) et décompressez-le.
3. Double-cliquez sur **INSTALLER.bat** et attendez le message « OK ».
4. Lancez le jeu.

Le plugin `drug-inv.asi` est déjà compilé dans le zip de la Release : pas besoin de Visual Studio.
Vos anciens fichiers sont gardés (`.ancien`, `.avant_descente`, `.avant_defense`).

**Désinstaller** : jeu fermé, double-cliquez sur **ANNULER_DESCENTE.bat** (descentes et défense des
blocs et des coins retirées ; le plugin et la correction BuckMe restent).

**En cas de problème** : vérifiez `enable_luau_watch = true` dans `vise.ini`, et que les scripts
`drug_*` sont sur ON dans le menu VISE (Insert ou F4). L'antivirus peut se méfier de `drug-inv.asi`
(plugin non signé, courant pour les mods ASI).

## Les sources

| Fichier | Rôle |
|---|---|
| `drug_inv.c` | Plugin natif (drug-inv.asi) : PNJ, combats, gardes du corps, convoi |
| `drug_inputs.h`, `gen_inputs.py` | Table des touches du plugin |
| `build.bat` | Compile le plugin (Visual Studio C++) |
| `drug_descente.luau` | Descentes de police (nouveau script) |
| `drug_plug.luau` | Coins, tension, gardes du corps |
| `lib/drug_turf.luau` | Territoires, gangs, défense des blocs et des coins |
| `drug_dealer.luau`, `drug_dropoff.luau` | Scripts du mod modifiés (ordres au plugin, argent) |
| `INSTALLER.bat`, `ANNULER_DESCENTE.bat` | Installation et retour arrière |

Les modifications par rapport au mod d'origine sont marquées « ajout local » ou « local patch »
dans le code.

**Recompiler le plugin** : Visual Studio avec « Développement Desktop en C++ », puis `build.bat`
(ou `cl /nologo /LD /O2 /W3 drug_inv.c /Fe:drug-inv.asi` dans une invite de commande Visual Studio).

## Avertissement

Projet de fan, non affilié à Rockstar Games ni à Take-Two Interactive. Ce dépôt ne contient aucun
fichier du jeu ni de VISE, seulement les fichiers du mod.

---

## English

Unofficial add-on for **VICEHUSTLING** (original mod by **Sylvester404**), built on version **1.6.1**
and its French translation **VICEHUSTLING VF 2.0** (by **Vito98**). It adds police raids on corners
(3 levels, based on each corner's heat), real gang attacks on your blocks (22 men) and corners
(30 men), bodyguard convoys in cars and bare-handed fights for your crew. Install: download the
latest Release, run `INSTALLER.bat` with the game closed. CC BY-NC 4.0, non-commercial.
