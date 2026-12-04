output "cluster_name" { value = aws_eks_cluster.shopops.name }
output "jenkins_url" { value = "http://${aws_instance.jenkins.public_ip}:8080" }
output "sns_topic_arn" { value = aws_sns_topic.alerts.arn }
output "lambda_name" { value = aws_lambda_function.incident.function_name }
output "ecr_registry" { value = "${data.aws_caller_identity.me.account_id}.dkr.ecr.${var.region}.amazonaws.com" }
output "reports_bucket" { value = aws_s3_bucket.reports.bucket }
