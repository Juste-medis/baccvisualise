# helpers.R

output_dir <- "./resultats_analyse"
if (!dir.exists(output_dir)) {
  dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)
} 

save_plot <- function(filename, expr, width = 800, height = 600) {
  png(filename, width = width, height = height)
  on.exit(dev.off()) 
  
  eval(substitute(expr))
}
