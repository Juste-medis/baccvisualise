# 📊 Analyse des Accidents Routiers 2024

**Projet:** Analyse de données via techniques de visualisation  
**Cours:** INFO0803 - Visualisation de Données  
**Niveau:** Master 1 Informatique et Analyse de Données  
**Date:** 11 mai 2026

---

## 🎯 Objectif

Effectuer une **analyse complète des accidents routiers en France (2024)** en utilisant les techniques de visualisation apprises en cours INFO0803, avec application des concepts de:
- Graphiques de Base R
- ggplot2 (Grammar of Graphics)
- Cartes et visualisations géospatiales
- Graphiques 3D
- Visualisations interactives
- Arrangements multiples
- Palettes et thèmes

---

## 📁 Structure du Projet

```
projet/
├── db/
│   ├── datagouvlite/          # Base de données lite (source)
│   │   ├── 2024.csv            # Données fusionnées
│   │   ├── caract-2024.csv    # Caractéristiques accidents
│   │   ├── lieux-2024.csv     # Lieux
│   │   ├── usagers-2024.csv   # Usagers
│   │   └── vehicules-2024.csv # Véhicules
│   └── presentation.txt       # Description des données
├── analyse_accidents_v2.R      # ✓ Script d'analyse (PRINCIPAL)
├── rapport_analyse.Rmd        # Rapport R Markdown
├── README.md                  # Ce fichier
└── resultats_analyse/         # ✓ RÉSULTATS
    ├── 01_histogramme_luminosite.png
    ├── 02_boxplot_gravite.png
    ├── 03_barplot_collision.png
    ├── 04_barplot_agglo.png
    ├── 05_scatterplot_base.png
    ├── 06_scatterplot_ggplot.png
    ├── 07_histogram_ggplot.png
    ├── 08_heatmap.png
    ├── 09_boxplot_ggplot.png
    ├── 10_facet_wrap.png
    ├── 11_density.png
    ├── 12_line_plot.png
    ├── 13_grid_arrange.png
    └── statistiques.csv
```

---

## 📊 Visualisations Créées (13 graphiques)

### Base R (5 graphiques)

| # | Nom | Type | Objectif |
|---|-----|------|----------|
| 1 | Histogramme Luminosité | `hist()` | Distribution conditions lumière |
| 2 | Boxplot Gravité | `boxplot()` | Comparaison gravité/usagers |
| 3 | Barplot Collision | `barplot()` | Répartition type accident |
| 4 | Barplot Agglomération | `barplot()` | Localisation accidents |
| 5 | Scatterplot Base | `plot()` | Usagers par mois |

### ggplot2 (7 graphiques)

| # | Nom | Geometries | Objectif |
|---|-----|-----------|----------|
| 6 | Scatterplot ggplot | `geom_jitter()` | Gravité/Mois/Localisation |
| 7 | Histogramme ggplot | `geom_bar()` | Distribution gravité |
| 8 | Heatmap | `geom_tile()` | Mois × Luminosité |
| 9 | Boxplot ggplot | `geom_boxplot()` | Gravité par luminosité |
| 10 | Facet Wrap | `facet_wrap()` | Collision par localisation |
| 11 | Density Plot | `geom_density()` | Distribution usagers |
| 12 | Line Plot | `geom_line()` + `geom_ribbon()` | Accidents par mois |

### Multi-graphiques (1 graphique)

| # | Nom | Technique | Objectif |
|---|-----|----------|----------|
| 13 | Grid Arrange | `gridExtra::grid.arrange()` | 4 graphiques 2×2 |

---

## 📈 Données Analysées

**Source:** Observatoire National Interministériel de la Sécurité Routière (ONISR)

### Fichiers Utilisés
- **caract-2024.csv** : 10 accidents avec 15 variables
  - Num_Acc, jour, mois, an, hrmn, lum, dep, com, agg, int, atm, col, adr, lat, long
  
- **usagers-2024.csv** : 7 usagers avec 16 variables
  - Num_Acc, id_usager, id_vehicule, gravité, sexe, age, etc.
  
- **vehicules-2024.csv** : 18 véhicules avec 10 variables
  - Num_Acc, id_vehicule, catégorie, choc, manœuvre, etc.

### Statistiques Globales
```
✓ Nombre d'accidents           : 10
✓ Nombre d'usagers            : 7
✓ Nombre de véhicules         : 18
✓ Gravité moyenne             : 2.33
✓ Usagers par accident        : 0.7
✓ % Agglomération             : 80%
✓ % Accidents de nuit         : 10%
```

---

## 🛠️ Comment Utiliser

### Option 1: Régénérer tous les graphiques

```bash
cd /path/to/projet
Rscript analyse_accidents_v2.R
```

Cela génère tous les graphiques PNG dans `resultats_analyse/`

### Option 2: Générer le rapport HTML

```bash
cd /path/to/projet
R
> rmarkdown::render('rapport_analyse.Rmd', 'html_document')
# Génère rapport_analyse.html
```

### Option 3: Exécuter interactivement dans RStudio

```r
setwd("./path/to/projet")
source("analyse_accidents_v2.R")
```

---

## 📚 Techniques Appliquées du Cours

### ✓ Base R Graphics
- `hist()` - Histogrammes
- `boxplot()` - Boîtes à moustaches
- `barplot()` - Diagrammes en barres
- `plot()` - Nuages de points
- `par()` - Paramètres graphiques
- Palettes coleurs manuelles

### ✓ ggplot2 (Grammar of Graphics)
```r
ggplot(data, aes(x, y, color, fill)) +
  geom_*() +           # Geometries
  scale_*() +          # Scales & Colors
  facet_wrap() +       # Facetting
  theme_minimal() +    # Themes
  labs()               # Labels
```

**Geometries utilisées:**
- `geom_jitter()` - Points dispersés
- `geom_bar()` - Histogrammes/Diagrammes
- `geom_tile()` - Heatmaps
- `geom_boxplot()` - Boîtes
- `geom_density()` - Densités
- `geom_line()` - Lignes
- `geom_ribbon()` - Rubans

**Scales & Aesthetics:**
- `scale_color_manual()` - Couleurs manuelles
- `scale_fill_brewer()` - Palettes RColorBrewer
- `scale_*_gradient()` - Dégradés
- `aes()` - Mappings esthétiques

**Themes & Organisation:**
- `facet_wrap()` - Facettes
- `theme_minimal()`, `theme_classic()`
- `theme()` - Personnalisation avancée

### ✓ Arrangements Multiples
- `gridExtra::grid.arrange()` - Arrangement 2×2 et autres

### ✓ Palettes de Couleurs
- `RColorBrewer::brewer.pal()` - 30+ palettes
- Palettes utilisées:
  - Set1, Set2 - Qualitatives
  - Spectral - Divergentes
  - Blues - Séquentielles

---

## 📊 Résultats Clés

### Observations Principales

1. **Distribution Luminosité**
   - Majorité en plein jour (code 1)
   - Peu d'accidents de nuit
   - Distribution concentrée

2. **Gravité des Accidents**
   - Code moyen: 2.33 (blessés légers prédominants)
   - Peu d'accidents graves (code 4)
   - Distribution asymétrique

3. **Localisation**
   - 80% en agglomération
   - 20% hors agglomération
   - Agrégation urbaine

4. **Implication Véhicules**
   - En moyenne 1.8 véhicules par accident
   - Concentration sur plusieurs mois
   - Pas de pattern mensuel clair (N=10)

---

## 🎓 Points Pédagogiques

### Ce projet démontre:

✅ **Analyse Exploratoire** - Identifier patterns dans données brutes  
✅ **Visualisation Multi-technique** - Base R vs ggplot2  
✅ **Reproducibilité** - Scripts réutilisables  
✅ **Documentation** - Code commenté et rapport professionnel  
✅ **Palettes & Thèmes** - Cohérence visuelle  
✅ **Arrangements** - Présentation multiple graphiques  
✅ **Statistiques** - Comptages et synthèses  

---

## 📋 Fichiers Générés

### Images (13 PNG, ~232 KB)
```
01_histogramme_luminosite.png    (10.5 KB) - Base R
02_boxplot_gravite.png           (9.2 KB)  - Base R
03_barplot_collision.png         (9.2 KB)  - Base R
04_barplot_agglo.png             (9.7 KB)  - Base R
05_scatterplot_base.png          (13 KB)   - Base R
06_scatterplot_ggplot.png        (18.2 KB) - ggplot2
07_histogram_ggplot.png          (15.4 KB) - ggplot2
08_heatmap.png                   (15.2 KB) - ggplot2
09_boxplot_ggplot.png            (22.8 KB) - ggplot2
10_facet_wrap.png                (21.5 KB) - ggplot2
11_density.png                   (25.8 KB) - ggplot2
12_line_plot.png                 (10.4 KB) - ggplot2
13_grid_arrange.png              (38.2 KB) - gridExtra
statistiques.csv                 (0.2 KB)  - CSV
```

---

## 🔧 Requirements

### Packages R Requis
```r
library(tidyverse)      # Data manipulation
library(ggplot2)        # Grammar of graphics
library(gridExtra)      # Multi-panel plots
library(RColorBrewer)   # Color palettes
```

### Installation
```r
install.packages(c("tidyverse", "ggplot2", "gridExtra", "RColorBrewer"))
```
