.DEFAULT_GOAL := all
.DELETE_ON_ERROR:
.PHONY: all figures report check check-env clean
FIGURES := figures/01_distributions.png figures/02_pca.png figures/03_tsne.png figures/04_model_comparison.png
all: report.html
report: report.html
figures: $(FIGURES)

check-env:
	Rscript --vanilla -e 'pkgs <- c("ggplot2","glmnet","rpart","ranger","Rtsne","jsonlite","rmarkdown","knitr"); stopifnot(all(vapply(pkgs,requireNamespace,logical(1),quietly=TRUE)),rmarkdown::pandoc_available()); cat("Build environment OK\n")'

derived_data/prepared.rds: scripts/01_prepare.R source_data/diabetes.csv
	Rscript --vanilla scripts/01_prepare.R
derived_data/models.rds: scripts/02_models.R derived_data/prepared.rds
	Rscript --vanilla scripts/02_models.R
derived_data/tsne.rds: scripts/04_tsne.R derived_data/prepared.rds
	Rscript --vanilla scripts/04_tsne.R
figures/01_distributions.png: scripts/03_figures.R derived_data/prepared.rds
	Rscript --vanilla scripts/03_figures.R distributions
figures/02_pca.png: scripts/03_figures.R derived_data/prepared.rds
	Rscript --vanilla scripts/03_figures.R pca
figures/04_model_comparison.png: scripts/03_figures.R derived_data/models.rds
	Rscript --vanilla scripts/03_figures.R models
figures/03_tsne.png: scripts/03_figures.R derived_data/prepared.rds derived_data/tsne.rds
	Rscript --vanilla scripts/03_figures.R tsne

report.html: report.Rmd report.css $(FIGURES) derived_data/prepared.rds derived_data/models.rds derived_data/tsne.rds
	Rscript --vanilla -e 'rmarkdown::render("report.Rmd",output_file="report.html",quiet=TRUE)'

check: all
	Rscript --vanilla scripts/05_check.R

clean:
	rm -f derived_data/prepared.rds derived_data/models.rds derived_data/tsne.rds derived_data/model_comparison.csv derived_data/model_runtime.csv derived_data/model_summary.json $(FIGURES) report.html
