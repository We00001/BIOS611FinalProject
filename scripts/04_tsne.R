p <- readRDS('derived_data/prepared.rds')
x <- scale(p$raw[p$predictors],center=TRUE,scale=TRUE)
stopifnot(nrow(x)==70692L,ncol(x)==21L,all(is.finite(x)))
set.seed(611)
cat('Running t-SNE on all 70,692 records and 21 standardized indicators...\n')
flush.console()
start <- proc.time()[['elapsed']]
fit <- Rtsne::Rtsne(x,dims=2,perplexity=30,theta=0.5,max_iter=1000,
                    pca=FALSE,check_duplicates=FALSE,num_threads=4,verbose=TRUE)
stopifnot(identical(dim(fit$Y),c(nrow(x),2L)),all(is.finite(fit$Y)))
result <- list(scores=fit$Y,
  config=list(seed=611,perplexity=30,theta=0.5,max_iter=1000,pca=FALSE,
              input_rows=nrow(x),input_columns=ncol(x),num_threads=4,
              duplicates='Retained; duplicate checking disabled because repeated survey profiles are valid observations'),
  package_version=as.character(packageVersion('Rtsne')),
  elapsed_seconds=proc.time()[['elapsed']]-start,
  final_kl=sum(fit$costs))
saveRDS(result,'derived_data/tsne.rds')
cat(sprintf('Finished t-SNE in %.1f seconds; final KL %.4f.\n',result$elapsed_seconds,result$final_kl))
