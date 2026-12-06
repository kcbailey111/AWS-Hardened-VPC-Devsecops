data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ssm_ec2_role" {
  name               = "${var.project_name}-ssm-ec2-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = {
    Name = "${var.project_name}-ssm-ec2-role"
  }
}

#checkov:skip=CKV_AWS_356:AWS SSM Session Manager control-plane actions do not support resource-level ARN restrictions
#checkov:skip=CKV_AWS_111:Scoped by aws:RequestedRegion condition; SSM control-plane actions require Resource "*" per AWS IAM docs
data "aws_iam_policy_document" "ssm_minimal_permissions" {
  statement {
    sid    = "AllowSSMSessionManagerControlPlane"
    effect = "Allow"
    actions = [
      "ssm:UpdateInstanceInformation",
      "ssmmessages:CreateControlChannel",
      "ssmmessages:CreateDataChannel",
      "ssmmessages:OpenControlChannel",
      "ssmmessages:OpenDataChannel",
      "ec2messages:AcknowledgeMessage",
      "ec2messages:DeleteMessage",
      "ec2messages:FailMessage",
      "ec2messages:GetEndpoint",
      "ec2messages:GetMessages",
      "ec2messages:SendReply"
    ]
    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = [var.aws_region]
    }
  }
}

resource "aws_iam_role_policy" "ssm_minimal_attach" {
  name   = "${var.project_name}-ssm-minimal-policy"
  role   = aws_iam_role.ssm_ec2_role.id
  policy = data.aws_iam_policy_document.ssm_minimal_permissions.json
}

resource "aws_iam_instance_profile" "ssm_profile" {
  name = "${var.project_name}-ssm-profile"
  role = aws_iam_role.ssm_ec2_role.name
}