rm(list = ls())
packages <- c("tidyverse", "plotly")

for (pkg in packages) {
  if (!require(pkg, character.only = TRUE)) {
    install.packages(pkg, repos = "http://cran.r-project.org")
    library(pkg, character.only = TRUE)
  }
}

source("helpers.R")

data_dir <- "./db/datagouv"
caract <- read.csv(file.path(data_dir, "caract-2024.csv"), sep = ";")
lieux <- read.csv(file.path(data_dir, "lieux-2024.csv"), sep = ";")
usagers <- read.csv(file.path(data_dir, "usagers-2024.csv"), sep = ";")
vehicules <- read.csv(file.path(data_dir, "vehicules-2024.csv"), sep = ";")
 

accidents <- caract %>%
  mutate(
    mois = as.numeric(mois),
    jour = as.numeric(jour),
    lum = as.numeric(lum),
    col = as.numeric(col),
    agg = as.numeric(agg),
    atm = as.numeric(atm),
    int = as.numeric(int),
    luminosite_label = case_when(
      lum == 1 ~ "Plein jour",
      lum == 2 ~ "Crépuscule ou aube",
      lum == 3 ~ "Nuit sans éclairage",
      lum == 4 ~ "Nuit public non allumé",
      lum == 5 ~ "Nuit public allumé",
      TRUE ~ "Inconnu"
    ),
    collision_label = case_when(
      col == -1 ~ "Non renseigné",
      col == 1 ~ "Deux véhicules - frontale",
      col == 2 ~ "Deux véhicules – arrière",
      col == 3 ~ "Deux véhicules – coté",
      col == 4 ~ "Trois+ en chaîne",
      col == 5 ~ "Trois+ collisions multiples",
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
      int == 2 ~ "X",
      int == 3 ~ "T",
      int == 4 ~ "Y",
      int == 5 ~ "4+ branches",
      int == 6 ~ "Giratoire",
      int == 7 ~ "Place",
      int == 8 ~ "Passage à niveau",
      int == 9 ~ "Autre",
      TRUE ~ "Inconnu"
    )
  )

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

vehicules_agg <- vehicules %>%
  group_by(Num_Acc) %>%
  summarise(nb_vehicules = n(), .groups = 'drop')

accidents <- accidents %>%
  left_join(vehicules_agg, by = "Num_Acc", relationship = "many-to-one")

accidents <- accidents %>%
  mutate(
    gravite_label = case_when(
      grav_max == 1 ~ "Indemne",
      grav_max == 2 ~ "Blessé léger",
      grav_max == 3 ~ "Hospitalisé",
      grav_max == 4 ~ "Tué",
      TRUE ~ "Inconnu"
    ),
    grav_color = case_when(
      grav_max == 1 ~ 1,
      grav_max == 2 ~ 2,
      grav_max == 3 ~ 3,
      grav_max == 4 ~ 4,
      TRUE ~ 0
    ),
    nb_usagers = replace_na(nb_usagers, 0),
    nb_vehicules = replace_na(nb_vehicules, 0)
  )

cat("Total accidents:", nrow(accidents), "\n")

output_dir_3d <- file.path(output_dir, "visualisations_3d")
if (!dir.exists(output_dir_3d)) {
  dir.create(output_dir_3d, showWarnings = FALSE, recursive = TRUE)
}

lieux_grav <- accidents %>%
  mutate(
    lat = as.numeric(gsub(",", ".", lat)),
    long = as.numeric(gsub(",", ".", long))
  ) %>%
  drop_na(lat, long, grav_color)

lieux_agg <- lieux_grav %>%
  group_by(lat, long) %>%
  summarise(
    nb_accidents = n(),
    grav_avg = mean(grav_color, na.rm = TRUE),
    .groups = 'drop'
  )

p1 <- plot_ly(lieux_agg, x = ~lat, y = ~long, z = ~nb_accidents,
              color = ~grav_avg, type = "scatter3d", mode = "markers",
              marker = list(size = 5, opacity = 0.8),
              colorscale = "Viridis",
              hovertemplate = "Lat: %{x}<br>Long: %{y}<br>Accidents: %{z}")
p1
htmlwidgets::saveWidget(as_plotly_json(p1), file.path(output_dir_3d, "01_3d_geo.html"))
cat("✓ 3D scatter geo sauvegardé\n")

mois_jour <- accidents %>%
  filter(!is.na(mois), !is.na(jour)) %>%
  group_by(mois, jour) %>%
  summarise(nb_accidents = n(), .groups = 'drop')

mois_jour_pivot <- mois_jour %>%
  pivot_wider(names_from = jour, values_from = nb_accidents, values_fill = 0)

mois_matrix <- as.matrix(mois_jour_pivot[, -1])

p2 <- plot_ly(z = ~mois_matrix, type = "surface",
              colorscale = "Viridis")
p2 <- layout(p2, scene = list(
  xaxis = list(title = "Jour"),
  yaxis = list(title = "Mois"),
  zaxis = list(title = "Accidents")))
p2
htmlwidgets::saveWidget(as_plotly_json(p2), file.path(output_dir_3d, "02_3d_surface_mois_jour.html"))

lum_int_grav <- accidents %>%
  filter(!is.na(lum), !is.na(int), !is.na(grav_color)) %>%
  group_by(luminosite_label, intersection) %>%
  summarise(
    count = n(),
    grav_mean = mean(grav_color, na.rm = TRUE),
    .groups = 'drop'
  )

p3 <- plot_ly(lum_int_grav, x = ~luminosite_label, y = ~intersection, z = ~count,
              color = ~grav_mean, type = "scatter3d", mode = "markers",
              marker = list(size = 8, opacity = 0.8),
              colorscale = "Reds",
              hovertemplate = "Lum: %{x}<br>Int: %{y}<br>Count: %{z}")
p3
htmlwidgets::saveWidget(as_plotly_json(p3), file.path(output_dir_3d, "03_3d_lum_int_grav.html"))

