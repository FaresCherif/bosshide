# Roadmap BossHide

## Vision

Un employé veut passer son après-midi aux toilettes. Il doit traverser l'open space sans se faire repérer par le patron, et franchir des obstacles (codes, clés, questions) que le patron multiplie d'un niveau à l'autre pour l'en empêcher.

- **Version finale** : 11 niveaux de difficulté croissante, avec score et chrono.
- **Échéance** : aucune.
- **Hors périmètre (pour l'instant)** : multijoueur, éditeur de niveaux, histoire à embranchements.

## État actuel

Fait :

- [x] Déplacement gauche/droite, caméra qui suit le joueur
- [x] Zone d'arrivée, message de réussite, restart avec R
- [x] Manager fixe : cycle face/dos, scan en trois tiers, game over si repéré
- [x] Flèche d'anticipation du scan
- [x] Bureaux : état « travail » qui rend le joueur invisible
- [x] Manager patrouilleur avec une vision courte vers l'avant

## Jalons

Chaque ligne correspond à une tâche du cycle de CLAUDE.md. Priorités : **P1** indispensable, **P2** souhaitable, **P3** bonus.

### M1 – Obstacles (les « tâches » du pitch)

| Statut | Prio | Fonctionnalité | Critère de fin | Dépend de |
|---|---|---|---|---|
| [x] | P1 | Porte verrouillée | Une porte bloque le passage tant qu'elle n'est pas ouverte ; prise dans un mur, elle cache la pièce derrière (dans le noir jusqu'au mur du fond, éclairée en fondu à l'ouverture), et les managers ne voient pas à travers une porte fermée | – |
| [x] | P1 | Clé à ramasser | Le joueur ramasse une clé avec F (touche dessinée au-dessus de la clé quand il est à portée) ; E ouvre la porte associée avec | Porte |
| [x] | P1 | Code à lire | Un code de 4 chiffres tiré au hasard, sur un post-it : E l'affiche tant que le joueur reste devant (à retenir de tête) | – |
| [x] | P1 | Digicode | E ouvre un panneau de saisie au clavier (0-9, Retour arrière, Entrée, Échap) ; le bon code ouvre la porte. Le jeu continue pendant la saisie. Un mauvais code fait perdre 100 points et attire le manager qui patrouille (il va au digicode, attend 3 s, puis reprend sa ronde) | Porte, Code |
| [x] | P1 | Collègue et QCM | Un collègue bloque le joueur au passage et pose une question à 3 choix (touches 1-2-3) ; le joueur est protégé pendant la question. Une mauvaise réponse coûte 100 points et fait foncer le manager qui patrouille (2× sa vitesse) | – |
| [x] | P2 | Le joueur est vulnérable pendant une interaction | Le jeu continue pendant la saisie du digicode ; pendant la question du collègue, le joueur est protégé | Digicode, QCM |

### M2 – Boucle de jeu

| Statut | Prio | Fonctionnalité | Critère de fin | Dépend de |
|---|---|---|---|---|
| [x] | P1 | Chrono | Le temps du niveau s'affiche et s'arrête à l'arrivée | – |
| [x] | P1 | Score | 1000 − 10 par seconde, sans descendre sous 0, affiché seulement à l'arrivée ; pas de score au game over | Chrono |
| [x] | P1 | Données de niveau | Un niveau est décrit dans sa propre scène, chargée par un gestionnaire | – |
| [x] | P1 | Enchaînement des niveaux | Une réussite mène au niveau suivant ; un échec relance le même | Données de niveau |
| [x] | P2 | Sauvegarde | Les niveaux débloqués, les meilleurs scores et la photo du badge sont conservés ; une broyeuse dans le menu efface tout après confirmation | Score, Enchaînement |

### M3 – Contenu : les 10 niveaux

Progression indicative, à ajuster en jouant :

| Niveaux | Introduit |
|---|---|
| 1–2 | Manager fixe et bureaux (tutoriel) |
| 3 | Clé et porte |
| 4 | Manager patrouilleur |
| 5 | Code à lire et digicode |
| 6 | Collègue et QCM |
| 7–8 | Combinaisons, plusieurs managers |
| 9–10 | Tout à la fois, limite de temps (compte à rebours, game over « TOO LATE! ») |
| 11 | La RH immobile et le sifflet, avec tout le reste |

- [x] P1 – Niveaux 1 à 11 jouables du début à la fin (managers réglables par niveau, affiches de tutoriel, limite de temps aux niveaux 9–10)
- [x] P2 – Courbe de difficulté : estimation théorique de chaque niveau (temps expert, indice de difficulté), temps de référence par niveau pour le score (1000 tant qu'on fait le par), limites des niveaux 9–11 à ×2 / ×1,75 / ×1,5 du temps expert (70 s chacun), courbe en dents de scie vérifiée par les tests, niveau 4 à deux patrouilles ; validation en jeu à faire par l'utilisateur
- [x] P2 – Sorties alternatives : couloirs 1 (devant) et 2 (derrière une cloison basse, plus haut, avec son propre sol, ses armoires et sa patrouille aux niveaux 7–10 ; Haut/Bas aux ouvertures, la caméra suit ; le Boss voit les deux couloirs, une patrouille seulement le sien ; visions en cônes, plus de flèche ; les portes coupent les deux couloirs ; depuis le couloir 2, le couloir 1 est vu en transparence ; le Boss statique est à l'arrière-plan) et placard de ménage secret aux niveaux 4–10 (trousseau du concierge à trouver au fond, bonus +200, tampon « JANITOR'S CLOSET », note du Boss à part, balai sur le post-it du niveau, sauvegardé)
- [x] P2 – RH et sifflet (niveau 11) : une RH postée de face surveille une bande de 200 px ; le joueur sifflote (A, délai 5 s, immobile 1 s) pour l'attirer dans un rayon de 450 px (pas à travers une porte fermée) ; elle marche de profil vers le bruit, cherche 3 s à gauche et à droite, puis rentre à son poste ; « ? », notes, onde au sol et sifflet au HUD ; une RH dans chaque couloir au niveau 11
- [x] P2 – Scènes de scénario : une petite animation dans le décor du jeu pour l'introduction (lundi 9 h, discours « grande famille » du patron toxique, l'employé s'enferme aux toilettes pour ne rien faire) et pour la fin (vendredi 9 h, les toilettes sont déjà prises : inspirés par le joueur, les collègues ont mis en place des réservations), jouées à chaque fois ; Entrée passe à l'étape suivante, Échap passe la scène

### M4 – Habillage

- [x] P1 – Menu principal et sélection de niveau (déblocage et meilleur score par niveau affiché dans le sélecteur, sauvegardés)
- [x] P1 – Écrans de fin de niveau (score, chrono, meilleur score et « New best! », boutons Next/Finish, Replay, Level select ; réussite imprimée sur un ticket de papier toilette qui se déroule ; bilan annuel en diplôme « Employee of the Year » encadré au mur, avec la photo du badge, le total, le meilleur total sauvegardé et « New record! », boutons Play again et Mission list)
- [x] P2 – Graphismes : interface (thème « open space sarcastique », polices, rangs, animations), décor d'open space en parallaxe, et personnages de la Fabrique à collègues (`../fabrique-collegues`, style « Marqueur ») : le joueur (une apparence par photo du badge, marche de profil, frappe au clavier à son bureau, fouille dans les armoires), le Boss qui surveille (yeux sur le tiers regardé, derrière les armoires), le manager qui patrouille et la collègue. Décor de jeu : armoires à tiroirs, porte en bois « ARCHIVES » et porte « STAFF ONLY » à digicode (dessinées ouvertes une fois franchies), post-it et code sur un grand post-it, panneau du digicode en vrai clavier, et porte des toilettes VACANT puis OCCUPIED à l'arrivée
- [x] P2 – Profondeur : le couloir 2 se lit comme plus loin (parallaxe par plan autour du centre de l'écran, rien ne glisse quand la caméra bute contre un mur, moquettes en perspective avec halos de néons, tranche et chants de la cloison, échelle 0,75 au fond, Boss compris), le joueur s'enfonce de dos dans l'ouverture et revient de face (nouvelles marches de la Fabrique), le couloir 1 devient flou et transparent depuis le couloir 2 ; dans tous les niveaux : sol en perspective, ombres au sol, premier plan flou de mobilier ; le couloir 2 court d'un mur à l'autre sur tout l'étage, fermé par des murs en perspective (murs du bâtiment, des portes, et un mur derrière la collègue au niveau 10), plus de cartons ; les portions du couloir 2 sans ouverture (salle de départ des niveaux 5, 8, 9 et 10) sont un mur plein
- [x] P2 – Sons : bruitages de synthèse générés par `tools/make_sounds.py` (pas sur la moquette, tiroir des armoires et clavier du bureau, dun dun DUN quand on est repéré, cœur qui bat dans les 10 dernières secondes, clé, serrure et pièce qui s'éclaire, tonalités du digicode, buzzer et carillon, post-it, bulle, ta-da et trombone triste du quiz, pas pressés du manager attiré, fanfare, papier et tampons, pointeuse, broyeuse, machine à café, clics), avec un curseur de volume sur le haut-parleur du menu et dans la pause café
- [x] P2 – Roue des récompenses : chaque réussite rapporte des pièces (score / 20 + 5 × niveau, moitié au rejeu, imprimées sur le ticket) ; une roue « Rewards » au mur du menu coûte 100 pièces par tour et débloque les tenues (seule The Classic est libre au départ, 9 photos à gagner et 4 nouvelles tenues de la Fabrique : Safety Officer, Night Shift Chef, The Hacker, Alien Intern), avec deux cases blagues (« Thank-you email », « Pizza party » qui rend 50 pièces) ; « Wear it » met la tenue gagnée ; tenues verrouillées tamponnées LOCKED dans le choix de photo ; pièces et tenues sauvegardées, effacées par la broyeuse
- [x] P2 – Roue façon jeu télé : seule la moitié haute d'une grande roue immobile au repos se voit ; faisceau de projecteur net dans le noir pendant la rotation et la révélation ; 4 raretés (Common, Rare, Epic, Legendary) aux poids cachés (6/3/2/1, blagues 3), en couleur franche sur les cases, la carte du lot et les post-its du choix de photo ; roue inclinée vue d'un peu au-dessus avec sa tranche dorée, dans l'open space le soir sur une estrade, un reflet qui balaie toute la roue, un projecteur qui épouse la roue, en relief avec un motif par rareté (rayures, étoiles, éclats qui scintillent), le portrait en couleur de chaque tenue sur sa case et le personnage entier sur la carte du lot (plus de noms qui sautent), ampoules en vagues et éclat sur le bord doré au repos, le nom de la case sous l'aiguille au-dessus, ampoules en chenillard, un seul reflet qui fait le tour sur les Legendary ; une tenue gagnée garde sa case grisée et cochée et n'est plus tirée ; confettis de bureau croissants, soleil de rayons dorés et tampon LEGENDARY! ; un son par palier
- [x] P3 – Musique d'ambiance : boucles de synthèse générées par `tools/make_music.py` (choisies sur la planche « Musiques BossHide ») ; musique d'ascenseur sur le menu, le choix de mission, la pause café (le jazz du niveau reprend où il en était), les scènes d'histoire (plus douce) et le bilan ; jazz feutré pendant les niveaux, avec une couche tension qui monte dans la zone d'un Boss, près d'une patrouille ou d'une RH (ou attirée) et dans les 10 dernières secondes, et s'éteint en fondu à la fin du niveau ; musique funky pour la roue, baissée pendant le tirage ; saxo de la victoire sur le ticket de réussite et valse des RH sous l'avertissement (BUSTED et TOO LATE), qui entrent après le jingle ; curseur « Music » sur le haut-parleur du menu et dans la pause, sauvegardé à part

### M5 – Release

- [x] P1 – Export et build jouable (Windows : un seul .exe ; Web : HTML5 sans threads, canevas fixe 1152x648, sans Resign ; icône BossHide ; `export.ps1` exporte dans `builds/windows` et `builds/web`)
- [x] P2 – Déploiement automatique sur itch.io (GitHub Actions : un tag `vX.Y.Z` teste, exporte et publie les canaux `windows` et `html5`)
- [x] P2 – Pause (Échap : Resume, Level select, Main menu)
- [x] P2 – Polish : réglages, remappage des touches (formulaire RH « Keyboard Accommodation Request » ouvert par le clavier accroché au mur du menu ou depuis la pause café : deux touches par action, échange si la touche est prise, touches réservées refusées, sauvegardé avec le volume ; affiches et aides nomment la touche choisie)

## Backlog d'idées

Idées non planifiées, à piocher quand un jalon se libère :

- **Photocopieuse** : maintenir E pendant quelques secondes pour récupérer un document indispensable.
- **Téléphone qui sonne** : il faut décrocher rapidement, sinon le patron se retourne.
- **Mot de passe d'ordinateur** : retrouver un indice dans le niveau pour déverrouiller un poste.
- **Café à apporter** au patron pour le distraire quelques secondes.
- **Collègue bavard** : il bloque le passage tant qu'on ne lui a pas répondu.
- **Cachettes** : plante, armoire, sous un bureau.
- **Caméras de surveillance** avec un balayage fixe.
- **Collègue délateur** qui prévient le patron s'il voit le joueur.
- **Jauge d'envie pressante** qui monte au fil du temps.
- **Saut ou plusieurs étages** (escaliers, ascenseur).
- **Autres sorties** : toilettes de la direction (clé dorée du Boss), sortie de secours (alarme, score divisé), ascenseur (attente exposée), salle de réunion (dossier à prendre) ; styles de réussite (Ghost, Speedrun, Zero effort).

## Questions ouvertes

- **Score** : bonus pour les tâches optionnelles ?
- **Graphismes** : personnages générés par la Fabrique à collègues (décidé). Images SVG générées par `export-bosshide.js` (décidé), un personnage à thème pour chacune des quatre photos d'objets du badge (décidé).
- **Scènes de scénario** : petite animation dans le décor du jeu, intro et fin seulement, jouées à chaque fois, textes écrits par Claude (décidé). Des scènes entre les niveaux restent possibles plus tard.
