# Execute an individual pipeline script
run_step <- function(directory, script) {
    message("\nRunning: ", directory, "/", script)

    original_directory <- getwd()
    on.exit(setwd(original_directory), add = TRUE)

    setwd(directory)
    source(script, local = new.env())
}

# Execute the complete analysis pipeline
run_step(
    "scripts/02_data_preparation",
    "prepare_historical_data.R"
)

run_step("scripts/02_data_preparation", "combine_data.R")
run_step("scripts/03_exploratory_analysis", "01_eda.R")
run_step("scripts/04_feature_engineering", "02_features.R")
run_step("scripts/05_modeling", "03_models.R")
run_step("scripts/05_modeling", "04_random_forest.R")
run_step("scripts/06_evaluation", "05_evaluation.R")

message("\nPipeline completed successfully.")