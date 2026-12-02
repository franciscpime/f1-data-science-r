#################################################################
#                  MODEL PERFORMANCE COMPARISON                 #
# Compares the accuracy of all models using MAE and RMSE,       #
# with 2024 for validation and 2025 for final testing.          #
#################################################################

# Organise validation predictions by model
validation_predictions <- list(
    "Baseline" = validation_data$baseline_prediction,
    "Original LR" = validation_data$predicted_position,
    "Decision Tree" = validation_data$tree_prediction,
    "Improved LR" = validation_data$improved_prediction,
    "Recent Position LR" = validation_data$recent_prediction,
    "Recent Points LR" = validation_data$recent_points_prediction,
    "Both Recent Features LR" = validation_data$both_recent_prediction,
    "Log Recent Points LR" = validation_data$log_recent_points_prediction,
    "Random Forest" = random_forest_prediction
)

# Organise final test predictions by model
test_predictions <- list(
    "Recent Points LR" = recent_points_test_prediction,
    "Random Forest" = random_forest_test_prediction,
    "Baseline" = test_data$baseline_prediction
)

# Evaluate all models on the validation dataset
validation_performance <- imap_dfr(
    validation_predictions,
    function(predicted, model_name) {
        calculate_metrics(validation_data$position, predicted) |>
            mutate(
                Year = 2024L,
                Dataset = "Validation",
                Model = model_name
            )
    }
)

# Evaluate selected models on the test dataset
test_performance <- imap_dfr(
    test_predictions,
    function(predicted, model_name) {
        calculate_metrics(test_data$position, predicted) |>
            mutate(
                Year = 2025L,
                Dataset = "Test",
                Model = model_name
            )
    }
)

# Combine evaluation results and calculate baseline improvements
model_performance <- bind_rows(
    validation_performance,
    test_performance
) |>
    select(Year, Dataset, Model, MAE, RMSE) |>
    group_by(Year) |>
    mutate(
        MAE_Improvement = (
            (MAE[Model == "Baseline"] - MAE) /
                MAE[Model == "Baseline"]
        ) * 100
    ) |>
    ungroup() |>
    arrange(Year, MAE)

write_csv(
    model_performance,
    "../../results/model_performance.csv"
)

save(
    model_performance,
    file = "../../data/processed/model_performance.RData"
)

#################################################################
#                PREPARE PREDICTIONS FOR GRAPHS                 #
# Organises the actual and predicted finishing positions from   #
# four models into one table for easier visual comparison.      #
#################################################################

model_predictions_2024 <- validation_data |>
    select(
        position,
        predicted_position,
        tree_prediction,
        improved_prediction,
        recent_points_prediction
    ) |>
    pivot_longer(
        cols = -position,
        names_to = "Model",
        values_to = "Predicted"
    ) |>
    mutate(
        Model = dplyr::recode(
            Model,
            predicted_position = "Original LR",
            tree_prediction = "Decision Tree",
            improved_prediction = "Improved LR",
            recent_points_prediction = "Recent Points LR"
        ),
        Error = position - Predicted
    )


#################################################################
#               ACTUAL VS PREDICTED POSITIONS                   #
# Compares predicted and actual finishing positions to show     #
# how closely each model's predictions match real results.      #
#################################################################

models_actual_vs_predicted_2024_graph <- ggplot(
    model_predictions_2024,
    aes(x = position, y = Predicted)
) +
    geom_point(
        alpha = 0.3,
        color = "steelblue",
        size = 1.5
    ) +
    geom_abline(
        slope = 1,
        intercept = 0,
        linetype = "dashed",
        color = "red"
    ) +
    facet_wrap(~ Model) +
    coord_equal() +
    labs(
        title = "Actual vs Predicted Finishing Positions",
        subtitle = "Model Comparison: 2024 Validation",
        x = "Actual Finishing Position",
        y = "Predicted Finishing Position"
    ) +
    theme_minimal()

ggsave(
    "../../plots/models_actual_vs_predicted_2024_graph.png",
    plot = models_actual_vs_predicted_2024_graph,
    width = 12,
    height = 9,
    dpi = 300
)


#################################################################
#                 PREDICTION ERROR DISTRIBUTIONS               #
# Shows how prediction errors are distributed across models,   #
# helping identify which models make more large mistakes.      #
#################################################################

models_error_distribution_2024_graph <- ggplot(
    model_predictions_2024,
    aes(x = Error)
) +
    geom_histogram(
        binwidth = 1,
        fill = "steelblue",
        color = "white"
    ) +
    geom_vline(
        xintercept = 0,
        color = "red",
        linetype = "dashed"
    ) +
    facet_wrap(~ Model) +
    labs(
        title = "Distribution of Prediction Errors",
        subtitle = "Model Comparison: 2024 Validation",
        x = "Prediction Error (Actual - Predicted)",
        y = "Number of Observations"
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
    "../../plots/models_error_distribution_2024.png",
    plot = models_error_distribution_2024_graph,
    width = 18,
    height = 7,
    dpi = 300
)