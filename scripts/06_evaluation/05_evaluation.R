# Load required packages
library(tidyverse)
library(rpart)
library(car)
library(lmtest)
library(patchwork)

# Load model outputs
load("../../data/processed/model_results.RData")
load("../../data/processed/random_forest_results.RData")

# Execute the evaluation pipeline in the current environment
source("01_metrics.R", local = TRUE)
source("02_error_analysis.R", local = TRUE)
source("03_model_comparison.R", local = TRUE)
source("04_diagnostics.R", local = TRUE)