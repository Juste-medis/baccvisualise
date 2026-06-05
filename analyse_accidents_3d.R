rm(list = ls())

# Packages
library(tidyverse)
library(lattice)
library(rgl)
source("helpers.R")

data_dir <- "./db/datagouv"
caract <- read.csv(file.path(data_dir, "caract-2024.csv"), sep = ";")
usagers <- read.csv(file.path(data_dir, "usagers-2024.csv"), sep = ";")
vehicules <- read.csv(file.path(data_dir, "vehicules-2024.csv"), sep = ";")

# Préparation
accidents <- caract %>%
    mutate(
        mois = as.numeric(mois),
        lum = as.numeric(lum),
        col = as.numeric(col),
        agg = as.numeric(agg)
    )

# Ajouter données usagers
usagers_agg <- usagers %>%
    group_by(Num_Acc) %>%
    summarise(
        grav_max = max(as.numeric(grav), na.rm = TRUE),
        nb_usagers = n(),
        .groups = "drop"
    )

accidents <- accidents %>%
    left_join(usagers_agg, by = "Num_Acc", relationship = "many-to-one") %>%
    mutate(
        nb_usagers = replace_na(nb_usagers, 0),
        gravite = replace_na(grav_max, 1)
    )

# Dossier sortie
output_dir <- "./resultats_analyse/visualisations_3d"
if (!dir.exists(output_dir)) dir.create(output_dir)

# SURFACE 3D AVEC PERSP() - Mois × Luminosité × Nombre Usagers

# Axes: Mois, Luminosité ; Valeur Z: Nombre usagers moyen
mois_range <- 1:12
lum_range <- 1:4

# Créer une grille
surface_data <- expand.grid(mois = mois_range, lum = lum_range)

# Calculer nombre d'usagers moyen pour chaque combinaison
for (i in 1:nrow(surface_data)) {
    m <- surface_data$mois[i]
    l <- surface_data$lum[i]

    subset_data <- accidents[accidents$mois == m & accidents$lum == l, ]

    if (nrow(subset_data) > 0) {
        surface_data$usagers[i] <- mean(subset_data$nb_usagers, na.rm = TRUE)
    } else {
        surface_data$usagers[i] <- 0
    }
}

# Créer matrice Z pour persp
Z_matrix <- matrix(surface_data$usagers, nrow = 12, ncol = 4)

# --- V14: Persp() - Surface 3D ---
par(mar = c(4, 4, 4, 4))
persp(mois_range, lum_range, Z_matrix,
    main = "Surface 3D: Usagers par Mois et Luminosité",
    xlab = "Mois",
    ylab = "Condition Lumière",
    zlab = "Nb Usagers Moyen",
    theta = 30,
    phi = 20,
    col = "steelblue",
    shade = 0.5,
    border = "darkblue",
    ticktype = "detailed"
)

save_plot(file.path(output_dir, "14_persp_3d_surface.png"), {
    persp(mois_range, lum_range, Z_matrix, main = "Surface 3D: Usagers par Mois et Luminosité", xlab = "Mois", ylab = "Condition Lumière", zlab = "Nb Usagers Moyen", theta = 30, phi = 20, col = "steelblue", shade = 0.5, border = "darkblue", ticktype = "detailed")
})

# --- V15: Contour() - Courbes de niveau ---
par(mar = c(5, 5, 4, 4))
image(mois_range, lum_range, Z_matrix,
    axes = FALSE,
    xlab = "",
    ylab = "",
    col = RColorBrewer::brewer.pal(9, "Blues")
)
box()
axis(1, at = mois_range)
axis(2, at = lum_range)
contour(mois_range, lum_range, Z_matrix,
    main = "Courbes de Niveau: Usagers par Mois et Luminosité",
    xlab = "Mois",
    ylab = "Condition Lumière",
    levels = pretty(range(Z_matrix, na.rm = TRUE), n = 5),
    col = RColorBrewer::brewer.pal(5, "Blues"),
    lwd = 2
)
# Ajouter points
for (i in 1:nrow(accidents)) {
    points(accidents$mois[i], accidents$lum[i],
        col = rgb(1, 0, 0, 0.3), pch = 16, cex = 1
    )
}
legend("topright",
    legend = c("Points accidents", "Courbes niveau"),
    col = c("red", "blue"), pch = c(16, NA), lty = c(NA, 1), lwd = c(NA, 2)
)

save_plot(file.path(output_dir, "15_contour_3d_levels.png"), {})


# ============================================================================
# 3. IMAGE PLOT - Représentation en Image/Couleurs
# ============================================================================

# --- V16: Image() - Heatmap style 3D ---
png(file.path(output_dir, "16_image_3d_heatmap.png"), w = 900, h = 700)
par(mar = c(5, 5, 4, 5))
image(mois_range, lum_range, Z_matrix,
    main = "Image 3D: Usagers par Mois et Luminosité",
    xlab = "Mois",
    ylab = "Condition Lumière",
    col = RColorBrewer::brewer.pal(9, "RdYlGn"),
    breaks = seq(0, max(Z_matrix), length.out = 10)
)
dev.off()
cat("✓ V16: Image() - Heatmap 3D\n")

# ============================================================================
# 4. CLOUD PLOT (lattice) - Nuage 3D de Points
# ============================================================================

# --- V17: Cloud() - Nuage 3D lattice ---
png(file.path(output_dir, "17_cloud_3d_scatter.png"), w = 900, h = 700)

# Créer données aggrégées pour nuage 3D
cloud_data <- accidents %>%
    group_by(mois, lum) %>%
    summarise(
        count = n(),
        avg_gravite = mean(gravite, na.rm = TRUE),
        avg_usagers = mean(nb_usagers, na.rm = TRUE),
        .groups = "drop"
    ) %>%
    filter(count > 0)

# Plot
p <- cloud(count ~ mois + lum,
    data = cloud_data,
    main = "Nuage 3D: Accidents par Mois et Luminosité",
    xlab = "Mois",
    ylab = "Condition Lumière",
    zlab = "Nombre Accidents",
    col = ifelse(cloud_data$count > 1, "steelblue", "lightblue"),
    pch = 16,
    cex = 2,
    perspective = TRUE,
    screen = list(z = 30, x = -60)
)

# Print and save
p
dev.off()
cat("✓ V17: Cloud() - Nuage 3D\n")

# ============================================================================
# 5. CLOUD PLOT COLORÉ - Gravité codée en couleur
# ============================================================================
# On crée une variable de groupe pour la gravité
cloud_data$gravite_grp <- factor(round(cloud_data$avg_gravite, 1))

# On définit une palette de couleurs en fonction du nombre de groupes
my_colors <- colorRampPalette(c("green", "yellow", "orange", "red"))(length(levels(cloud_data$gravite_grp)))

p2 <- cloud(count ~ mois + lum,
    data = cloud_data,
    groups = gravite_grp, # Remplace le "|" pour tout mettre dans le même graphique
    main = "Nuage 3D : Accidents colorés par Gravité Moyenne",
    xlab = "Mois",
    ylab = "Lumière",
    zlab = "Accidents",
    pch = 16,
    cex = 1.5,
    col = my_colors,
    perspective = TRUE,
    screen = list(z = 40, x = -60),
    auto.key = list(title = "Gravité Moy.", space = "right", cex.title = 1) # Ajout de la légende
)

print(p2)

# Version interactive
library(plotly)

p_interactive <- plot_ly(
    data = cloud_data,
    x = ~mois,
    y = ~lum,
    z = ~count,
    color = ~avg_gravite,
    colors = colorRamp(c("green", "yellow", "red")), # Dégradé de couleurs
    type = "scatter3d",
    mode = "markers",
    marker = list(size = 6, opacity = 0.8),
    hoverinfo = "text",
    text = ~ paste(
        "Mois:", mois,
        "<br>Lumière:", lum,
        "<br>Accidents:", count,
        "<br>Gravité Moy.:", round(avg_gravite, 2)
    )
) %>%
    layout(
        title = "Nuage 3D Interactif : Accidents et Gravité",
        scene = list(
            xaxis = list(title = "Mois"),
            yaxis = list(title = "Condition Lumière"),
            zaxis = list(title = "Nombre Accidents")
        )
    )

p_interactive

print(p2)
dev.off()
cat("✓ V18: Cloud() avec couleurs\n")

# ============================================================================
# 6. SCATTER 3D AVEC GGPLOT (PSEUDO-3D)
# ============================================================================

library(ggplot2)

# --- V19: Pseudo-3D avec ggplot2 ---
p19 <- ggplot(accidents, aes(
    x = mois, y = lum, size = nb_usagers,
    color = gravite
)) +
    geom_point(alpha = 0.6) +
    scale_color_gradient(low = "green", high = "red") +
    scale_size_continuous(range = c(2, 8)) +
    labs(
        title = "Pseudo-3D: Mois × Luminosité (taille=usagers, couleur=gravité)",
        x = "Mois",
        y = "Luminosité",
        size = "Nb Usagers",
        color = "Gravité"
    ) +
    theme_minimal() +
    theme(panel.grid.major = element_line(color = "gray90"))
p19
ggsave(file.path(output_dir, "19_pseudo3d_ggplot.png"), p19, w = 10, h = 7, dpi = 100)
cat("✓ V19: Pseudo-3D ggplot2\n")

# ============================================================================
# 7. PERSP() AVEC GRADIENT COULEUR
# ============================================================================

# --- V20: Persp avec gradient de couleur ---
png(file.path(output_dir, "20_persp_3d_colored.png"), w = 900, h = 700)
par(mar = c(4, 4, 4, 4))

# Créer palette de couleurs basée sur Z
nlevels <- 20
palette <- colorRampPalette(c("blue", "cyan", "green", "yellow", "red"))(nlevels)
zfacet <- Z_matrix[-12, -4] + Z_matrix[-1, -4] +
    Z_matrix[-12, -3] + Z_matrix[-1, -3]
zfacet <- zfacet / 4
facetcol <- palette[cut(zfacet, nlevels)]

persp(mois_range, lum_range, Z_matrix,
    main = "Surface 3D Colorée: Usagers par Mois et Luminosité",
    xlab = "Mois",
    ylab = "Condition Lumière",
    zlab = "Nb Usagers",
    theta = 40,
    phi = 25,
    col = facetcol,
    shade = 0.4,
    border = NA,
    ticktype = "detailed"
)
dev.off()
cat("✓ V20: Persp() - Gradient couleur\n")

# ============================================================================
# 8. WIREFRAME PLOT (lattice)
# ============================================================================

# --- V21: Wireframe - Grille 3D ---
png(file.path(output_dir, "21_wireframe_3d.png"), w = 900, h = 700)

# Créer données pour wireframe
wire_data <- expand.grid(mois = mois_range, lum = lum_range, usagers = 0)
wire_data$usagers <- as.vector(Z_matrix)

p3 <- wireframe(usagers ~ mois + lum,
    data = wire_data,
    main = "Wireframe 3D: Surface Usagers",
    xlab = "Mois",
    ylab = "Luminosité",
    zlab = "Usagers Moyens",
    drape = FALSE,
    col = "steelblue",
    shade = TRUE,
    screen = list(z = 30, x = -60)
)

print(p3)
dev.off()
cat("✓ V21: Wireframe 3D\n")

# ============================================================================
# 9. DRAPE PLOT (lattice) - Surface colorée
# ============================================================================

# --- V22: Drape - Surface colorée ---
png(file.path(output_dir, "22_drape_3d_surface.png"), w = 900, h = 700)

p4 <- wireframe(usagers ~ mois + lum,
    data = wire_data,
    main = "Drape 3D: Surface Accidents colorée",
    xlab = "Mois",
    ylab = "Luminosité",
    zlab = "Usagers",
    drape = TRUE,
    col.regions = colorRampPalette(c("blue", "yellow", "red"))(100),
    shade = FALSE,
    screen = list(z = 30, x = -60)
)

print(p4)
dev.off()
cat("✓ V22: Drape 3D colorée\n")

# ============================================================================
# OPTIONAL: VISUALISATIONS INTERACTIVES AVEC RGL
# Décommentez pour utiliser (nécessite rgl)
# ============================================================================

# --- V23: plot3d() - Nuage 3D interactif ---
open3d()

# Créer dataset pour 3D
mois_vals <- accidents$mois
lum_vals <- accidents$lum
usagers_vals <- accidents$nb_usagers

plot3d(mois_vals, lum_vals, usagers_vals,
    col = "steelblue",
    size = 5,
    main = "Nuage 3D Interactif - Accidents",
    xlab = "Mois",
    ylab = "Luminosité",
    zlab = "Usagers"
)

# Sauvegarder
rgl.snapshot(file.path(output_dir, "23_plot3d_interactive.png"))
close3d()

cat("✓ (RGL interactif optionnel - décommentez si nécessaire)\n")

# ============================================================================
# STATISTIQUES 3D
# ============================================================================

stats_3d <- data.frame(
    Visualisation = c(
        "Persp Surface",
        "Contour Levels",
        "Image Heatmap",
        "Cloud Scatter",
        "Cloud Colored",
        "Pseudo-3D",
        "Persp Colored",
        "Wireframe",
        "Drape Colored"
    ),
    Technique = c(
        "persp()",
        "contour()",
        "image()",
        "cloud()",
        "cloud()",
        "ggplot2",
        "persp()",
        "wireframe()",
        "wireframe()"
    ),
    Package = c(
        "Base R",
        "Base R",
        "Base R",
        "lattice",
        "lattice",
        "ggplot2",
        "Base R",
        "lattice",
        "lattice"
    ),
    Fichier = c(
        "14_persp_3d_surface.png",
        "15_contour_3d_levels.png",
        "16_image_3d_heatmap.png",
        "17_cloud_3d_scatter.png",
        "18_cloud_3d_color.png",
        "19_pseudo3d_ggplot.png",
        "20_persp_3d_colored.png",
        "21_wireframe_3d.png",
        "22_drape_3d_surface.png"
    )
)

write.csv(stats_3d, file.path(output_dir, "stats_3d.csv"), row.names = FALSE)
cat("Statistiques 3D créées\n")
