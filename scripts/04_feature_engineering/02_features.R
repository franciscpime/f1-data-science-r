library(tidyverse)
library(slider)

load("../../data/processed/f1_data.RData")

# Convert race result variables to integer format
f1_data <- f1_data |>
    mutate(
        across(
            c(round, position, points, grid, laps),
            as.integer
        )
    )

# Group observations by driver and season, then order by race
# to calculate performance features using previous races only
f1_data <- f1_data |>
    group_by(driver, season) |>
    arrange(season, round) |>
    mutate(
        # Average finishing position before the current race
        prev_avg_position = lag(cummean(position)),
        # Average championship points before the current race
        prev_avg_points = lag(cummean(points)),
        # Average finishing position over up to five previous races
        recent_avg_position = slide_dbl(
            lag(position), 
            mean, 
            .before = 4, 
            na.rm = TRUE
        ),
        # Average championship points over up to five previous races
        recent_avg_points = slide_dbl(
            lag(points), 
            mean, 
            .before = 4, 
            na.rm = TRUE
        )
    ) |>
    filter(
        !is.na(prev_avg_position),
        !is.na(prev_avg_points)
    )

# Validate historical performance features
feature_columns <- c(
    "prev_avg_position",
    "prev_avg_points",
    "recent_avg_position",
    "recent_avg_points"
)

if (
    any(
        !is.finite(as.matrix(f1_data[feature_columns]))
    )
) {
    stop("Historical performance features contain invalid values.")
}

# Visualise the relationship between historical average
# finishing position and actual race finishing position
prev_avg_position_vs_position <- ggplot(
    f1_data,
    aes(x = prev_avg_position, y = position)
) +
    geom_point(alpha = 0.15, color = "steelblue") +
    geom_smooth(method = "lm", se = FALSE, color = "red") +
    scale_y_reverse(breaks = 1:20) +
    coord_cartesian(xlim = c(0, 30)) +
    labs(
        title = "Previous Average Position vs Finishing Position",
        x = "Previous Average Finishing Position",
        y = "Actual Finishing Position"
    ) +
    theme_minimal()

ggsave(
    "../../plots/prev_avg_position_vs_position.png",
    prev_avg_position_vs_position,
    width = 10,
    height = 5,
    dpi = 300
)

# Visualise the relationship between historical average
# championship points and actual race finishing position
prev_avg_points_vs_position <- ggplot(
    f1_data,
    aes(x = prev_avg_points, y = position)
) +
    geom_point(alpha = 0.15, color = "steelblue") +
    geom_smooth(method = "lm", se = FALSE, color = "red") +
    scale_y_reverse(breaks = 1:20) +
    coord_cartesian(xlim = c(0, 40)) +
    labs(
        title = "Previous Average Points vs Finishing Position",
        x = "Previous Average Points",
        y = "Actual Finishing Position"
    ) +
    theme_minimal()

ggsave(
    "../../plots/prev_avg_points_vs_position.png",
    prev_avg_points_vs_position,
    width = 10,
    height = 5,
    dpi = 300
)

# Training dataset: 2021 to 2023
train_data <- f1_data |>
    filter(season <= 2023) |>
    ungroup()

# Validation dataset: 2024
validation_data <- f1_data |>
    filter(season == 2024)|>
    ungroup()

# Test dataset: 2025
test_data <- f1_data |>
    filter(season == 2025) |>
    ungroup()

# Validate the chronological dataset split
stopifnot(
    nrow(train_data) > 0,
    nrow(validation_data) > 0,
    nrow(test_data) > 0,
    max(train_data$season) < min(validation_data$season),
    max(validation_data$season) < min(test_data$season),
    nrow(train_data) +
        nrow(validation_data) +
        nrow(test_data) == nrow(f1_data)
)

save(
    f1_data,
    train_data,
    validation_data,
    test_data,
    file = "../../data/processed/model_data.RData"
)