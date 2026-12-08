raw <- read.csv('source_data/diabetes.csv')
stopifnot(nrow(raw)==70692L,ncol(raw)==22L,!anyNA(raw),
          all(table(raw$Diabetes_binary)==35346L))
predictors <- setdiff(names(raw),'Diabetes_binary')
stopifnot(length(predictors)==21L,all(as.matrix(raw)==round(as.matrix(raw))))
y <- as.integer(raw$Diabetes_binary)
key <- do.call(paste,c(lapply(raw[predictors],as.integer),sep=':'))
group <- match(key,unique(key))
set.seed(611)
train_groups <- sample(unique(group),size=round(0.8*length(unique(group))))
train <- which(group %in% train_groups)
test <- which(!group %in% train_groups)
stopifnot(length(train)==56580L,length(test)==14112L,
          !length(intersect(group[train],group[test])))
# Mixed-label profiles form their own stratum. Identical profiles never cross
# folds, including profiles observed with both outcome labels.
group_labels <- tapply(y[train],group[train],function(z) {
  if(length(unique(z))>1L) 'mixed' else as.character(z[1])
})
set.seed(612)
group_fold <- setNames(integer(length(group_labels)),names(group_labels))
for (stratum in unique(group_labels)) {
  ids <- names(group_labels)[group_labels==stratum]
  group_fold[ids] <- sample(rep(1:5,length.out=length(ids)))
}
foldid <- unname(group_fold[as.character(group[train])])
stopifnot(all(foldid %in% 1:5),
          all(vapply(split(foldid,group[train]),function(z) length(unique(z))==1L,logical(1))))
x <- raw[predictors]
for (name in c('Age','Education','Income','GenHlth')) {
  legal <- switch(name,Age=1:13,Education=1:6,Income=1:8,GenHlth=1:5)
  x[[name]] <- factor(x[[name]],levels=legal)
}
design <- model.matrix(~ .,data=x)
assignment <- attr(design,'assign')[-1]
terms <- attr(terms(~ .,data=x),'term.labels')
design <- design[,-1,drop=FALSE]
column_variable <- terms[assignment]
names(column_variable) <- colnames(design)
stopifnot(ncol(design)==45L,all(is.finite(design)))
pca <- prcomp(raw[predictors],center=TRUE,scale.=TRUE)
result <- list(raw=raw,x=x,y=y,design=design,column_variable=column_variable,
               predictors=predictors,train_rows=train,test_rows=test,group=group,foldid=foldid,
               pca_scores=pca$x[,1:2],pca_explained=pca$sdev^2/sum(pca$sdev^2),
               config=list(split_seed=611,fold_seed=612,training_folds=5,
                           ordinal_factors=c('Age','Education','Income','GenHlth'),
                           label_0='Non-diabetes class (includes prediabetes)',
                           label_1='Diabetes class'))
dir.create('derived_data',showWarnings=FALSE)
saveRDS(result,'derived_data/prepared.rds')
cat(sprintf('Prepared %d rows: %d training, %d internal test; %d encoded columns.\n',
            nrow(raw),length(train),length(test),ncol(design)))
cat(sprintf('PCA: PC1 %.2f%%, PC2 %.2f%%.\n',100*result$pca_explained[1],100*result$pca_explained[2]))
