# MWANA — Les aventures du petit Kinois

**Package :** `com.bomoko.mwana` · **Moteur :** Godot 4.3 (2D) · 100 % gratuit (dessins et sons générés par le code)

## Le jeu

Mwana, un petit Kinois en vareuse des Léopards, traverse Kinshasa en courant et en sautant.

- **Ramasser :** les pièces **FC**. Toutes les 100 pièces, il gagne une vie.
- **Ennemis :** les **chèvres têtues** et les **moustiques**. Il les élimine en leur sautant dessus.
- **Caisses :** il les frappe par en dessous pour obtenir une pièce, un **mikate** (il grandit et résiste à un coup) ou un **pili-pili** (8 secondes d'invincibilité).
- **Briques :** quand il est grand, il peut les casser.
- **Objectif :** atteindre le **drapeau de la RDC** au bout de chaque niveau.

**Niveaux :**
1. Matonge.
2. Marché Gambela.
3. Bord du Fleuve, avec des pirogues mobiles au coucher du soleil.

## Créer ou modifier un niveau

Les niveaux sont de simples cartes texte dans `data/levels.json`, de 12 lignes chacune. Chaque caractère représente une case :

| Caractère | Signification |
|---|---|
| `#` | sol |
| `B` | brique |
| `?` | caisse avec une pièce |
| `M` | caisse avec un mikate |
| `P` | caisse avec un pili-pili |
| `o` | pièce |
| `g` | chèvre |
| `m` | moustique |
| `=` | pirogue |
| `~` | eau |
| `S` | départ |
| `F` | drapeau |
| `.` | vide |

Toutes les lignes d'un niveau doivent avoir **la même longueur**.

## Build

Le fonctionnement est le même que pour Tatu : poussez sur `main`, puis téléchargez l'APK dans **Actions → artifact `mwana-apk`**.
