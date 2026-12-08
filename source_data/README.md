# Data provenance and outcome verification

`diabetes.csv` is an unchanged copy of the course file
`14-python/diabetes_binary_5050split_health_indicators_BRFSS2015.csv`.
SHA-256: `7e712b64368fa305b3c613c9db607727e1b037ae43c954e778f2216e8eaddf13`.
It has 70,692 rows, 21 predictors, and one outcome, with 35,346 rows per label.

The actual published recoding is 0 = the non-diabetes class, including
prediabetes; 1 = diabetes. Many public descriptions incorrectly claim that
prediabetes is part of class 1. Direct comparison of the published three-class
and binary files shows: three-class 0 and 1 map to binary 0; three-class 2 maps
to binary 1. All 35,346 local positive records match the reference diabetes
class by the multiset of their 21 predictor values.

References used only for coding verification:
- https://github.com/BabsMatt/Diabetes-Health-Indicators/blob/master/diabetes_012_health_indicators_BRFSS2015.csv
- https://github.com/BabsMatt/Diabetes-Health-Indicators/blob/master/diabetes_binary_health_indicators_BRFSS2015.csv
- Original publisher: https://www.kaggle.com/datasets/alexteboul/diabetes-health-indicators-dataset
- CDC: https://www.cdc.gov/brfss/annual_data/annual_2015.html

The data is outcome-balanced and lacks the original survey design weights.
Group proportions and fitted probabilities do not estimate population
prevalence or calibrated clinical risk. Identical responses are retained;
equal predictor profiles remain together in the train/test split and CV folds.
