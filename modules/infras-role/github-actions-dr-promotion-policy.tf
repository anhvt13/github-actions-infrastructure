# Permissions for the dr-promotion workflow in the "capstone-infrastructure" repository.
# Every regional resource is in ap-northeast-1 (Tokyo).
# The workflow deploys the promotion runbook. It never runs it: see the explicit deny at the end.
locals {
  dr_promotion_trigger_role_arn = "arn:aws:iam::249899229305:role/capstone-dr-promotion-trigger"
  dr_promotion_role_arns = [
    "arn:aws:iam::249899229305:role/capstone-dr-promotion-runbook",
    local.dr_promotion_trigger_role_arn
  ]

  #==========================================
  # Terraform state
  #==========================================
  github_actions_dr_promotion_state_statement = {
    Sid    = "DrPromotionState"
    Effect = "Allow"
    Action = [
      "s3:GetObject",
      "s3:PutObject"
    ]
    Resource = "arn:aws:s3:::capstone-terraform-state-249899229305-ap-southeast-1-an/dr-promotion/terraform.tfstate"
  }

  github_actions_dr_promotion_state_lock_statement = {
    Sid    = "DrPromotionStateLock"
    Effect = "Allow"
    Action = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject"
    ]
    Resource = "arn:aws:s3:::capstone-terraform-state-249899229305-ap-southeast-1-an/dr-promotion/terraform.tfstate.tflock"
  }

  #==========================================
  # Promotion runbook
  #==========================================
  github_actions_dr_promotion_document_statement = {
    Sid    = "DrPromotionDocument"
    Effect = "Allow"
    Action = [
      "ssm:CreateDocument",
      "ssm:GetDocument",
      "ssm:DescribeDocument",
      "ssm:DescribeDocumentPermission",
      "ssm:ListDocumentVersions",
      "ssm:UpdateDocument",
      "ssm:UpdateDocumentDefaultVersion",
      "ssm:DeleteDocument",
      "ssm:ListTagsForResource",
      "ssm:AddTagsToResource",
      "ssm:RemoveTagsFromResource"
    ]
    Resource = "arn:aws:ssm:ap-northeast-1:249899229305:document/capstone-dr-promote-database"
  }

  # Read only. The workflow refuses to apply while a run is active. AWS allows this action only with "*".
  github_actions_dr_promotion_runs_statement = {
    Sid      = "DrPromotionReadRuns"
    Effect   = "Allow"
    Action   = "ssm:DescribeAutomationExecutions"
    Resource = "*"
  }

  #==========================================
  # IAM roles of the runbook and its trigger
  #==========================================
  github_actions_dr_promotion_manage_role_statement = {
    Sid    = "DrPromotionManageRoles"
    Effect = "Allow"
    Action = [
      "iam:CreateRole",
      "iam:GetRole",
      "iam:UpdateRole",
      "iam:UpdateAssumeRolePolicy",
      "iam:DeleteRole",
      "iam:PutRolePolicy",
      "iam:GetRolePolicy",
      "iam:DeleteRolePolicy",
      "iam:ListRolePolicies",
      "iam:ListAttachedRolePolicies",
      "iam:ListInstanceProfilesForRole",
      "iam:TagRole",
      "iam:UntagRole"
    ]
    Resource = local.dr_promotion_role_arns
  }

  github_actions_dr_promotion_pass_role_statement = {
    Sid      = "DrPromotionPassTriggerRole"
    Effect   = "Allow"
    Action   = "iam:PassRole"
    Resource = local.dr_promotion_trigger_role_arn
    Condition = {
      StringEquals = {
        "iam:PassedToService" = "events.amazonaws.com"
      }
    }
  }

  #==========================================
  # Approver policy. Terraform does not attach it
  #==========================================
  github_actions_dr_promotion_approver_policy_statement = {
    Sid    = "DrPromotionApproverPolicy"
    Effect = "Allow"
    Action = [
      "iam:CreatePolicy",
      "iam:GetPolicy",
      "iam:GetPolicyVersion",
      "iam:ListPolicyVersions",
      "iam:CreatePolicyVersion",
      "iam:DeletePolicyVersion",
      "iam:DeletePolicy",
      "iam:TagPolicy",
      "iam:UntagPolicy"
    ]
    Resource = "arn:aws:iam::249899229305:policy/capstone-dr-promotion-approver"
  }

  #==========================================
  # EventBridge start and audit rules
  #==========================================
  github_actions_dr_promotion_event_rule_statement = {
    Sid    = "DrPromotionEventRules"
    Effect = "Allow"
    Action = [
      "events:PutRule",
      "events:DescribeRule",
      "events:DeleteRule",
      "events:PutTargets",
      "events:RemoveTargets",
      "events:ListTargetsByRule",
      "events:ListTagsForResource",
      "events:TagResource",
      "events:UntagResource"
    ]
    Resource = [
      "arn:aws:events:ap-northeast-1:249899229305:rule/capstone-dr-start-promotion",
      "arn:aws:events:ap-northeast-1:249899229305:rule/capstone-dr-promotion-audit"
    ]
  }

  #==========================================
  # Start-failed alarm
  #==========================================
  # cloudwatch:DescribeAlarms is granted on "*" by the dr-detection policy.
  github_actions_dr_promotion_alarm_statement = {
    Sid    = "DrPromotionAlarm"
    Effect = "Allow"
    Action = [
      "cloudwatch:PutMetricAlarm",
      "cloudwatch:DeleteAlarms",
      "cloudwatch:ListTagsForResource",
      "cloudwatch:TagResource",
      "cloudwatch:UntagResource"
    ]
    Resource = "arn:aws:cloudwatch:ap-northeast-1:249899229305:alarm:capstone-dr-promotion-start-failed"
  }

  #==========================================
  # CloudWatch Logs
  #==========================================
  # Log resource policies are granted on "*" by the dr-detection policy.
  github_actions_dr_promotion_log_group_statement = {
    Sid    = "DrPromotionLogGroup"
    Effect = "Allow"
    Action = [
      "logs:CreateLogGroup",
      "logs:DeleteLogGroup",
      "logs:PutRetentionPolicy",
      "logs:DeleteRetentionPolicy",
      "logs:ListTagsForResource",
      "logs:TagResource",
      "logs:UntagResource"
    ]
    Resource = [
      "arn:aws:logs:ap-northeast-1:249899229305:log-group:/aws/events/capstone-dr-promotion",
      "arn:aws:logs:ap-northeast-1:249899229305:log-group:/aws/events/capstone-dr-promotion:*"
    ]
  }

  #==========================================
  # Never from a pipeline
  #==========================================
  # Moving the database, and starting or approving a run, belong to a person.
  # rds:RemoveFromGlobalCluster is not listed: the primary clean-up workflow needs it.
  github_actions_dr_promotion_deny_statement = {
    Sid    = "NeverPromoteFromPipeline"
    Effect = "Deny"
    Action = [
      "rds:FailoverGlobalCluster",
      "rds:SwitchoverGlobalCluster",
      "ssm:StartAutomationExecution",
      "ssm:SendAutomationSignal",
      "events:StartReplay"
    ]
    Resource = "*"
  }
}

resource "aws_iam_policy" "github_actions_capstone_dr_promotion_policy" {
  name        = "github-actions-capstone-dr-promotion-policy"
  description = "DR database promotion (dr-promotion) policies management"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      local.github_actions_dr_promotion_state_statement,
      local.github_actions_dr_promotion_state_lock_statement,
      local.github_actions_dr_promotion_document_statement,
      local.github_actions_dr_promotion_runs_statement,
      local.github_actions_dr_promotion_manage_role_statement,
      local.github_actions_dr_promotion_pass_role_statement,
      local.github_actions_dr_promotion_approver_policy_statement,
      local.github_actions_dr_promotion_event_rule_statement,
      local.github_actions_dr_promotion_alarm_statement,
      local.github_actions_dr_promotion_log_group_statement,
      local.github_actions_dr_promotion_deny_statement
    ]
  })
}
