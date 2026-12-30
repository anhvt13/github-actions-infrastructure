# Permissions for the dr-detection workflow in the "capstone-infrastructure" repository.
# Every regional resource is in ap-northeast-1 (Tokyo).
locals {
  dr_detection_role_arns = [
    "arn:aws:iam::249899229305:role/capstone-dr-health-check-lambda",
    "arn:aws:iam::249899229305:role/capstone-dr-health-check-scheduler"
  ]

  #==========================================
  # Terraform state
  #==========================================
  github_actions_dr_detection_state_statement = {
    Sid    = "DrDetectionState"
    Effect = "Allow"
    Action = [
      "s3:GetObject",
      "s3:PutObject"
    ]
    Resource = "arn:aws:s3:::capstone-terraform-state-249899229305-ap-southeast-1-an/dr-detection/terraform.tfstate"
  }

  github_actions_dr_detection_state_lock_statement = {
    Sid    = "DrDetectionStateLock"
    Effect = "Allow"
    Action = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject"
    ]
    Resource = "arn:aws:s3:::capstone-terraform-state-249899229305-ap-southeast-1-an/dr-detection/terraform.tfstate.tflock"
  }

  #==========================================
  # Health-check function
  #==========================================
  github_actions_dr_detection_lambda_statement = {
    Sid    = "DrDetectionLambda"
    Effect = "Allow"
    Action = [
      "lambda:CreateFunction",
      "lambda:GetFunction",
      "lambda:GetFunctionConfiguration",
      "lambda:GetFunctionCodeSigningConfig",
      "lambda:ListVersionsByFunction",
      "lambda:UpdateFunctionCode",
      "lambda:UpdateFunctionConfiguration",
      "lambda:DeleteFunction",
      "lambda:ListTags",
      "lambda:TagResource",
      "lambda:UntagResource"
    ]
    Resource = "arn:aws:lambda:ap-northeast-1:249899229305:function:capstone-dr-primary-health-check"
  }

  #==========================================
  # IAM roles of the function and the schedule
  #==========================================
  github_actions_dr_detection_manage_role_statement = {
    Sid    = "DrDetectionManageRoles"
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
    Resource = local.dr_detection_role_arns
  }

  github_actions_dr_detection_pass_role_statement = {
    Sid      = "DrDetectionPassRoles"
    Effect   = "Allow"
    Action   = "iam:PassRole"
    Resource = local.dr_detection_role_arns
    Condition = {
      StringEquals = {
        "iam:PassedToService" = [
          "lambda.amazonaws.com",
          "scheduler.amazonaws.com"
        ]
      }
    }
  }

  #==========================================
  # Health-check schedule
  #==========================================
  github_actions_dr_detection_scheduler_statement = {
    Sid    = "DrDetectionScheduler"
    Effect = "Allow"
    Action = [
      "scheduler:CreateSchedule",
      "scheduler:GetSchedule",
      "scheduler:UpdateSchedule",
      "scheduler:DeleteSchedule"
    ]
    Resource = "arn:aws:scheduler:ap-northeast-1:249899229305:schedule/default/capstone-dr-primary-health-check"
  }

  #==========================================
  # CloudWatch alarms
  #==========================================
  github_actions_dr_detection_alarm_statement = {
    Sid    = "DrDetectionAlarms"
    Effect = "Allow"
    Action = [
      "cloudwatch:PutMetricAlarm",
      "cloudwatch:DeleteAlarms",
      "cloudwatch:ListTagsForResource",
      "cloudwatch:TagResource",
      "cloudwatch:UntagResource"
    ]
    Resource = [
      "arn:aws:cloudwatch:ap-northeast-1:249899229305:alarm:capstone-dr-system-health-check",
      "arn:aws:cloudwatch:ap-northeast-1:249899229305:alarm:capstone-dr-primary-db-outage-confirmed"
    ]
  }

  # AWS allows composite alarms to be created only with "*".
  github_actions_dr_detection_composite_alarm_statement = {
    Sid      = "DrDetectionCompositeAlarm"
    Effect   = "Allow"
    Action   = "cloudwatch:PutCompositeAlarm"
    Resource = "*"
  }

  # Read only. Composite alarms can only be described with "*".
  github_actions_dr_detection_alarm_describe_statement = {
    Sid      = "DrDetectionAlarmsDescribe"
    Effect   = "Allow"
    Action   = "cloudwatch:DescribeAlarms"
    Resource = "*"
  }

  #==========================================
  # EventBridge audit rule, archive and bus
  #==========================================
  github_actions_dr_detection_event_rule_statement = {
    Sid    = "DrDetectionEventRule"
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
    Resource = "arn:aws:events:ap-northeast-1:249899229305:rule/capstone-dr-detection-audit"
  }

  github_actions_dr_detection_event_archive_statement = {
    Sid    = "DrDetectionEventArchive"
    Effect = "Allow"
    Action = [
      "events:CreateArchive",
      "events:DescribeArchive",
      "events:UpdateArchive",
      "events:DeleteArchive",
      "events:DescribeEventBus"
    ]
    Resource = [
      "arn:aws:events:ap-northeast-1:249899229305:archive/capstone-dr-detection-archive",
      "arn:aws:events:ap-northeast-1:249899229305:event-bus/default"
    ]
  }

  #==========================================
  # CloudWatch Logs
  #==========================================
  github_actions_dr_detection_log_group_statement = {
    Sid    = "DrDetectionLogGroups"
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
      "arn:aws:logs:ap-northeast-1:249899229305:log-group:/aws/lambda/capstone-dr-primary-health-check",
      "arn:aws:logs:ap-northeast-1:249899229305:log-group:/aws/lambda/capstone-dr-primary-health-check:*",
      "arn:aws:logs:ap-northeast-1:249899229305:log-group:/aws/events/capstone-dr-detection",
      "arn:aws:logs:ap-northeast-1:249899229305:log-group:/aws/events/capstone-dr-detection:*"
    ]
  }

  # Log resource policies are an account-level setting, so they cannot be limited to one ARN.
  github_actions_dr_detection_log_resource_policy_statement = {
    Sid    = "DrDetectionLogResourcePolicy"
    Effect = "Allow"
    Action = [
      "logs:PutResourcePolicy",
      "logs:DescribeResourcePolicies",
      "logs:DeleteResourcePolicy"
    ]
    Resource = "*"
  }

  #==========================================
  # SNS alert topic
  #==========================================
  # No sns:DeleteTopic: deleting the topic would lose the email subscription, which Terraform does not manage,
  # and the dr-promotion runbook sends its approval requests to this topic.
  github_actions_dr_detection_sns_statement = {
    Sid    = "DrDetectionSns"
    Effect = "Allow"
    Action = [
      "sns:CreateTopic",
      "sns:GetTopicAttributes",
      "sns:SetTopicAttributes",
      "sns:ListTagsForResource",
      "sns:TagResource",
      "sns:UntagResource"
    ]
    Resource = "arn:aws:sns:ap-northeast-1:249899229305:Automation-capstone-dr-alerts"
  }
}

resource "aws_iam_policy" "github_actions_capstone_dr_detection_policy" {
  name        = "github-actions-capstone-dr-detection-policy"
  description = "DR outage detection (dr-detection) policies management"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      local.github_actions_dr_detection_state_statement,
      local.github_actions_dr_detection_state_lock_statement,
      local.github_actions_dr_detection_lambda_statement,
      local.github_actions_dr_detection_manage_role_statement,
      local.github_actions_dr_detection_pass_role_statement,
      local.github_actions_dr_detection_scheduler_statement,
      local.github_actions_dr_detection_alarm_statement,
      local.github_actions_dr_detection_composite_alarm_statement,
      local.github_actions_dr_detection_alarm_describe_statement,
      local.github_actions_dr_detection_event_rule_statement,
      local.github_actions_dr_detection_event_archive_statement,
      local.github_actions_dr_detection_log_group_statement,
      local.github_actions_dr_detection_log_resource_policy_statement,
      local.github_actions_dr_detection_sns_statement
    ]
  })
}
