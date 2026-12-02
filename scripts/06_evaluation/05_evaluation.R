# Set the working directory to this script's location
args <- commandArgs(trailingOnly = FALSE)
script_path <- sub("^--file=", "", args[grepl("^--file=", args)])

if (length(script_path) > 0) {
    setwd(dirname(normalizePath(script_path[1])))
}

# Load required packages
library(tidyverse)
library(rpart)
library(car)
library(lmtest)
library(patchwork)

# Load model outputs
load("../../data/processed/model_results.RData")
load("../../data/processed/random_forest_results.RData")

# Execute the evaluation pipeline
source("01_metrics.R")
source("02_error_analysis.R")
source("03_model_comparison.R")
source("04_diagnostics.R")