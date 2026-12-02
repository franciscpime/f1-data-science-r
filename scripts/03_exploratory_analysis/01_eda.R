library(tidyverse)

load("../../data/processed/f1_data.RData")

# Convert race result variables to integer format
f1_data <- f1_data |>
    mutate(
        across(
            c(round, position, points, grid, laps),
            as.integer
        )
    )

# Calculate Pearson's correlation between starting and finishing
# positions for each season.
# Correlation coefficients range from -1 to 1:
#   -1: perfect negative linear relationship
#    0: no linear relationship
#    1: perfect positive linear relationship
# A positive correlation indicates that drivers starting closer
# to the front tend to finish closer to the front.
correlation_by_season <- f1_data |>
    group_by(season) |>
    summarise(correlation = cor(grid, position)) |>
    mutate(
        meaning = case_when(
            is.na(correlation) ~ "Undefined",
            correlation <= -0.6 ~ "Strongly negative",
            correlation <= -0.3 ~ "Moderately negative",
            correlation < 0 ~ "Weakly negative",
            correlation == 0 ~ "No linear correlation",
            correlation < 0.3 ~ "Weakly positive",
            correlation < 0.6 ~ "Moderately positive",
            TRUE ~ "Strongly positive"
        )
    )

write_csv(
    correlation_by_season,
    "../../results/correlations_by_season.csv"
)


# Visualise the frequency of each finishing position
position_distribution <- ggplot(
    f1_data,
    aes(x = position)
) +
    geom_bar(
        fill = "steelblue",
        color = "white"
    ) +
    scale_x_continuous(breaks = 1:20) +
    scale_y_continuous(breaks = seq(0, 120, by = 5)) +
    labs(
        title = "Distribution of Finishing Positions",
        x = "Finishing Position",
        y = "Number of Observations"
    ) +
    coord_cartesian(xlim = c(0, 30), ylim = c(0, 120)) +
    theme_minimal() +
    theme(
        plot.title = element_text(
            face = "bold",
            hjust = 0.5
        )
    )

ggsave(
    "../../plots/position_distribution.png",
    position_distribution,
    width = 10,
    height = 5,
    dpi = 300
)

# Compare starting grid positions with finishing positions
grid_vs_position <- ggplot(
    f1_data,
    aes(x = grid, y = position)
) +
    geom_jitter(
        position = position_jitter(
            width = 0.2,
            height = 0.2,
            seed = 42
        ),
        alpha = 0.3
    ) +
    geom_smooth(
        method = "lm",
        se = FALSE,
        color = "red"
    ) +
    coord_cartesian(
        xlim = c(0, 30)
    ) +
    labs(
        title = "Starting Grid vs Finishing Position",
        x = "Starting Grid Position",
        y = "Finishing Position"
    ) +
    theme_minimal()

ggsave(
    "../../plots/grid_vs_position.png",
    grid_vs_position,
    width = 10,
    height = 5,
    dpi = 300
)

# Examine the relationship between starting and finishing
# positions separately for each season
grid_vs_position_season <- ggplot(f1_data, aes(x = grid, y = position)) +
    geom_point(alpha = 0.15) +
    geom_smooth(method = "lm", se = FALSE, color = "red") +
    facet_wrap(~ season) +
    labs(
        title = "Grid vs Finishing Position, Correlation by Season",
        x = "Starting Position (Grid)",
        y = "Finishing Position"
    )

ggsave(
    "../../plots/grid_vs_position_season.png",
    grid_vs_position_season,
    width = 10,
    height = 5,
    dpi = 300
)

# Calculate average finishing position for each driver
# The lower the average value, the better the driver's average position
pilots_performance <- f1_data |>
    group_by(driver) |>
    summarise(average = mean(position, na.rm = TRUE)) |>
    arrange(average)

write_csv(
    pilots_performance,
    "../../results/pilots_performance.csv"
)

# Calculate average finishing position for each constructor
teams_performance <- f1_data |>
    group_by(team) |>
    summarise(average = mean(position, na.rm = TRUE)) |>
    arrange(average)

write_csv(
    teams_performance,
    "../../results/teams_performance.csv"
)