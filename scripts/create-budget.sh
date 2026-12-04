#!/bin/bash
# Step 1 of the PDF: $10 billing alert. Usage: bash scripts/create-budget.sh you@example.com
# Learner Lab may deny AWS Budgets: if so, note it in your report and watch the credit shown in the lab panel.
EMAIL="${1:?usage: create-budget.sh your-email}"
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
aws budgets create-budget --account-id "$ACCOUNT" \
  --budget '{"BudgetName":"shopops-10usd","BudgetLimit":{"Amount":"10","Unit":"USD"},"TimeUnit":"MONTHLY","BudgetType":"COST"}' \
  --notifications-with-subscribers "[{\"Notification\":{\"NotificationType\":\"ACTUAL\",\"ComparisonOperator\":\"GREATER_THAN\",\"Threshold\":80,\"ThresholdType\":\"PERCENTAGE\"},\"Subscribers\":[{\"SubscriptionType\":\"EMAIL\",\"Address\":\"$EMAIL\"}]}]" \
  || echo "Budgets denied or failed: not blocking, continue."
