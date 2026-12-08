library(ggplot2)
mode <- commandArgs(trailingOnly=TRUE)
stopifnot(length(mode)==1L,mode %in% c('distributions','pca','models','tsne'))
p <- readRDS('derived_data/prepared.rds')
status <- factor(p$y,levels=c(0,1),labels=c('No','Yes'))
status_colors <- c(No='#F8766D',Yes='#00BFC4')
plot_theme <- theme_minimal(base_size=12) +
  theme(plot.title=element_text(size=16),plot.title.position='plot',
        legend.position='bottom',panel.grid.minor=element_blank(),
        plot.caption=element_text(size=9,hjust=0))
dir.create('figures',showWarnings=FALSE)

if (mode=='distributions') {
  binary <- p$predictors[vapply(p$raw[p$predictors],function(z) all(z %in% c(0,1)),logical(1))]
  other <- setdiff(p$predictors,binary)
  bars <- do.call(rbind,lapply(binary,function(variable) {
    data.frame(variable=variable,diabetes=factor(c('No','Yes'),levels=c('No','Yes')),
               value=as.numeric(tapply(p$raw[[variable]],status,mean))*100)
  }))
  boxes <- do.call(rbind,lapply(other,function(variable) {
    data.frame(variable=variable,diabetes=status,value=p$raw[[variable]])
  }))
  panel_limits <- expand.grid(variable=binary,diabetes=c('No','Yes'),stringsAsFactors=FALSE)
  panel_limits$diabetes <- factor(panel_limits$diabetes,levels=c('No','Yes'))
  panel_limits$value <- 100
  bars$variable <- factor(bars$variable,levels=p$predictors)
  boxes$variable <- factor(boxes$variable,levels=p$predictors)
  panel_limits$variable <- factor(panel_limits$variable,levels=p$predictors)
  panel_names <- c(
    HighBP='High blood pressure',
    HighChol='High cholesterol',
    CholCheck='Blood cholesterol checked\nin past five years',
    BMI='Body mass index',
    Smoker='Smoked at least\n100 cigarettes',
    Stroke='Stroke',
    HeartDiseaseorAttack='Coronary heart disease\nor heart attack',
    PhysActivity='Physical activity in\npast 30 days',
    Fruits='Fruit consumption\nat least daily',
    Veggies='Vegetable consumption\nat least daily',
    HvyAlcoholConsump='Heavy alcohol consumption',
    AnyHealthcare='Health care coverage',
    NoDocbcCost='Unable to see a doctor\ndue to cost',
    GenHlth='General health',
    MentHlth='Days of poor\nmental health',
    PhysHlth='Days of poor\nphysical health',
    DiffWalk='Difficulty walking or\nclimbing stairs',
    Sex='Male sex',
    Age='Age',
    Education='Education level',
    Income='Household income')
  stopifnot(setequal(names(panel_names),p$predictors))
  panel_names[binary] <- paste0(panel_names[binary],'\n(%)')
  ordinal <- c('Age','Education','Income','GenHlth')
  panel_names[ordinal] <- paste0(panel_names[ordinal],'\n(category code)')
  plot <- ggplot() +
    geom_blank(data=panel_limits,aes(diabetes,value)) +
    geom_col(data=bars,aes(diabetes,value,fill=diabetes),width=0.62) +
    geom_text(data=bars,aes(diabetes,value,label=sprintf('%.1f%%',value)),
              vjust=-0.4,size=3) +
    geom_boxplot(data=boxes,aes(diabetes,value,fill=diabetes),width=0.55,
                 outlier.size=0.22,outlier.alpha=0.15,alpha=0.65) +
    facet_wrap(~ variable,ncol=3,scales='free_y',labeller=as_labeller(panel_names)) +
    scale_fill_manual(values=status_colors) +
    scale_y_continuous(breaks=function(limits) unique(round(pretty(limits,n=4))),
                       expand=expansion(mult=c(0.04,0.15))) +
    labs(title='Health Indicators by Diabetes Status',
         subtitle='Bars: percentage reporting each indicator. Boxplots: values or category codes.',
         x='Diabetes',y=NULL,caption='The No group includes people with prediabetes.') +
    plot_theme + theme(legend.position='none',strip.text=element_text(size=10.5),
                       plot.subtitle=element_text(size=10),
                       axis.text.x=element_text(size=10),panel.spacing=grid::unit(1.05,'lines'))
  ggsave('figures/01_distributions.png',plot,width=11,height=14,dpi=220,bg='white')
}

if (mode %in% c('pca','tsne')) {
  if(mode=='pca') {
    scores <- p$pca_scores
    title <- 'PCA of Diabetes Health Indicators'
    x_label <- 'PC1'
    y_label <- 'PC2'
    filename <- 'figures/02_pca.png'
    note <- 'The No group includes people with prediabetes.'
  } else {
    embedding <- readRDS('derived_data/tsne.rds')
    scores <- embedding$scores
    title <- 't-SNE of Diabetes Health Indicators'
    x_label <- 't-SNE 1'
    y_label <- 't-SNE 2'
    filename <- 'figures/03_tsne.png'
    note <- 'The No group includes people with prediabetes.'
  }
  set.seed(615)
  points <- data.frame(component_1=scores[,1],component_2=scores[,2],diabetes=status)
  points <- points[sample(seq_len(nrow(points))),]
  plot <- ggplot(points,aes(component_1,component_2,color=diabetes)) +
    geom_point(alpha=0.12,size=0.35) +
    scale_color_manual(values=status_colors) +
    guides(color=guide_legend(override.aes=list(alpha=1,size=2.2))) +
    labs(title=title,x=x_label,y=y_label,color='Diabetes',caption=note) +
    plot_theme
  ggsave(filename,plot,width=8,height=6.8,dpi=220,bg='white')
}

if (mode=='models') {
  result <- readRDS('derived_data/models.rds')
  metrics <- result$metrics
  model_names <- metrics$model
  model_colors <- setNames(c('#F8766D','#7CAE00','#00BFC4','#C77CFF'),model_names)
  legend_names <- setNames(sprintf('%s (AUC %.3f)',model_names,metrics$auc),model_names)
  curves <- do.call(rbind,lapply(seq_along(result$rocs),function(j) {
    data.frame(result$rocs[[j]],model=factor(model_names[j],levels=model_names))
  }))
  roc <- ggplot(curves,aes(fpr,tpr,color=model)) +
    geom_abline(slope=1,intercept=0,linetype='dashed',color='grey65') +
    geom_line(linewidth=0.7) +
    scale_color_manual(values=model_colors,labels=legend_names) +
    labs(title='ROC Curves',x='False Positive Rate',y='True Positive Rate',color='Model') +
    plot_theme + theme(legend.text=element_text(size=9)) +
    guides(color=guide_legend(ncol=1))
  metrics$position <- rev(seq_len(nrow(metrics)))
  metrics$model <- factor(metrics$model,levels=model_names)
  performance <- ggplot(metrics,aes(auc,position,color=model)) +
    geom_segment(aes(x=auc_lower,xend=auc_upper,yend=position),linewidth=0.7) +
    geom_point(size=2.5) +
    geom_text(aes(x=1,y=position+0.26,
                  label=sprintf('AUC %.3f | Accuracy %.1f%%',auc,100*accuracy)),
              color='grey35',hjust=1,size=3.1,show.legend=FALSE) +
    scale_y_continuous(breaks=metrics$position,labels=model_names,limits=c(0.5,4.7)) +
    scale_x_continuous(limits=c(0.5,1.02),breaks=seq(0.5,1,0.1)) +
    scale_color_manual(values=model_colors) +
    labs(title='Prediction Performance',x='ROC AUC',y=NULL) +
    plot_theme + theme(legend.position='none',axis.text.y=element_text(size=10))
  png('figures/04_model_comparison.png',width=2400,height=1300,res=220,type='cairo')
  grid::grid.newpage()
  grid::pushViewport(grid::viewport(layout=grid::grid.layout(2,1,
    heights=grid::unit(c(0.07,0.93),'npc'))))
  grid::grid.text('Classification Model Comparison',x=0.02,y=0.5,just='left',
    gp=grid::gpar(fontfamily='sans',fontsize=16),
    vp=grid::viewport(layout.pos.row=1,layout.pos.col=1))
  grid::pushViewport(grid::viewport(layout.pos.row=2,layout.pos.col=1,
    layout=grid::grid.layout(1,2,widths=grid::unit(c(1,1.15),'null'))))
  print(roc,vp=grid::viewport(layout.pos.row=1,layout.pos.col=1))
  print(performance,vp=grid::viewport(layout.pos.row=1,layout.pos.col=2))
  grid::popViewport()
  grid::popViewport()
  dev.off()
}
