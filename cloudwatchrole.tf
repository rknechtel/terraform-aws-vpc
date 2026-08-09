# ****************************************************************************************************** #
# ************************* CloudWatch IAM Role/Policy Resources *************************************** #
# ****************************************************************************************************** #

data "aws_iam_policy_document" "cloudwatch_assume_role_policy" {
  count              = var.enable_flow_logs_cloudwatch ? 1 : 0
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["vpc-flow-logs.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

data "aws_iam_policy_document" "cloudwatch_policy" {
  count              = var.enable_flow_logs_cloudwatch ? 1 : 0
  statement {
    effect = "Allow"

    actions = [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents",
      "logs:DescribeLogGroups",
      "logs:DescribeLogStreams",
    ]

    resources = ["*"]
  }
}

resource "aws_iam_role" "cloudwatch_role" {
  count              = var.enable_flow_logs_cloudwatch ? 1 : 0
  name               = "${aws_vpc.main.id}-role"
  assume_role_policy = data.aws_iam_policy_document.cloudwatch_assume_role_policy[count.index].json
}

resource "aws_iam_role_policy" "cloudwatch_role_policy" {
  count  = var.enable_flow_logs_cloudwatch ? 1 : 0
  name   = "${aws_vpc.main.id}-rolepolicy"
  role   = aws_iam_role.cloudwatch_role[count.index].id
  policy = data.aws_iam_policy_document.cloudwatch_policy[count.index].json
}
