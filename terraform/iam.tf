# ------------------------------------------------------------------
# AWS Academy provides a pre-created "LabRole" with broad
# permissions. 
# ------------------------------------------------------------------
data "aws_iam_role" "lab_role" {
  name = "LabRole"
}
