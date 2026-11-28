<div align="center">

<img src="https://prixio-99b2e6292fa0.herokuapp.com/icons/icon-192.png" width="96" height="96" alt="PRIXIO"/>

# PRIXIO

**Le meilleur prix, partout.** · Ne paye plus jamais trop cher.

Le site de présentation de PRIXIO, le comparateur de prix intelligent pour iPhone.

[Site (Heroku)](https://prixio-99b2e6292fa0.herokuapp.com/) · [Site (GitHub Pages)](https://maxlestage.github.io/PRIXIO/) · Français · English · Español

[![CI](https://github.com/maxlestage/PRIXIO/actions/workflows/ci.yml/badge.svg)](https://github.com/maxlestage/PRIXIO/actions/workflows/ci.yml)
[![GitHub Pages](https://github.com/maxlestage/PRIXIO/actions/workflows/pages.yml/badge.svg)](https://github.com/maxlestage/PRIXIO/actions/workflows/pages.yml)

</div>

---

PRIXIO est une application iOS (écrite en Swift) qui compare les prix d'un maximum de
boutiques, calcule le prix total livraison incluse et ouvre directement la meilleure offre.
Ce dépôt contient son **site de présentation**, écrit **entièrement en Rust** avec
[Paquets](https://github.com/maxlestage/Paquets).

## Ce que fait le site

| | |
|---|---|
| **100 % Rust** | Les pages, la feuille de styles, les icônes SVG, les images PNG (icônes de l'application, image de partage) et les animations sont écrites en Rust. Aucun fichier HTML, CSS ou JavaScript dans le dépôt. |
| **Mobile first** | Conçu d'abord pour le téléphone, de 320 px au grand écran, sans aucun défilement horizontal. |
| **Animé, en 2D** | Apparitions au défilement, téléphone animé, constellation de prix sur un canvas 2D, compteurs, défilés, cartes inclinées… Les animations s'arrêtent hors de l'écran et respectent « réduire les animations ». |
| **Interactif** | Cinq îlots WebAssembly : prix total, historique des prix, alerte de prix, comparateur de panier, assistant d'achat. |
| **Trois langues** | Français, anglais et espagnol : `/fr/`, `/en/`, `/es/`, choisis d'après le navigateur. |
| **Installable (PWA)** | Manifeste par langue, service worker, lecture hors ligne. |
| **Sobre** | Aucun cookie, aucun traceur, aucune ressource externe. Content-Security-Policy stricte. |

## Lancer le site

```sh
# 1. Le bundle du navigateur (îlots et animations) → pkg/
rustup target add wasm32-unknown-unknown
cargo install wasm-bindgen-cli --version 0.2.130 --locked
cargo build --lib --target wasm32-unknown-unknown --profile wasm-release
wasm-bindgen --target web --no-typescript --out-dir pkg \
  target/wasm32-unknown-unknown/wasm-release/prixio.wasm

# 2. Le serveur, sur http://localhost:3000 (PORT sur Heroku)
cargo run --release
```

Sans `pkg/`, le site fonctionne quand même, sans les îlots ni les animations au défilement.

Variables d'environnement : `PORT`, `SITE_URL` (adresse publique pour les URL canoniques ;
déduite de chaque requête sinon) et `BASE_PATH` (site publié dans un sous-dossier).

## Structure

| Dossier | Contenu |
|---|---|
| `src/i18n/` | les textes dans les trois langues (une traduction manquante ne compile pas) |
| `src/server/` | le serveur Paquets, les pages, les images dessinées par le programme, l'export statique |
| `src/style/` | la feuille de styles et toutes les animations CSS |
| `src/islands.rs` | les îlots interactifs, rendus par le serveur puis animés dans le navigateur |
| `src/client/` | le bundle WebAssembly : apparitions, compteurs, canvas 2D, menu, installation |
| `tests/` | chaque page dans chaque langue, les redirections, la PWA, l'export statique |

## Vérifications

```sh
cargo fmt --check
cargo clippy --all-targets -- -D warnings
cargo clippy --lib --target wasm32-unknown-unknown -- -D warnings
cargo test
```

## Déployer (depuis un téléphone)

Chaque push est testé par la [CI](.github/workflows/ci.yml) ; une branche verte est
**fusionnée automatiquement dans `master`** (sauf les branches `wip/...`), puis le site est déployé.

### GitHub Pages

1. Sur github.com : **Settings → Pages → Build and deployment → Source : GitHub Actions**.
2. **Actions → Deploy to GitHub Pages → Run workflow**.

[`pages.yml`](.github/workflows/pages.yml) exporte ensuite le site en fichiers statiques à
chaque fusion dans `master` : <https://maxlestage.github.io/PRIXIO/>.

```sh
# Le même export, à la main
BASE_PATH=/PRIXIO SITE_URL=https://maxlestage.github.io/PRIXIO cargo run --release -- export dist
```

### Heroku (buildpack emk/rust)

L'application [`prixio`](https://prixio-99b2e6292fa0.herokuapp.com/) tourne sur la pile
heroku-26 avec le buildpack [emk/rust](https://elements.heroku.com/buildpacks/emk/heroku-buildpack-rust) :
[`RustConfig`](RustConfig) compile le serveur et le bundle WebAssembly, le
[`Procfile`](Procfile) démarre le serveur.

Pour un déploiement automatique à chaque fusion dans `master` : sur github.com,
**Settings → Secrets and variables → Actions → New repository secret**, nom
`HEROKU_API_KEY`, valeur : la clé de Heroku (**Account settings → API Key → Reveal**).
[`heroku.yml`](.github/workflows/heroku.yml) fait le reste.

## L'application iOS

L'application (Swift, SwiftUI) est dans [`ios/`](ios) et part sur TestFlight depuis GitHub,
sans Mac : [`testflight.yml`](.github/workflows/testflight.yml).

| Dossier | Contenu |
|---|---|
| `ios/PRIXIO/` | l'interface : démarrage, recherche, boutiques, prix notés, favoris, réglages et crédits |
| `ios/Core/` | ce que l'app sait sans écran : les modèles entraînés, le catalogue, la recherche, les boutiques (`swift test --package-path ios/Core`) |
| `ios/Training/` | les données d'entraînement et le script qui entraîne les modèles |

Trois modèles tournent sur l'iPhone, sans réseau : **Rayon** (le rayon d'une recherche),
**Intention** (le moins cher, le meilleur, une comparaison, une alternative, le bon moment) et
**Étiquettes** (marque, modèle, stockage, taille, couleur, état, budget, mot par mot). Ils sont
entraînés en français, anglais et espagnol, et décident ensemble avec le catalogue : un produit
n'est reconnu que si le texte porte tous ses numéros et tous ses mots de variante (« Pro »,
« Max », « Classic »…) et aucun autre. Un jeu de 59 vrais intitulés de magasins, que les modèles
n'ont jamais vus, vérifie à chaque build qu'aucun produit n'est pris pour son voisin
(`testRealListingsAreReadAsAPersonWould`).

Ils se réentraînent ainsi :

```sh
pip install numpy scipy
python3 ios/Training/train.py   # réécrit ios/Core/Sources/PrixioCore/Resources
python3 ios/Tools/strings.py    # réécrit ios/PRIXIO/Strings.swift
```

Les pages lues en arrière-plan sur l'iPhone s'ouvrent en navigation privée. L'app déclare à
Apple ce qu'elle fait des données (`ios/PRIXIO/PrivacyInfo.xcprivacy`) et sa politique de
confidentialité est celle du site (`/{langue}/privacy/`), dont l'adresse est donnée à App
Store Connect par le workflow TestFlight.

Une annonce n'est gardée que si elle vend le produit lui-même : le début de son titre dit ce
qui est vendu (« Jeu vidéo Xbox Series X… », « Coque iPhone… », « Manette pour PS5 »), et un
test passe les 456 produits du catalogue au crible de ce qui se vend autour d'eux (jeux,
coques, pièces, packs, abonnements) : aucun de ces pièges n'est accepté. En second filet, un
prix lu très loin de ceux des autres boutiques est signalé « à vérifier » et n'est jamais le
meilleur prix.

Le neuf et le reconditionné ou l'occasion sont deux listes distinctes, jamais mélangées :
chacune a ses boutiques, son meilleur prix, son historique et son alerte.

Aucun prix n'est inventé, et aucun prix vu il y a plus de six mois n'est affiché. Ceux que
l'app affiche viennent de quatre endroits :

- **Les sites des boutiques**, lus sur l'iPhone : l'app ouvre la recherche de chaque
  boutique, lit ses pages de résultats (trois au plus, tant que le produit n'est pas trouvé)
  et ne garde que l'annonce que les modèles reconnaissent comme le produit demandé (même
  modèle, même capacité, ni accessoire ni reconditionné). Elle lit ensuite la fiche de ce
  produit, qui confirme le prix et dit ce que la liste ne dit pas : reconditionné, rupture
  de stock, livraison, vendeur. Chaque lecture est gardée une demi-heure ; une boutique qui
  refuse d'être lue reste à ouvrir.
- **Le serveur PRIXIO** (`src/prices/`, en Rust, avec le site) lit pour les boutiques qui lui
  répondent ce que l'iPhone n'a pas pu lire :
  - `GET /api/prices?q=…&stores=…&pages=3` : les annonces et leurs prix, sur les premières
    pages de résultats de chaque boutique ;
  - `GET /api/product?url=…` : la fiche d'un produit d'une de ces boutiques (prix, stock,
    livraison, vendeur, code-barres, note).

  Il dit qui il est (`User-Agent: PRIXIO/…`), suit le `robots.txt` de chaque site (une page
  que le site réserve aux humains n'est pas demandée : statut `excluded`), ne lit que sur
  demande d'une recherche, une page à la fois par boutique, deux secondes d'écart, garde
  chaque réponse une demi-heure et laisse tranquille six heures une boutique qui refuse :
  rien n'y contourne un refus, et ce n'est pas un aspirateur de catalogues. En ligne de
  commande :

  ```sh
  cargo run -- prices "iphone 17 pro max 256 go" --pages 3 ldlc leclerc   # --json pour du JSON
  cargo run -- product https://www.ldlc.com/fiche/PB00702830.html
  ```
- **[Open Prices](https://prices.openfoodfacts.org)**, la base ouverte (licence ODbL) des prix
  relevés en magasin par la communauté Open Food Facts : chaque prix porte son magasin, sa
  ville et sa date, les plus récents d'abord.
- **Les prix notés** : sur une fiche produit ouverte dans l'app, le prix que la page déclare
  (schema.org) peut être noté, puis il est relu pour rester à jour.

## Mentions

© 2026 Maxime Nathan Lestage. Tous droits réservés. Les prix, vendeurs et notifications
présentés sur le site sont des illustrations fictives. iPhone, iOS et App Store sont des
marques d'Apple Inc. ; PlayStation est une marque de Sony Interactive Entertainment Inc.
