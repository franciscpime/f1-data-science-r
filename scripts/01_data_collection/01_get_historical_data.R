library(jsonlite)

seasons <- c(2021, 2022, 2023, 2024, 2025)
page_limit <- 100
request_delay <- 4
output_dir <- "../../data/raw"

dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)

for (season in seasons) {
  total_results <- Inf
  i <- 1

  offset <- 0

  all_races <- list()

  while (offset < total_results) {
    url <- paste0(
      "https://api.jolpi.ca/ergast/f1/",
      season,
      "/results/?limit=",
      page_limit,
      "&offset=",
      offset
    )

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

    all_races[[i]] <- test$MRData$RaceTable$Races

    print(url)

    total_results <- as.integer(test$MRData$total)

    if (length(total_results) != 1 || is.na(total_results) || total_results <= 0) {
        stop(paste0(
            "Invalid total number of results for season ", season,
            " at offset ", offset, "."
        ))
    }

    offset <- offset + page_limit
    i <- i + 1
    Sys.sleep(request_delay)
  }

  all_races <- unlist(all_races, recursive = FALSE)

  collected_results <- sum(sapply(all_races, function(race) length(race$Results)))

  if (collected_results != total_results) {
      stop(paste0(
          "Incomplete data collection for season ", season,
          ". Expected: ", total_results,
          " results. Collected: ", collected_results, " results."
      ))
  }

  result_ids <- unlist(lapply(all_races, function(race) {
    sapply(race$Results, function(result) {
        paste(race$round, result$Driver$driverId, sep = "_")
    })
  }))

  if (anyDuplicated(result_ids) > 0) {
      stop(paste0(
          "Duplicate race results detected for season ", season, "."
      ))
  }

  api_data <- test
  api_data$MRData$RaceTable$Races <- all_races

  write_json(
      api_data,
      file.path(output_dir, paste0(season, "_results_full.json")),
      pretty = TRUE,
      auto_unbox = TRUE
  )
}
