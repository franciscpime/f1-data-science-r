#################################################################
#             FEATURE CORRELATION AND MULTICOLLINEARITY         #
# Checks whether some features contain similar information and  #
# uses VIF to identify possible multicollinearity problems.     #
#################################################################

historical_recent_position_correlation <- cor(
    train_data$prev_avg_position,
    train_data$recent_avg_position
)

original_LR_vif <- vif(model)
improved_LR_vif <- vif(improved_model)
recent_position_LR_vif <- vif(recent_model)
recent_points_LR_vif <- vif(recent_points_model)


# Combine VIF results into one table:
#   >> Model: which regression model was tested
#   >> Variable: feature used by that model
#   >> VIF: how much that feature overlaps with other features
#   >> useful for comparing multicollinearity between models

linear_models_vif <- bind_rows(
    tibble(
        Model = "Original LR",
        Variable = names(original_LR_vif),
        VIF = as.numeric(original_LR_vif)
    ),
    tibble(
        Model = "Improved LR",
        Variable = names(improved_LR_vif),
        VIF = as.numeric(improved_LR_vif)
    ),
    tibble(
        Model = "Recent Position LR",
        Variable = names(recent_position_LR_vif),
        VIF = as.numeric(recent_position_LR_vif)
    ),
    tibble(
        Model = "Recent Points LR",
        Variable = names(recent_points_LR_vif),
        VIF = as.numeric(recent_points_LR_vif)
    )
)

write_csv(
    linear_models_vif,
    "../../results/model_vif.csv"
)


#################################################################
#                RESIDUALS VS PREDICTED POSITIONS               #
# Shows how prediction errors change across predicted finishing #
# positions, helping identify patterns or possible model issues.#
#################################################################


linear_models_residuals_2024 <- prediction_errors |>
    filter(
        Year == 2024,
        Model %in% c(
            "Original LR",
            "Improved LR",
            "Recent Points LR"
        )
    ) |>
    ggplot(aes(x = Predicted, y = Error)) +
    geom_point(
        alpha = 0.4,
        color = "steelblue"
    ) +
    geom_hline(
        yintercept = 0,
        linetype = "dashed",
        color = "red"
    ) +
    facet_wrap(~ Model) +
    labs(
        title = "Prediction Errors vs Predicted Positions",
        subtitle = "2024 Validation",
        x = "Predicted Finishing Position",
        y = "Prediction Error (Actual - Predicted)"
    ) +
    theme(
        plot.margin = margin(
            t = 40,
            r = 250,
            b = 40,
            l = 40
        )
    )

ggsave(
    "../../plots/linear_models_residuals_2024.png",
    plot = linear_models_residuals_2024,
    width = 12,
    height = 5,
    dpi = 300
)


###################################################################
#                        Q-Q PLOT ANALYSIS                        #
# Compares prediction errors with a normal distribution to see    #
# whether they follow a similar pattern or show large deviations. #
###################################################################

linear_models_qq_2024_graph <- prediction_errors |>
    filter(
        Year == 2024,
        Model %in% c(
            "Original LR",
            "Improved LR",
            "Recent Points LR"
        )
    ) |>
    ggplot(aes(sample = Error)) +
    stat_qq(
        color = "steelblue",
        alpha = 0.5,
        size = 1
    ) +
    stat_qq_line(
        color = "red",
        linetype = "dashed"
    ) +
    facet_wrap(~ Model) +
    labs(
        title = "Q-Q Plot of Prediction Errors",
        subtitle = "2024 Validation",
        x = "Theoretical Quantiles",
        y = "Sample Quantiles"
    ) +
    theme(
        plot.margin = margin(
            t = 40,
            r = 250,
            b = 40,
            l = 40
        )
    )

qq_with_notes_space <- linear_models_qq_2024_graph +
    plot_spacer() +
    plot_layout(widths = c(5, 1))

ggsave(
    "../../plots/linear_models_qq_2024_graph.png",
    plot = qq_with_notes_space,
    width = 20,
    height = 7,
    dpi = 300
)


#################################################################
#                     HETEROSCEDASTICITY TESTS                  #
# Uses the Breusch-Pagan test to check whether the variance of  #
# training residuals stays constant or changes across values.   #
#################################################################

improved_LR_bp_test <- bptest(improved_model)

recent_points_LR_bp_test <- bptest(recent_points_model)


#################################################################
#                    INFLUENTIAL OBSERVATIONS                   #
# Uses Cook's distance to identify training observations that   #
# may have a strong influence on the regression model.          #
#################################################################


improved_LR_cooks_distance <- cooks.distance(improved_model)

improved_LR_cooks_threshold <- 4 / nobs(improved_model)

improved_LR_influential_count <- sum(
    improved_LR_cooks_distance > improved_LR_cooks_threshold
)

improved_LR_influential_observations <- train_data |>
    mutate(
        cooks_distance = improved_LR_cooks_distance
    ) |>
    arrange(desc(cooks_distance)) |>
    slice_head(n = 10) |>
    select(
        season,
        raceName,
        driver,
        grid,
        position,
        status,
        cooks_distance
    )

write_csv(
    improved_LR_influential_observations,
    "../../results/influential_observations.csv"
)


#################################################################
#                       ERRORS BY RACE STATUS                   #
# Compares prediction errors for different race outcomes, such  #
# as finishing normally, retiring, or being disqualified.       #
#################################################################

models_errors_by_status_2024_2025_graph <- errors_by_status |>
    ggplot(
        aes(
            x = Status,
            y = MAE,
            fill = Model
        )
    ) +
    geom_col(position = "dodge") +
    facet_wrap(~ Year) +
    labs(
        title = "Mean Absolute Error by Race Status",
        subtitle = "2024 Validation vs 2025 Test",
        x = "Race Status",
        y = "Mean Absolute Error (Positions)",
        fill = "Model"
    ) +
    theme_minimal() +
    theme(
        axis.text.x = element_text(
            angle = 30,
            hjust = 1
        )
    )

ggsave(
    "../../plots/errors_by_status.png",
    plot = models_errors_by_status_2024_2025_graph,
    width = 13,
    height = 6,
    dpi = 300
)


errors_by_result_group_graph <- errors_by_result_group |>
    ggplot(
        aes(
            x = Group, 
            y = MAE,
            fill = Model
        )
    ) +
    geom_col(position = position_dodge(width = 0.8)) +
    facet_wrap(~ Year, scales = "free_x") +
    labs(
        title = "Mean Absolute Error by Race Result, 2024 Validation vs 2025 Test"
    ) +
    theme_minimal()


ggsave(
    "../../plots/errors_by_result_group_graph.png",
    plot = errors_by_result_group_graph,
    width = 12,
    height = 6,
    dpi = 300
)


errors_by_team_graph <- errors_by_team |>
    filter(Year == 2025) |>
    ggplot(
        aes(x = reorder(Team, MAE), y = MAE, fill = Model)
    ) + 
    geom_col(position = position_dodge(width = 0.8)) +
    labs(
        title = "Mean Absolute Error by Team, 2025 Test",
        x = "Teams"
    ) +
    coord_flip() +
    theme_minimal()

ggsave(
    "../../plots/errors_by_team_graph.png",
    plot = errors_by_team_graph,
    width = 10,
    height = 6,
    dpi = 300
)

errors_by_driver_graph <- prediction_errors |>
    filter(
        Year == 2025, 
        Model == "Recent Points LR", 
        Status %in% c("Finished", "Lapped")
    ) |>
    group_by(Driver) |>
    summarise(
        Count = n(),
        MAE = mean(Absolute_Error),
        .groups = "drop"
    ) |>
    slice_max(order_by = MAE, n = 10, with_ties = FALSE) |>
    ggplot(
        aes(
            x = reorder(Driver, MAE), y = MAE
        )
    ) +
    geom_col() +
    labs(
        title = "Top 10 Drivers by Prediction Error, 2025 Test",
        x = "Drivers",
        y = "Mean Absolute Error (positions)"
    ) +
    coord_flip() +
    theme_minimal()

ggsave(
    "../../plots/errors_by_driver_graph.png",
    plot = errors_by_driver_graph,
    width = 10,
    height = 6,
    dpi = 300
)

errors_by_race_graph <- errors_by_race |>
    filter(
        Year == 2025, 
        Model == "Recent Points LR"
    ) |>
    slice_max(order_by = MAE, n = 10, with_ties = FALSE) |>
    ggplot(
        aes(
            x = reorder(Race, MAE), y = MAE
        )
    ) +
    geom_col() +
    labs(
        title = "Top 10 Races by Prediction Error, 2025 Test",
        x = "Races"
    ) +
    coord_flip() +
    theme_minimal()

ggsave(
    "../../plots/errors_by_race_graph.png",
    plot = errors_by_race_graph,
    width = 10,
    height = 6,
    dpi = 300
)

final_model_performance_graph <- model_performance |>
    filter(Year == 2025) |>
    pivot_longer(
        cols = c(MAE, RMSE),
        names_to = "Metric",
        values_to = "Value"
    ) |>
    ggplot(
        aes(
            x = Model,
            y = Value,
            fill = Metric
        )
    ) +
    geom_col(position = "dodge") +
    labs(
        title = "Final Model Performance",
        subtitle = "2025 Test Dataset",
        x = "Model",
        y = "Prediction Error (Positions)",
        fill = "Metric"
    ) +
    theme_minimal()

ggsave(
    "../../plots/final_model_performance_graph.png",
    plot = final_model_performance_graph,
    width = 10,
    height = 5,
    dpi = 300
)
