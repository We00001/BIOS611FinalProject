FROM rocker/verse:4.4.3
USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends make \
    && rm -rf /var/lib/apt/lists/*
RUN Rscript --vanilla -e 'packages <- c("glmnet","rpart","ranger","jsonlite"); missing <- setdiff(packages,rownames(installed.packages())); if(length(missing)) install.packages(missing,repos="https://cloud.r-project.org"); stopifnot(all(vapply(packages,requireNamespace,logical(1),quietly=TRUE)))'
RUN Rscript --vanilla -e 'if(!requireNamespace("Rtsne",quietly=TRUE)) install.packages("Rtsne",repos="https://cloud.r-project.org"); stopifnot(requireNamespace("Rtsne",quietly=TRUE),requireNamespace("ggplot2",quietly=TRUE))'
RUN Rscript --vanilla -e 'stopifnot(requireNamespace("rmarkdown",quietly=TRUE),requireNamespace("knitr",quietly=TRUE),rmarkdown::pandoc_available())'
WORKDIR /project
COPY . /project
LABEL org.opencontainers.image.title="BIOS611 Diabetes Final Project"
CMD ["make","all"]
