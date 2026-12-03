# Solution BI : analyse des ventes d'un café

Projet réalisé par **Jawher Ben Dhieb** et **Ayoub Zarai**.

Conception et réalisation d'une solution Business Intelligence : nettoyage des données, data warehouse PostgreSQL et dashboard interactif Power BI pour analyser les ventes d'un café.

## Objectifs

- Nettoyer le fichier brut `cafe_sales_dirty.csv` (10 000 lignes).
- Construire un pipeline en 3 couches : **Raw → Cleaned → Business**.
- Modéliser un schéma en étoile (1 table de faits, 4 dimensions).
- Visualiser les KPIs et l'analyse des ventes dans un dashboard Power BI.
- Formuler des recommandations métier.

## Architecture

```
cafe_sales_dirty.csv → PostgreSQL (raw → cleaned → business) → Power BI
```

| Couche | Contenu |
|---|---|
| raw | Copie fidèle du CSV, toutes les colonnes en texte |
| cleaned | Données typées, valeurs manquantes reconstituées ou marquées "Non renseigné" |
| business | `fact_sales`, `dim_date`, `dim_item`, `dim_location`, `dim_payment` |

## Contenu du dépôt

| Fichier | Rôle |
|---|---|
| `projet_bi_cafe.sql` | Script SQL complet : schémas, nettoyage, modèle en étoile |
| `cafe_sales_dirty (2).csv` | Dataset brut (10 000 lignes) |
| `cafe_bi_dashboard.pbix` | Dashboard Power BI (3 pages) |
| `Solution BI – Analyse des ventes d'un café (1).pdf` | Présentation du projet |
| `Capture d'écran ... .png` | Captures : pgAdmin, modèle Power BI, pages du dashboard |
| `README.md` | Ce fichier |

## Prérequis

- PostgreSQL 18 et pgAdmin 4
- Power BI Desktop

## Installation et exécution

1. **Créer la base** : dans pgAdmin, créer une base nommée `cafe_bi`.
2. **Créer les schémas et la table raw** : ouvrir l'outil *Query Tool* et exécuter la section 1 de `projet_bi_cafe.sql`.
3. **Importer le CSV** : clic droit sur `raw.cafe_sales`, puis *Import/Export Data*, choisir le fichier CSV, format CSV, en-tête activé.
4. **Nettoyer et modéliser** : exécuter les sections 2 et 3 de `projet_bi_cafe.sql`.
5. **Vérifier** : la dernière requête doit afficher `fact_sales` = 9 974 lignes, `dim_date` = 365, `dim_item` = 9, `dim_payment` = 4, `dim_location` = 3.
6. **Ouvrir le dashboard** : ouvrir `cafe_bi_dashboard.pbix` dans Power BI Desktop. Si besoin, *Transformer les données → Paramètres de la source de données* : serveur `localhost:5432`, base `cafe_bi`, mode *Importer*, utilisateur `postgres`. Désactiver "Utiliser une connexion chiffrée" si une erreur SSL apparaît, puis *Actualiser*.

## Nettoyage appliqué

- Suppression des espaces, "ERROR", "UNKNOWN" et valeurs vides remplacés par NULL.
- Conversion des types (entier, numérique, date).
- Reconstitution des valeurs manquantes : prix depuis le menu, quantité et total par calcul.
- "Non renseigné" pour l'article, le paiement et le lieu manquants.
- Suppression de 26 lignes impossibles à reconstituer (10 000 → 9 974).
- Contrôle des doublons : aucun doublon sur `transaction_id`.

## Résultats clés

| Indicateur | Valeur |
|---|---|
| Chiffre d'affaires | 89 042 |
| Transactions | 9 974 |
| Panier moyen | 8,93 |
| Quantité vendue | environ 30 000 |
| Transactions sans date | 460 |

- Produits les plus vendus : Salad, Sandwich, Smoothie. Le plus faible : Cookie.
- Modes de paiement et lieux de vente équilibrés, ventes stables dans le temps.

## Recommandations

1. Mettre en avant Salad, Sandwich et Smoothie.
2. Relancer Cookie et Coffee avec un menu combiné.
3. Rendre obligatoires le paiement et le lieu en caisse.
4. Tester des campagnes saisonnières.
