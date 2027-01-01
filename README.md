![VICEHUSTLING VF – De Dealer à Parrain](images/banner.png)

# VICEHUSTLING VF – De Dealer à Parrain

Ajout **non officiel** pour VICEHUSTLING, construit à partir de la version **1.6.1** du mod original
et de sa traduction française **VICEHUSTLING VF 2.0**. Vous ne faites plus seulement du deal : vous
montez un réseau, vous placez des gérants sur vos coins, vous tenez tête aux gangs… et la police
monte un dossier sur vous.

> Mod original **VICEHUSTLING** par **Sylvester404** · Traduction française par **Vito98** ·
> Ajouts par **bldoti** · Licence **CC BY-NC 4.0** · Usage non commercial uniquement.
> Voir [CREDITS.md](CREDITS.md).

## Ce que le mod apporte

### Gérants de coin *(nouveau)*
- Sur un de vos coins, dans l'appli : **« Engager un gérant »**. Il n'y a rien à payer à l'embauche :
  il se paie sur le cash.
- Toutes les **5 minutes**, il verse le cash du coin sur votre compte **BuckMe** et garde sa part.
- Quand le coin a moins de 50 g, il va chercher la came dans votre **trap house** la plus proche, par
  trajets de **100 g** au plus : 2 minutes pour charger, plus le trajet.
- S'il repère un dossier de police sur le coin, il **cache toute la came** dans votre trap house.
  Il ne le repère pas toujours : 70 % en patrouille, 50 % en perquisition, 30 % en opération. Si la
  police arrive avant qu'il ait fini, elle le prend avec la came.
- Sur la route, il peut se faire **braquer** (plus la trap house est loin, plus c'est risqué) ou
  **contrôler** (plus le coin est chaud, plus c'est risqué). Les gros versements font monter la tension.
- **3 rangs** : débutant (10 %), confirmé après 10 missions (15 %), expert après 30 (20 %). Plus il
  monte, plus il est rapide et prudent.
- Pendant une descente, il a **50 %** de risque d'être arrêté, et il peut alors parler.

### Dossier de police *(nouveau)*
- Un dossier sur **vous**, de 0 à 100, visible sur la page principale de l'appli.
- Il se remplit avec vos ventes, vos poursuites, les descentes sur vos coins, vos gars arrêtés et
  les **témoins** qui parlent.
- **Surveillé** (30) : vos coins chauffent plus vite. **Enquête** (60) : la police peut geler une partie
  des gros versements de vos gérants. **Mandat d'arrêt** (85).
- Un gars arrêté peut menacer de parler : **10 minutes** pour le faire taire (10 000 $).
- Pour le faire baisser : l'**avocat** (−25 points), **corrompre un flic** (25 000 $, −40 points, mais il
  peut vous balancer), ou faire profil bas (il retombe tout seul).

### Mandat d'arrêt *(nouveau)*
- Toute la **région de police** du coin passe en **zone rouge** : Vice City, Vice Beach, Hamlet,
  Key Lento, Ambrosia, Port Gellhorn, Capri, la périphérie de Vice City ou un des comtés.
- Dès que vous y entrez, une patrouille vous reconnaît : **4 étoiles**, et les voitures de police
  proches allument gyrophares et sirène. Ailleurs, vous êtes tranquille.
- Seul l'**avocat du mandat** peut le lever : **250 000 $**.

### Descentes de police
- Chaque coin a sa propre **tension** (0 à 100). À 40, la police monte un dossier : 4 minutes pour
  redescendre sous 35, sinon elle vient.
- **3 niveaux** : patrouille (une fouille), perquisition, opération élimination. Les voitures arrivent
  par la route, gyrophares et sirène, de jour comme de nuit.

### Guerres de gangs
- Les gangs attaquent vos **blocs** et vos **coins** avec **22 hommes**. Alerte, puis 4 minutes pour y aller.
- Vos gars visent mieux, attaquent l'ennemi le plus proche, et ceux qui restent plantés sont relancés.

### Votre bande
- Jusqu'à **10 gardes du corps** et **10 coins**.
- En voiture, ceux qui n'ont pas de place vous suivent en **convoi**.
- **Bagarres** : à mains nues, votre bande se bat aux poings ; arme en main, ils sortent les leurs.

## Installation

**Il faut** : VISE (testé avec 1.2.5) et VICEHUSTLING VF 2.0 déjà installés.

1. Fermez le jeu.
2. Téléchargez le zip de la dernière [Release](../../releases) et décompressez-le.
3. Double-cliquez sur **INSTALLER.bat** et attendez le message « OK ».
4. Lancez le jeu.

Le plugin `drug-inv.asi` est déjà compilé dans le zip de la Release : pas besoin de Visual Studio.
Vos anciens fichiers sont gardés (`.ancien`, `.avant_descente`, `.avant_defense`).

**Désinstaller** : jeu fermé, double-cliquez sur **ANNULER_DESCENTE.bat**.

**En cas de problème** : vérifiez `enable_luau_watch = true` dans `vise.ini`, et que les scripts
`drug_*` sont sur ON dans le menu VISE (Insert ou F4). L'antivirus peut se méfier de `drug-inv.asi`
(plugin non signé, courant pour les mods ASI).

## Régler le mod

Tous les chiffres se règlent au début de `drug_plug.luau` :
- ligne **`manager`** : les gérants (part, délais, trajets, risques, rangs) ;
- ligne **`dossier`** : le dossier et le mandat (seuils, prix, étoiles).

Pour essayer chaque nouveauté tout de suite : `test = true` dans la ligne `dossier`, puis les lignes
**« Test »** de l'appli (page principale).

## Les sources

| Fichier | Rôle |
|---|---|
| `drug_inv.c` | Plugin natif (drug-inv.asi) : PNJ, combats, gardes du corps, convoi |
| `drug_inputs.h`, `gen_inputs.py` | Table des touches du plugin |
| `build.bat` | Compile le plugin (Visual Studio C++) |
| `drug_plug.luau` | Coins, tension, gérants, dossier de police, mandat |
| `drug_descente.luau` | Descentes de police |
| `lib/drug_turf.luau` | Territoires, gangs, défense des blocs et des coins |
| `drug_dealer.luau` | Réserves des trap houses pour les gérants, ordres au plugin |
| `drug_menu.luau` | L'appli : lignes du dossier et des tests |
| `drug_dropoff.luau` | Argent (BuckMe) |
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

**From Dealer to Kingpin.** Unofficial add-on for **VICEHUSTLING** (original mod by **Sylvester404**),
built on version **1.6.1** and its French translation **VICEHUSTLING VF 2.0** (by **Vito98**).
It adds **corner managers** (they bank the cash on BuckMe, restock from your trap house trip by
trip, hide the drugs when the police open a file, and rank up), a **police file on you** (watched,
investigation, arrest warrant; witnesses to silence, cops to bribe, a lawyer), an **arrest warrant**
that puts the corner's whole police region on alert until you pay $250,000, police raids on corners
(3 levels), gang attacks on blocks and corners (22 men), bodyguard convoys and bare-handed fights.
Install: download the latest Release, run `INSTALLER.bat` with the game closed.
CC BY-NC 4.0, non-commercial.
