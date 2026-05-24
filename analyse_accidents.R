# Nettoyage
rm(list = ls()) 
packages <- c("tidyverse", "ggplot2", "gridExtra", "corrplot", "RColorBrewer")

for (pkg in packages) {
  if (!require(pkg, character.only = TRUE)) {
    install.packages(pkg, repos = "http://cran.r-project.org")
    library(pkg, character.only = TRUE)
  }
} 

# on include les fonctions d'aide et la création du dossier de résultats
source("helpers.R") 

data_dir <- "./db/datagouv"

caract <- read.csv(file.path(data_dir, "caract-2024.csv"), sep = ";")
lieux <- read.csv(file.path(data_dir, "lieux-2024.csv"), sep = ";")
usagers <- read.csv(file.path(data_dir, "usagers-2024.csv"), sep = ";")
vehicules <- read.csv(file.path(data_dir, "vehicules-2024.csv"), sep = ";")

cat("Données chargées avec succès\n")
cat("  - Caractéristiques:", nrow(caract), "accidents\n")
cat("  - Lieux:", nrow(lieux), "\n")
cat("  - Usagers:", nrow(usagers), "\n")
cat("  - Véhicules:", nrow(vehicules), "\n")

#LEs summary
cat("\nRésumé des données :\n")
cat("Caractéristiques :\n")
print(summary(caract))
cat("\nLieux :\n")
print(summary(lieux))
cat("\nUsagers :\n")
print(summary(usagers))
cat("\nVéhicules :\n")

# NETTOYAGE ET PRÉPARATION 
# Base: caractéristiques des accidents
accidents <- caract %>%
  mutate(
    mois = as.numeric(mois),
    jour = as.numeric(jour),
    lum = as.numeric(lum),
    col = as.numeric(col),
    agg = as.numeric(agg),
    atm = as.numeric(atm),
    int = as.numeric(int),
    mois_nom = month.abb[mois],
    luminosite_label = case_when(
      lum == 1 ~ "Plein jour",
      lum == 2 ~ "Crépuscule ou aube",
      lum == 3 ~ "Nuit sans éclairage public",
      lum == 4 ~ "Nuit avec éclairage public non allumé",
      lum == 5 ~ "Nuit avec éclairage public allumé",
      TRUE ~ "Inconnu"
    ),
    collision_label = case_when(
      col == -1 ~ "Non renseigné",
      col == 1 ~ "Deux véhicules - frontale",
      col == 2 ~ "Deux véhicules – par l’arrière",
      col == 3 ~ "Deux véhicules – par le coté",
      col == 4 ~ "Trois véhicules et plus – en chaîne",
      col == 5 ~ "Trois véhicules et plus - collisions multiples",
      col == 6 ~ "Autre collision",
      col == 7 ~ "Sans collision",
      TRUE ~ "Inconnu"
    ),
    agglomeration = case_when(
      agg == 1 ~ "Hors agglomération",
      agg == 2 ~ "En agglomération",
      TRUE ~ "Inconnu"
    ),
    atmosphere = case_when(
      atm == 1 ~ "Normal",
      atm == 2 ~ "Pluie légère",
      atm == 3 ~ "Pluie forte",
      atm == 4 ~ "Neige/grêle",
      atm == 5 ~ "Brouillard/fumée",
      atm == 6 ~ "Vent fort/tempête",
      atm == 7 ~ "Temps éblouissant",
      atm == 8 ~ "Temps couvert",
      TRUE ~ "Inconnu"
    ),
    intersection = case_when(
      int == 1 ~ "Hors intersection",
      int == 2 ~ "Intersection en X",
      int == 3 ~ "Intersection en T",
      int == 4 ~ "Intersection en Y",
      int == 5 ~ "Intersection à plus de 4 branches",
      int == 6 ~ "Giratoire",
      int == 7 ~ "Place",
      int == 8 ~ "Passage à niveau",
      int == 9 ~ "Autre intersection",
      TRUE ~ "Inconnu"
    )
  )

# Ajouter la gravité des usagers
usagers_agg <- usagers %>%
  group_by(Num_Acc) %>%
  summarise(
    grav_max = max(as.numeric(grav), na.rm = TRUE),  
    grav_min = min(as.numeric(grav), na.rm = TRUE),
    nb_usagers = n(),
    .groups = 'drop'
  )

accidents <- accidents %>%
  left_join(usagers_agg, by = "Num_Acc", relationship = "many-to-one")

# Ajouter info sur les véhicules
vehicules_agg <- vehicules %>%
  group_by(Num_Acc) %>%
  summarise(
    nb_vehicules = n(),
    .groups = 'drop'
  )

accidents <- accidents %>%
  left_join(vehicules_agg, by = "Num_Acc", relationship = "many-to-one")

# Créer labels gravité
accidents <- accidents %>%
  mutate(
    gravite_label = case_when(
      grav_max == 1 ~ "Indemne",
      grav_max == 2 ~ "Blessé léger",
      grav_max == 3 ~ "Blessé hospitalisé",
      grav_max == 4 ~ "Tué",
      TRUE ~ "Inconnu"
    ),
    nb_usagers = replace_na(nb_usagers, 0),
    nb_vehicules = replace_na(nb_vehicules, 0)
  )

cat("\nDonnées préparées\n")
cat("Total accidents:", nrow(accidents), "\n")

# ============================================================================
base_output_dir <- file.path(output_dir, "base")
if (!dir.exists(base_output_dir)) {
  dir.create(base_output_dir, showWarnings = FALSE, recursive = TRUE)
}
# ============================================================================

# --- V1: Histogramme des luminosités ---
par(mfrow = c(1, 1), mar = c(5, 5, 3, 2))
lum_counts <- table(accidents$luminosite_label)

barplot(lum_counts,
        main = "Distribution des Accidents par Luminosité",
        xlab = "Condition",
        ylab = "Nombre d'accidents",
        col = RColorBrewer::brewer.pal(length(lum_counts), "Spectral"),
        border = "black",
        las = 2)

save_plot(file.path(base_output_dir, "01_histogramme_luminosite_base.png"), { 
  par(mfrow = c(1, 1), mar = c(5, 5, 3, 2))
  barplot(lum_counts,
        main = "Distribution des Accidents par Luminosité",
        xlab = "Condition",
        ylab = "Nombre d'accidents",
        col = RColorBrewer::brewer.pal(length(lum_counts), "Spectral"),
        border = "black",
        las = 2)
 })

# --- V2: Boxplot - Gravité par Mois ---
par(mfrow = c(1, 1), mar = c(5, 5, 3, 2))
accidents$mois <- factor(accidents$mois, levels = 1:12, labels = month.abb)
boxplot(grav_max ~ mois,
        data = accidents,
        main = "Gravité Maximale des Accidents par Mois",
        xlab = "Mois", 
        ylab = "Gravité",
        col = RColorBrewer::brewer.pal(12, "Set3"),
        names = month.abb[1:12])

save_plot(file.path(base_output_dir, "02_boxplot_gravite_mois_base.png"), {
  par(mfrow = c(1, 1), mar = c(5, 5, 3, 2))
boxplot(grav_max ~ mois, data = accidents, main = "Gravité Maximale des Accidents par Mois", xlab = "Mois", ylab = "Gravité", col = RColorBrewer::brewer.pal(12, "Set3"), names = month.abb[1:12])
})

# --- V3: Diagramme barres - Collision ---
par(mfrow = c(1, 1), mar = c(6, 5, 3, 2))
col_counts <- table(accidents$collision_label)
colors_col <- c("#FF6B6B", "#4ECDC4", "#95E1D3", "#F18F01", "#C73E1D", "#6A0572", "#B5EAEA")

barplot(col_counts,
        main = "Répartition par Type d'Accident",
        ylab = "Nombre d'accidents",
        col = colors_col[1:length(col_counts)],
        las = 2)
save_plot(file.path(base_output_dir, "03_barplot_collision_base.png"), {
  par(mfrow = c(1, 1), mar = c(6, 5, 3, 2))
col_counts <- table(accidents$collision_label)
colors_col <- c("#FF6B6B", "#4ECDC4", "#95E1D3")
barplot(col_counts, main = "Répartition par Type d'Accident", ylab = "Nombre d'accidents", col = colors_col[1:length(col_counts)], las = 2)
})

# --- V4: Barplot Atmosphère ---
par(mfrow = c(1, 1), mar = c(7, 5, 3, 2))
atm_counts <- table(accidents$atmosphere)
barplot(atm_counts,
        main = "Accidents par Condition Atmosphérique",
        ylab = "Nombre",
        col = RColorBrewer::brewer.pal(min(7, length(atm_counts)), "Blues"),
        las = 2)
save_plot(file.path(base_output_dir, "04_barplot_atmosphere_base.png"), {
  par(mfrow = c(1, 1), mar = c(7, 5, 3, 2))
atm_counts <- table(accidents$atmosphere)
barplot(atm_counts, main = "Accidents par Condition Atmosphérique", ylab = "Nombre", col = RColorBrewer::brewer.pal(min(7, length(atm_counts)), "Blues"), las = 2)
})

# --- V5: Scatterplot - Mois vs Nb Usagers --- 
par(mfrow = c(1, 1), mar = c(5, 5, 3, 2))
plot(accidents$mois, accidents$nb_usagers,
     main = "Nombre d'Usagers par Mois",
     xlab = "Mois",
     ylab = "Nombre d'usagers",
     col = rgb(46, 134, 171, 150, maxColorValue = 255),
     pch = 16,
     cex = 2)

accidents$mois_num  <- as.numeric(accidents$mois)
table(accidents$mois_num)
table(accidents$nb_usagers)

abline(lm(nb_usagers ~ mois_num, data = accidents), col = "red", lwd = 2)

save_plot(file.path(base_output_dir, "05_scatterplot_mois_usagers_base.png"), {
  par(mfrow = c(1, 1), mar = c(5, 5, 3, 2))
plot(accidents$mois, accidents$nb_usagers, main = "Nombre d'Usagers par Mois", xlab = "Mois", ylab = "Nombre d'usagers", col = rgb(46, 134, 171, 150, maxColorValue = 255), pch = 16, cex = 2)
abline(lm(nb_usagers ~ mois_num, data = accidents), col = "red", lwd = 2)
})

# VISUALISATIONS - GGPLOT2
# --- V6: Scatterplot - Mois vs Gravité ---
p6 <- ggplot(accidents, aes(x = mois, y = grav_max, color = agglomeration)) + 
geom_jitter(alpha = 0.6, size = 3, width = 0.3, height = 0.1) + 
scale_color_manual(values = c("#FF6B6B", "#4ECDC4")) + 
labs(title = "Gravité des Accidents par Mois et Localisation", x = "Mois", y = "Gravité Maximale", color = "Localisation") + 
theme_minimal() +
theme(axis.text.x = element_text(angle = 45, hjust = 1))

p6

ggsave(file.path(base_output_dir, "06_scatterplot_ggplot.png"), p6, width = 10, height = 6, dpi = 100)

# --- V7: Histogramme - Gravité ---
gravite_counts <- accidents %>%
  group_by(gravite_label) %>%
  summarise(count = n(), .groups = 'drop')

p7 <- ggplot(gravite_counts, aes(x = reorder(gravite_label, count), y = count, fill = gravite_label)) +
  geom_bar(stat = "identity") +
  scale_fill_brewer(palette = "Set2") +
  labs(title = "Distribution des Niveaux de Gravité",
       x = "Gravité",
       y = "Nombre d'accidents",
       fill = "Gravité") +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
p7
ggsave(file.path(base_output_dir, "07_histogram_gravites_ggplot.png"), p7, width = 9, height = 6, dpi = 100)

# --- V8: Heatmap - Mois × Luminosité ---
heatmap_data <- accidents %>%
  filter(!is.na(mois) & !is.na(luminosite_label)) %>%
  group_by(mois, luminosite_label) %>%
  summarise(count = n(), .groups = 'drop')

p8 <- ggplot(heatmap_data,
             aes(x = mois,
                 y = luminosite_label,
                 fill = count)) +

  geom_tile(color = "white",
            linewidth = 1) +

  scale_fill_gradient(low = "#FFFFCC",
                      high = "#800026") +

  scale_x_discrete(drop = FALSE) +

  labs(title = "Accidents par Mois et Luminosité",
       x = "Mois",
       y = "Condition",
       fill = "Nombre") +

  theme_minimal() +

  theme(axis.text.x = element_text(angle = 45,
                                   hjust = 1))

p8
ggsave(file.path(base_output_dir, "08_heatmap_ggplot.png"), p8, width = 10, height = 6, dpi = 100)

# --- V9: Boxplot - Gravité par Luminosité ---
p9 <- ggplot(accidents, aes(x = luminosite_label, y = grav_max, fill = luminosite_label)) +
  geom_boxplot(alpha = 0.7) +
  scale_fill_brewer(palette = "Pastel1") +
  labs(title = "Gravité selon la Condition de Luminosité",
       x = "Luminosité",
       y = "Gravité",
       fill = "Luminosité") +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
p9
ggsave(file.path(base_output_dir, "09_boxplot_ggplot.png"), p9, width = 9, height = 6, dpi = 100)

# --- V10: Facet Wrap - Collision par Agglomération ---
p10 <- ggplot(accidents, aes(x = luminosite_label, fill = collision_label)) + 
geom_bar(position = "fill") +
  facet_wrap(~ agglomeration) +
  scale_fill_manual(values = c("#FF6B6B", "#4ECDC4", "#95E1D3", "#F18F01", 
                                "#C73E1D", "#6A0572", "#B5EAEA", "#A8E6CF")) +
  labs(title = "Type d'Accident par Luminosité et Agglomération",
       x = "Luminosité",
       y = "Proportion",
       fill = "Type") +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
p10

ggsave(file.path(base_output_dir, "10_facet_wrap_ggplot.png"), p10, width = 11, height = 5, dpi = 100)

# --- V11: Density - Nombre d'usagers ---
accidents_users <- accidents %>%
  filter(nb_usagers > 0)


p11 <- ggplot(accidents_users, aes(x = nb_usagers, fill = collision_label)) +
  geom_density(alpha = 0.5) +
  scale_fill_manual(values = c("#FF6B6B", "#4ECDC4", "#95E1D3", "#F18F01", 
                                "#C73E1D", "#6A0572", "#B5EAEA", "#A8E6CF")) +
  labs(title = "Distribution du Nombre d'Usagers par Accident",
       x = "Nombre d'usagers",
       y = "Densité",
       fill = "Type") +
  theme_minimal()

p11
ggsave(file.path(base_output_dir, "11_density_ggplot.png"), p11, width = 10, height = 6, dpi = 100)

# --- V12: Line plot - Accidents par Mois ---
monthly_stats <- accidents %>%
  group_by(mois_nom) %>%
  summarise(
    total = n(),
    .groups = 'drop'
  )

p12 <- ggplot(monthly_stats, aes(x = reorder(mois_nom, match(mois_nom, month.abb)), y = total)) +
  geom_line(color = "#2E86AB", size = 1, group = 1) +
  geom_point(color = "#A23B72", size = 3) +
  geom_ribbon(aes(ymin = 0, ymax = total, group = 1), fill = "#A23B72", alpha = 0.2) +
  labs(title = "Nombre d'Accidents par Mois",
       x = "Mois",
       y = "Nombre") +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
p12
ggsave(file.path(base_output_dir, "12_line_plot_ggplot.png"), p12, width = 9, height = 6, dpi = 100)
cat("V12: Line plot ggplot2\n")


# ARRANGEMENT MULTIPLE (gridExtra)

p_agg1 <- ggplot(accidents, aes(x = gravite_label)) + 
  geom_bar(fill = "#2E86AB") +
  theme_minimal() +
  labs(title = "Gravité", x = "", y = "Nombre") +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

p_agg2 <- ggplot(accidents, aes(x = luminosite_label)) + 
  geom_bar(fill = "#A23B72") +
  theme_minimal() +
  labs(title = "Luminosité", x = "", y = "Nombre") +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

p_agg3 <- ggplot(accidents, aes(x = collision_label)) + 
  geom_bar(fill = "#F18F01") +
  theme_minimal() +
  labs(title = "Type d'Accident", x = "", y = "Nombre") +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

p_agg4 <- ggplot(accidents, aes(x = agglomeration)) + 
  geom_bar(fill = "#C73E1D") +
  theme_minimal() +
  labs(title = "Localisation", x = "", y = "Nombre") +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

# Arrangement 2×2
p_combined <- grid.arrange(p_agg1, p_agg2, p_agg3, p_agg4, ncol = 2)
ggsave(file.path(base_output_dir, "13_grid_arrange.png"), p_combined, width = 12, height = 8, dpi = 100)
cat("V13: Grid Arrange (gridExtra)\n")

# STATISTIQUES DESCRIPTIVES
stats_table <- data.frame(
  Metrique = c(
    "Nombre d'accidents",
    "Nombre d'usagers",
    "Nombre de véhicules",
    "Gravité moyenne",
    "Usagers par accident",
    "Véhicules par accident",
    "% Hors agglomération",
    "% Accidents de nuit"
  ),
  Valeur = c(
    nrow(accidents),
    sum(accidents$nb_usagers, na.rm = TRUE),
    sum(accidents$nb_vehicules, na.rm = TRUE),
    round(mean(accidents$grav_max, na.rm = TRUE), 2),
    round(mean(accidents$nb_usagers, na.rm = TRUE), 2),
    round(mean(accidents$nb_vehicules, na.rm = TRUE), 2),
    paste0(round(sum(accidents$agglomeration == "Hors agglomération") / nrow(accidents) * 100, 1), "%"),
    paste0(round(sum(accidents$lum %in% c(3, 4)) / nrow(accidents) * 100, 1), "%")
  )
)

write.csv(stats_table, file.path(base_output_dir, "statistiques_descriptives.csv"), row.names = FALSE)
cat("Statistiques descriptives créées\n")

# RÉSUMÉ FINAL
cat("\n")
cat("════════════════════════════════════════════════════════════════\n")
cat("ANALYSE COMPLÈTE TERMINÉE !\n")
cat("════════════════════════════════════════════════════════════════\n\n")

cat("📊 VISUALISATIONS CRÉÉES (13 fichiers) :\n")
cat("  1. Histogramme luminosité (Base R)\n")
cat("  2. Boxplot par mois (Base R)\n")
cat("  3. Barplot collision (Base R)\n")
cat("  4. Barplot atmosphère (Base R)\n")
cat("  5. Scatterplot base (Base R)\n")
cat("  6. Scatterplot ggplot2\n")
cat("  7. Histogramme gravité (ggplot2)\n")
cat("  8. Heatmap mois × luminosité (ggplot2)\n")
cat("  9. Boxplot ggplot2\n")
cat("  10. Facet Wrap (ggplot2)\n")
cat("  11. Density plot (ggplot2)\n")
cat("  12. Line plot (ggplot2)\n")
cat("  13. Grid Arrange 2×2 (gridExtra)\n\n")

cat("📁 FICHIERS SORTIE :\n")
cat("  Dossier:", output_dir, "\n\n")

cat("📈 TECHNIQUES UTILISÉES :\n")
cat("  Base R: hist, boxplot, barplot, plot, abline\n")
cat("  ggplot2: geom_*, scale_*, facet_wrap, theme_*\n")
cat("  Palettes: RColorBrewer\n")
cat("  Arrangement: gridExtra::grid.arrange()\n\n")

files_created <- list.files(output_dir, full.names = FALSE)
cat("Fichiers créés:\n")
for (f in sort(files_created)) {
  file_size <- file.info(file.path(output_dir, f))$size
  cat("  ✓", f, paste0("(", round(file_size/1024, 1), " KB)\n"))
}

cat("\nConsultez 'rapport_analyse.Rmd' pour le rapport complet!\n")
cat("════════════════════════════════════════════════════════════════\n")
