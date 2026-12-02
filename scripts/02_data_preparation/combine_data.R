library(tidyverse)

# Define the seasons and data directory
seasons <- 2021:2025
data_dir <- "../../data/processed"

# Load each seasonal dataset into an isolated environment
seasonal_data <- lapply(seasons, function(year) {
    env <- new.env()
    object_name <- paste0("data_", year)

    load(
        file.path(data_dir, paste0(object_name, ".RData")),
        envir = env
    )

    get(object_name, envir = env)
})

# Combine all seasons into a single dataset
f1_data <- bind_rows(seasonal_data)

# Save the combined dataset for validation
save(f1_data, file = file.path(data_dir, "f1_data.RData"))