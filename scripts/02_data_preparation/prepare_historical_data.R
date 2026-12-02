library(jsonlite)
library(tidyverse)

seasons <- 2021:2025

input_dir <- "../../data/raw"
output_dir <- "../../data/processed"

dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)

# Prepare historical race results for each season
for (year in seasons) {

    # Load historical race results from JSON
    json_data <- fromJSON(
        file.path(input_dir, paste0(year, "_results_full.json"))
    )


    # Extract season and race information
    season <- json_data[["MRData"]][["RaceTable"]][["season"]]
    round <- json_data[["MRData"]][["RaceTable"]][["Races"]][["round"]]
    raceName <- json_data[["MRData"]][["RaceTable"]][["Races"]][["raceName"]]

    # Create a list to store data from each race
    round_data <- list()

    # Extract driver results for every race
    for (i in seq_along(round)) {

        results <- json_data[["MRData"]][["RaceTable"]][["Races"]][["Results"]][[i]]

        # Driver information
        drivers_first_name <- results[["Driver"]][["givenName"]]
        drivers_last_name <- results[["Driver"]][["familyName"]]
        drivers_fullName <- paste(drivers_first_name, drivers_last_name)

        # Race and constructor information
        races_names <- raceName[i]
        teams <- results[["Constructor"]][["name"]]

        # Race results
        positions <- results[["position"]]
        points <- results[["points"]]
        grids <- results[["grid"]]
        laps <- results[["laps"]]
        status <- results[["status"]]

        # Create a table for the current race
        current_round <- tibble(
            season = season,
            round = round[i],
            raceName = races_names,
            driver = drivers_fullName,
            team = teams,
            position = positions,
            points = points,
            grid = grids,
            laps = laps,
            status = status
        )

        # Store the current race data
        round_data[[i]] <- current_round
    }

    # Combine all race results into a single seasonal dataset
    season_data <- bind_rows(round_data)

    # Validate the number of prepared results
    expected_results <- as.integer(json_data$MRData$total)

    if (nrow(season_data) != expected_results) {
        stop(paste0(
            "Unexpected number of results for season ", year,
            ". Expected: ", expected_results,
            ". Found: ", nrow(season_data), "."
        ))
    }

    # Check for duplicate driver results within the same race
    if (anyDuplicated(season_data[c("round", "driver")]) > 0) {
        stop(paste0(
            "Duplicate driver results detected for season ", year, "."
        ))
    }

    # Create a dynamically named dataset
    object_name <- paste0("data_", year)
    assign(object_name, season_data)

    save(
        list = object_name,
        file = file.path(output_dir, paste0(object_name, ".RData"))
    )

    cat("Season:", year, "| Results:", nrow(season_data), "\n")
}
