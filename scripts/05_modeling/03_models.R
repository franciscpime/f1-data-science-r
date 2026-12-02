library(tidyverse)
library(rpart)
load("../../data/processed/model_data.RData")

# Calculate the baseline using the training dataset only
baseline_position <- mean(train_data$position)

# Predict finishing position using starting grid and
# historical driver performance
model <- lm(
    position ~ grid + prev_avg_position + prev_avg_points,
    data = train_data
)

# Ensure reproducible cross-validation results
set.seed(42)

# Train a regression tree using the same predictors
# as the original linear regression model
tree_model <- rpart(
    position ~ grid + prev_avg_position + prev_avg_points,
    data = train_data,
    method = "anova"
)

# Extend the original model with recent average position
improved_model <- lm(
    position ~ grid + prev_avg_position + prev_avg_points + recent_avg_position,
    data = train_data
)

# Use recent average position instead of historical
# average position
recent_model <- lm(
    position ~ grid + prev_avg_points + recent_avg_position,
    data = train_data
)

# Use recent average points instead of historical
# average points
recent_points_model <- lm(
    position ~ grid + prev_avg_position + recent_avg_points,
    data = train_data
)

# Combine recent average position and recent average points
both_recent_model <- lm(
    position ~ grid + recent_avg_points + recent_avg_position,
    data = train_data
)

# Apply a log transformation to recent average points
# while retaining historical average position
log_recent_points_model <- lm(
    position ~ grid + prev_avg_position + log1p(recent_avg_points),
    data = train_data
)

# Generate predictions using the original models
# and the training set mean as a baseline
test_data <- test_data |>
    mutate(
        predicted_position = predict(model, newdata = test_data),
        tree_prediction = predict(tree_model, newdata = test_data),
        baseline_prediction = baseline_position,
        improved_prediction = predict(improved_model, newdata = test_data),
        recent_prediction = predict(recent_model, newdata = test_data)
    )

# Generate predictions from all seven models
# and the baseline for model comparison
validation_data <- validation_data |>
    mutate(
        predicted_position = predict(model, newdata = validation_data),
        tree_prediction = predict(tree_model, newdata = validation_data),
        baseline_prediction = baseline_position,
        improved_prediction = predict(improved_model, newdata = validation_data),
        recent_prediction = predict(recent_model, newdata = validation_data),
        recent_points_prediction = predict(
            recent_points_model, 
            newdata = validation_data
        ),
        both_recent_prediction = predict(
            both_recent_model, 
            newdata = validation_data
        ),
        log_recent_points_prediction = predict(
            log_recent_points_model, 
            newdata = validation_data
        )
    )

recent_points_test_prediction <- predict(
    recent_points_model,
    newdata = test_data
)

# Identify prediction columns in both datasets
validation_predictions <- validation_data |>
    select(ends_with("_prediction"), predicted_position)

test_predictions <- test_data |>
    select(ends_with("_prediction"), predicted_position)

# Validate model predictions
stopifnot(
    all(is.finite(as.matrix(validation_predictions))),
    all(is.finite(as.matrix(test_predictions))),
    all(is.finite(recent_points_test_prediction)),
    length(recent_points_test_prediction) == nrow(test_data)
)

save(
    model,
    tree_model,
    train_data,
    validation_data,
    test_data,
    improved_model,
    recent_model,
    recent_points_model,
    both_recent_model,
    log_recent_points_model,
    recent_points_test_prediction,
    file = "../../data/processed/model_results.RData"
)