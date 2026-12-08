# BIOS611 Final Project: Diabetes Health Indicators

Author: Zhenzhong <zhang3zz@unc.edu>

This project compares health profiles and diabetes labels in the course's
BRFSS 2015 subset. The final report contains four figures, in this order:
21 indicator distributions, PCA, t-SNE, and a comparison of logistic regression,
LASSO logistic regression, a decision tree, and a random forest.

The repository satisfies the course requirements with a Dockerfile, a Makefile
that builds intermediate artifacts and the final HTML report, and four figures
with explanatory text in report.Rmd. Raw data is included; the analysis does
not download data when it runs.

## Build and read the report

Docker must be installed and running. Clone and run the project using PowerShell:

```powershell
git clone https://github.com/We00001/BIOS611FinalProject.git
cd BIOS611FinalProject

docker build -t bios611-diabetes-final .
docker run --rm --mount "type=bind,source=$($PWD.Path),target=/project" bios611-diabetes-final make all
```

Or, using Bash on Linux/macOS:

```bash
git clone https://github.com/We00001/BIOS611FinalProject.git
cd BIOS611FinalProject

docker build -t bios611-diabetes-final .
docker run --rm --mount "type=bind,source=$(pwd),target=/project" bios611-diabetes-final make all
```

The report will be generated as `report.html` in the project directory. If you
have already cloned the repository, enter its directory and run the Docker
commands above.

Open report.html in a browser. It is self-contained and can be printed to PDF
(A4, background graphics enabled). The delivered PDF is an export of this same
HTML. The default container command is make all; without a bind mount, output
remains inside the container. A mounted run writes outputs into this directory.

| Make target (inside the image) | Result |
|:--|:--|
| make all or make report | Build report.html and required intermediate artifacts. |
| make figures | Build the four PNG figures. |
| make clean | Remove named generated artifacts; preserve raw data and code. |

A clean run fits models and computes the full t-SNE, taking several minutes.
Subsequent builds reuse up-to-date intermediate files. The raw SHA-256 and
verified outcome recoding are documented in source_data/README.md.

## Analysis design

Binary indicators use within-group percentage bars; the other seven indicators
use paired boxplots with independent scales. Age, Education, Income, and GenHlth
retain their category codes in the boxplots. No includes prediabetes; Yes is
the diabetes class. This coding was verified against published data files.

scripts/01_prepare.R validates the raw file, fixes a grouped 80/20 split and
five grouped training folds, and computes descriptive PCA. Distributions and
PCA use all 70,692 records. PCA standardizes all 21 numeric indicator codes;
it treats ordinal codes numerically and is exploratory, not a classifier.

scripts/04_tsne.R uses the same 21 standardized numeric indicator codes and
all records. Rtsne uses perplexity 30, theta 0.5, 1,000 iterations, seed 611,
four threads, and no preliminary PCA. Repeated profiles are retained and the
duplicate check is disabled. Labels are never embedding inputs. Small islands
should not be interpreted as distinct clinical groups.

All four classifiers use the same 21 input variables and the same 56,580
training and 14,112 test records. Equal predictor profiles remain together in
partitions and training folds. Ordinary logistic regression and LASSO use
categorical contrasts for Age, Education, Income, and GenHlth (45 columns).
Trees use those category variables directly. LASSO standardization occurs
inside each training fit. PCA/t-SNE coordinates are not model inputs.

Training CV selects the LASSO penalty by AUC (lambda.min), tree complexity from
six candidates, and forest mtry/node size from four candidates. RF CV fits use
250 trees and the final fit uses 500 trees. ROC AUC is the primary metric;
accuracy, sensitivity, and specificity use a fixed threshold of 0.5. AUC
intervals use 300 test-profile bootstrap resamples, holding fitted models fixed.
The report and derived_data/model_summary.json contain parameters and results.
Per-model elapsed times for training CV, the final fit, and prediction are
measured with proc.time() and saved in derived_data/model_runtime.csv.
They exclude the shared bootstrap calculation and plotting, and depend on the
computer and Docker resources. The report shows times from the measured run.

Figure 1 uses complete survey variable names. A value of 1 in Sex is displayed
as male sex; Smoker means at least 100 cigarettes over a lifetime. The No group
includes people with prediabetes, as verified in source_data/README.md.

The existing split was inspected during exploration. This comparison is
internal and exploratory, without external or prospective validation. The
data is class-balanced, so probabilities are not calibrated population risk.

The plots use ggplot2 and theme_minimal(), following the course's
02-tools-overview-and-ml-intro/pca.R and cartoon_regression.R examples, and
the ROC examples in 13-regression-and-classification/notes.Rmd.

## Project files

- source_data/diabetes.csv: unchanged course data, 70,692 rows and 22 columns.
- scripts/01_prepare.R: validated data, grouped split/folds, and PCA.
- scripts/02_models.R: training CV, four final fits, and test metrics.
- scripts/03_figures.R: four figures in the course's plot style.
- scripts/04_tsne.R: full-data t-SNE embedding.
- report.Rmd and report.css: report text and screen/print layout.
- derived_data/: generated RDS files, metrics CSV, and tuning summary JSON.
- figures/01_distributions.png: 14 bar panels and seven boxplot panels.
- figures/02_pca.png: PC1 versus PC2.
- figures/03_tsne.png: t-SNE of all records.
- figures/04_model_comparison.png: four-model ROC/AUC/accuracy comparison.

Generated files are ignored by Git and rebuilt by Make. The delivered runtime
uses R 4.4.3, glmnet 5.2, rpart 4.1.24, ranger 0.18.0, and Rtsne 0.17. The base
image is pinned to rocker/verse:4.4.3. Add-on packages are installed from CRAN
when the image is built, so a future uncached build may use newer releases
and give slightly different results.
