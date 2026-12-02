library(jsonlite)

# Define the seasons and API pagination settings
seasons <- c(2021, 2022, 2023, 2024, 2025)
page_limit <- 100
request_delay <- 4

# Define and create the output directory
output_dir <- "../../data/raw"

dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)

# Collect historical results for each season
for (season in seasons) {

    # Initialize pagination variables
    total_results <- Inf
    i <- 1
    offset <- 0
    all_races <- list()

    # Retrieve all available results using dynamic pagination
    while (offset < total_results) {

        # Construct the API request URL
        url <- paste0(
            "https://api.jolpi.ca/ergast/f1/",
            season,
            "/results/?limit=",
            page_limit,
            "&offset=",
            offset
        )

        # Retrieve API data and handle request failures
        test <- tryCatch(
            fromJSON(url, simplifyVector = FALSE),
            error = function(e) {
                stop(paste0(
                    "API request failed for season ", season,
                    " at offset ", offset,
                    ". Error: ", conditionMessage(e)
                ))
            }
        )

        # Store race results from the current page
        all_races[[i]] <- test$MRData$RaceTable$Races

        print(url)

        # Retrieve and validate the expected number of results
        total_results <- as.integer(test$MRData$total)

        if (length(total_results) != 1 || is.na(total_results) || total_results <= 0) {
            stop(paste0(
                "Invalid total number of results for season ", season,
                " at offset ", offset, "."
            ))
        }

        # Advance to the next page
        offset <- offset + page_limit
        i <- i + 1

        # Reduce the risk of exceeding API rate limits
        Sys.sleep(request_delay)
    }

    # Combine race entries from all retrieved pages
    all_races <- unlist(all_races, recursive = FALSE)

    # Verify that all expected driver results were collected
    collected_results <- sum(sapply(all_races, function(race) length(race$Results)))

    if (collected_results != total_results) {
        stop(paste0(
            "Incomplete data collection for season ", season,
            ". Expected: ", total_results,
            " results. Collected: ", collected_results, " results."
        ))
    }

    # Create unique identifiers using race rounds and driver IDs
    result_ids <- unlist(lapply(all_races, function(race) {
        sapply(race$Results, function(result) {
            paste(race$round, result$Driver$driverId, sep = "_")
        })
    }))

    # Check for duplicate driver results within the same race
    if (anyDuplicated(result_ids) > 0) {
        stop(paste0(
            "Duplicate race results detected for season ", season, "."
        ))
    }

    # Preserve the API response structure and include all collected race entries
    # Races split across API pages are handled during data preparation
    api_data <- test
    api_data$MRData$RaceTable$Races <- all_races

    # Save the collected historical results as a JSON file
    write_json(
        api_data,
        file.path(output_dir, paste0(season, "_results_full.json")),
        pretty = TRUE,
        auto_unbox = TRUE
    )
}
