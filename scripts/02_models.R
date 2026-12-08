p <- readRDS('derived_data/prepared.rds')
train <- p$train_rows
test <- p$test_rows
foldid <- p$foldid
y <- p$y
auc <- function(y,probability) {
  positive <- sum(y==1)
  negative <- sum(y==0)
  (sum(rank(probability,ties.method='average')[y==1])-positive*(positive+1)/2)/(positive*negative)
}
roc_data <- function(y,probability) {
  order <- order(-probability)
  yy <- y[order]
  end <- which(!duplicated(probability[order],fromLast=TRUE))
  data.frame(fpr=c(0,cumsum(1-yy)[end]/sum(1-yy)),
             tpr=c(0,cumsum(yy)[end]/sum(yy)))
}
training <- data.frame(outcome=factor(y[train],levels=0:1),p$x[train,,drop=FALSE])
testing <- p$x[test,,drop=FALSE]
fits <- list()
predictions <- matrix(NA_real_,nrow=length(test),ncol=4,
  dimnames=list(NULL,c('Logistic regression','LASSO logistic','Decision tree','Random forest')))
cv <- list()
model_runtime <- data.frame(model=colnames(predictions),elapsed_seconds=NA_real_)

cat('Fitting ordinary logistic regression...\n'); flush.console()
model_start <- proc.time()[['elapsed']]
fits$logistic <- glm(outcome ~ .,data=training,family=binomial())
predictions[,1] <- predict(fits$logistic,newdata=testing,type='response')
logistic_auc <- numeric(5)
for (fold in 1:5) {
  model <- glm(outcome ~ .,data=training[foldid!=fold,,drop=FALSE],family=binomial())
  logistic_auc[fold] <- auc(y[train][foldid==fold],
    predict(model,newdata=training[foldid==fold,,drop=FALSE],type='response'))
}
cv$logistic <- logistic_auc
model_runtime$elapsed_seconds[1] <- proc.time()[['elapsed']]-model_start

cat('Selecting the LASSO penalty with five-fold grouped training CV...\n'); flush.console()
model_start <- proc.time()[['elapsed']]
fits$lasso <- glmnet::cv.glmnet(p$design[train,,drop=FALSE],y[train],
  family='binomial',alpha=1,type.measure='auc',foldid=foldid,nfolds=5,
  standardize=TRUE,nlambda=80,keep=TRUE)
predictions[,2] <- as.vector(predict(fits$lasso,newx=p$design[test,,drop=FALSE],
                                   s='lambda.min',type='response'))
cv$lasso <- data.frame(lambda=fits$lasso$lambda,auc=fits$lasso$cvm,se=fits$lasso$cvsd)
model_runtime$elapsed_seconds[2] <- proc.time()[['elapsed']]-model_start

cat('Selecting decision-tree complexity with the same five folds...\n'); flush.console()
model_start <- proc.time()[['elapsed']]
cp_grid <- c(0.0001,0.0005,0.001,0.002,0.005,0.01)
tree_auc <- matrix(NA_real_,nrow=5,ncol=length(cp_grid))
for (fold in 1:5) {
  tree <- rpart::rpart(outcome ~ .,data=training[foldid!=fold,,drop=FALSE],method='class',
    control=rpart::rpart.control(cp=min(cp_grid),minsplit=40,minbucket=15,maxdepth=15,xval=0))
  for (j in seq_along(cp_grid)) {
    pruned <- rpart::prune(tree,cp=cp_grid[j])
    tree_auc[fold,j] <- auc(y[train][foldid==fold],
      predict(pruned,newdata=training[foldid==fold,,drop=FALSE],type='prob')[,'1'])
  }
}
tree_cv <- data.frame(cp=cp_grid,auc=colMeans(tree_auc),se=apply(tree_auc,2,sd)/sqrt(5))
best_cp <- tree_cv$cp[which.max(tree_cv$auc)]
fits$tree <- rpart::prune(rpart::rpart(outcome ~ .,data=training,method='class',
  control=rpart::rpart.control(cp=min(cp_grid),minsplit=40,minbucket=15,maxdepth=15,xval=0)),cp=best_cp)
predictions[,3] <- predict(fits$tree,newdata=testing,type='prob')[,'1']
cv$tree <- tree_cv
model_runtime$elapsed_seconds[3] <- proc.time()[['elapsed']]-model_start

model_start <- proc.time()[['elapsed']]
grid <- expand.grid(mtry=c(3L,7L),min.node.size=c(10L,40L))
forest_auc <- matrix(NA_real_,nrow=5,ncol=nrow(grid))
for (j in seq_len(nrow(grid))) {
  cat(sprintf('Random forest training CV: configuration %d/%d (mtry=%d, leaf=%d)...\n',
              j,nrow(grid),grid$mtry[j],grid$min.node.size[j])); flush.console()
  for (fold in 1:5) {
    forest <- ranger::ranger(outcome ~ .,data=training[foldid!=fold,,drop=FALSE],
      probability=TRUE,num.trees=250,mtry=grid$mtry[j],min.node.size=grid$min.node.size[j],
      respect.unordered.factors='order',num.threads=4,seed=6100+10*j+fold,
      importance='none',verbose=FALSE)
    probability <- predict(forest,data=training[foldid==fold,,drop=FALSE],num.threads=4)$predictions[,'1']
    forest_auc[fold,j] <- auc(y[train][foldid==fold],probability)
    rm(forest)
    gc(verbose=FALSE)
  }
}
forest_cv <- cbind(grid,auc=colMeans(forest_auc),se=apply(forest_auc,2,sd)/sqrt(5))
best <- which.max(forest_cv$auc)
cat('Fitting the selected random forest on all training rows...\n'); flush.console()
fits$forest <- ranger::ranger(outcome ~ .,data=training,probability=TRUE,num.trees=500,
  mtry=grid$mtry[best],min.node.size=grid$min.node.size[best],
  respect.unordered.factors='order',num.threads=4,seed=613,importance='none',verbose=FALSE)
predictions[,4] <- predict(fits$forest,data=testing,num.threads=4)$predictions[,'1']
cv$forest <- forest_cv
model_runtime$elapsed_seconds[4] <- proc.time()[['elapsed']]-model_start
stopifnot(all(is.finite(predictions)),all(predictions>=0),all(predictions<=1))

metrics <- do.call(rbind,lapply(seq_len(ncol(predictions)),function(j) {
  probability <- predictions[,j]
  observed <- y[test]
  classified <- as.integer(probability>=0.5)
  data.frame(model=colnames(predictions)[j],auc=auc(observed,probability),
    accuracy=mean(classified==observed),sensitivity=mean(classified[observed==1]==1),
    specificity=mean(classified[observed==0]==0),
    log_loss=-mean(observed*log(pmax(probability,1e-15))+
                   (1-observed)*log(pmax(1-probability,1e-15))))
}))
cat('Estimating conditional AUC intervals by resampling test-profile groups...\n'); flush.console()
test_groups <- split(seq_along(test),p$group[test])
set.seed(614)
boot <- matrix(NA_real_,nrow=300,ncol=ncol(predictions))
for (b in seq_len(nrow(boot))) {
  rows <- unlist(test_groups[sample.int(length(test_groups),replace=TRUE)],use.names=FALSE)
  for (j in seq_len(ncol(predictions))) boot[b,j] <- auc(y[test][rows],predictions[rows,j])
}
metrics$auc_lower <- apply(boot,2,quantile,probs=0.025)
metrics$auc_upper <- apply(boot,2,quantile,probs=0.975)
rocs <- lapply(seq_len(ncol(predictions)),function(j) roc_data(y[test],predictions[,j]))
names(rocs) <- colnames(predictions)
lasso_coef <- as.matrix(coef(fits$lasso,s='lambda.min'))[-1,1]
selected <- names(lasso_coef)[abs(lasso_coef)>1e-8]
result <- list(metrics=metrics,predictions=predictions,rocs=rocs,cv=cv,fits=fits,
  runtime=model_runtime,
  selected_lasso_columns=selected,
  selected_lasso_variables=unique(unname(p$column_variable[selected])),
  train_rows=train,test_rows=test,foldid=foldid,
  config=list(primary_metric='ROC AUC',threshold=0.5,lasso_rule='lambda.min for training CV AUC',
    tree_cp=best_cp,rf_mtry=grid$mtry[best],rf_leaf=grid$min.node.size[best],rf_trees=500,
    bootstrap_replicates=300,interval_scope='Test-profile bootstrap conditional on fitted models',
    input_variables=21,encoded_logistic_columns=ncol(p$design),
    runtime_scope='Elapsed seconds per model: training CV, final fit, and prediction; excludes common bootstrap and plotting'),
  package_versions=vapply(c('glmnet','rpart','ranger'),function(z) as.character(packageVersion(z)),character(1)),
  scope='Exploratory internal comparison. Existing test split was previously inspected. No external validation.')
saveRDS(result,'derived_data/models.rds',compress=FALSE)
write.csv(metrics,'derived_data/model_comparison.csv',row.names=FALSE)
write.csv(model_runtime,'derived_data/model_runtime.csv',row.names=FALSE)
jsonlite::write_json(list(metrics=metrics,runtime=model_runtime,config=result$config,cv=cv,
                         lasso_selected_variables=result$selected_lasso_variables,
                         software=result$package_versions),
                    'derived_data/model_summary.json',pretty=TRUE,auto_unbox=TRUE)
print(metrics,digits=4,row.names=FALSE)
print(model_runtime,digits=4,row.names=FALSE)
cat('LASSO retained',length(result$selected_lasso_variables),'original variables and',length(selected),'encoded columns.\n')
