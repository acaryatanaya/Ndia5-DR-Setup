# ############################
# # OpenSearch snapshot role
# ############################

# data "aws_iam_policy_document" "snapshot_assume_role" {
#   statement {
#     effect  = "Allow"
#     actions = ["sts:AssumeRole"]

#     principals {
#       type        = "Service"
#       identifiers = ["es.amazonaws.com"]
#     }
#   }
# }

# resource "aws_iam_role" "snapshot" {
#   name               = var.snapshot_role_name
#   assume_role_policy = data.aws_iam_policy_document.snapshot_assume_role.json

#   tags = var.tags
# }

# ############################
# # Snapshot S3 permissions
# ############################

# data "aws_iam_policy_document" "snapshot_s3" {
#   statement {
#     sid = "BucketAccess"

#     actions = [
#       "s3:GetBucketLocation",
#       "s3:ListBucket"
#     ]

#     resources = [
#       "arn:aws:s3:::${var.snapshot_bucket_name}"
#     ]
#   }

#   statement {
#     sid = "SnapshotObjectAccess"

#     actions = [
#       "s3:GetObject",
#       "s3:PutObject",
#       "s3:DeleteObject"
#     ]

#     resources = [
#       "arn:aws:s3:::${var.snapshot_bucket_name}/*"
#     ]
#   }
# }

# resource "aws_iam_role_policy" "snapshot_s3" {
#   name   = "${var.snapshot_role_name}-s3-policy"
#   role   = aws_iam_role.snapshot.id
#   policy = data.aws_iam_policy_document.snapshot_s3.json
# }
