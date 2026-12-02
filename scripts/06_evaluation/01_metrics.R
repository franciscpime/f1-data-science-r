# Calculate Mean Absolute Error (MAE)
calculate_mae <- function(actual, predicted) {
    mean(abs(actual - predicted))
}

# Calculate Root Mean Squared Error (RMSE)
calculate_rmse <- function(actual, predicted) {
    sqrt(mean((actual - predicted)^2))
}

# Calculate both evaluation metrics for a set of predictions
calculate_metrics <- function(actual, predicted) {
    stopifnot(
        length(actual) == length(predicted),
        length(actual) > 0,
        all(is.finite(actual)),
        all(is.finite(predicted))
    )

    tibble(
        MAE = calculate_mae(actual, predicted),
        RMSE = calculate_rmse(actual, predicted)
    )
}
