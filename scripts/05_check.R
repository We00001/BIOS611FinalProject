p <- readRDS('derived_data/prepared.rds')
m <- readRDS('derived_data/models.rds')
t <- readRDS('derived_data/tsne.rds')
stopifnot(nrow(p$raw)==70692L,ncol(p$raw)==22L,!anyNA(p$raw),
          all(table(p$y)==35346L),
          !length(intersect(p$group[p$train_rows],p$group[p$test_rows])),
          all(vapply(split(p$foldid,p$group[p$train_rows]),function(x) length(unique(x))==1L,logical(1))),
          identical(m$train_rows,p$train_rows),identical(m$test_rows,p$test_rows),
          identical(m$foldid,p$foldid),
          identical(dim(m$predictions),c(length(p$test_rows),4L)),
          all(is.finite(m$predictions)),all(m$predictions>=0 & m$predictions<=1),
          identical(dim(t$scores),c(70692L,2L)),all(is.finite(t$scores)),
          all(p$pca_explained>0),abs(sum(p$pca_explained)-1)<1e-12,
          identical(m$runtime$model,m$metrics$model),
          all(is.finite(m$runtime$elapsed_seconds)),all(m$runtime$elapsed_seconds>0))
observed <- p$y[p$test_rows]
for (j in 1:4) {
  predicted <- m$predictions[,j]
  n1 <- sum(observed==1)
  n0 <- sum(observed==0)
  rank_auc <- (sum(rank(predicted)[observed==1])-n1*(n1+1)/2)/(n1*n0)
  stopifnot(abs(rank_auc-m$metrics$auc[j])<1e-10,
            abs(mean((predicted>=0.5)==observed)-m$metrics$accuracy[j])<1e-12)
}
figures <- c('01_distributions.png','02_pca.png','03_tsne.png','04_model_comparison.png')
stopifnot(all(file.exists(file.path('figures',figures))),file.exists('report.html'),
          all(file.info(file.path('figures',figures))$size>10000),
          file.info('report.html')$size>100000)
cat('Verified: grouped partitions/folds, cached predictions, AUC, accuracy, PCA, t-SNE, four figures, and report.\n')
