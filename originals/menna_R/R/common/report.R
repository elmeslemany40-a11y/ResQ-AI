# Renders reports/report.Rmd into report.html in the project folder
build_report <- function(root = getwd()) {
  if (!rmarkdown::pandoc_available()) {
    message("Pandoc not found: run this from RStudio, which includes it.")
    return(invisible(FALSE))
  }
  root <- normalizePath(root, winslash = "/")
  rmarkdown::render(file.path(root, "reports", "report.Rmd"), output_file = "report.html",
                    output_dir = root, knit_root_dir = root, intermediates_dir = tempdir(),
                    output_options = list(pandoc_args = c("--resource-path", root)),
                    encoding = "UTF-8", quiet = TRUE, envir = new.env())
  invisible(TRUE)
}
