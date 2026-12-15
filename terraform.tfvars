# Terraform loads terraform.tfvars automatically.

region      = "ap-south-2" # Hyderabad
project     = "Ndia5"
environment = "DR"

vpc_id = "vpc-022fe7aef0ac46dfb"

platform_codebuild_security_group_id = "sg-013350a64710b2203"

platform_codebuild_role_arn = "arn:aws:iam::074235798563:role/service-role/codebuild-Ndia5-DR-EKS-Platform-Build-service-role"

# ---------- Subnets: one setting per resource ----------
bastion_subnet_id = "subnet-02f2d55a30e7e72c8"
eks_subnet_ids = [
  "subnet-03ee15f47db2deca5",
  "subnet-05422a5e8920e74f1",
  "subnet-09f221c48d696cec2",
]

# ---------- Security groups: one setting per resource ----------
bastion_ssh_allowed_cidrs = ["10.220.1.6/32"]

# ---------- Existing services (replace with your real names) ----------
rds_replica_identifier = "ndia5-postgresql-db-prod-hyd-read-replica"
ecr_repository_names = [
  "ndia5/backend-prod",
  "ndia5/frontend-prod",
  "ndia5/report-scheduler-prod",
  "ndia5/transaction-scheduler-prod"
]

allow_bastion_to_rds = false # true = add a rule to the RDS security group for the bastion

# ---------- Bastion (Ubuntu 22.04) ----------
bastion_instance_type    = "t3.medium"
bastion_root_volume_size = 30


enable_ebs_encryption_by_default = true

# ---------- EKS: private endpoint only (no public access) ----------

create_eks               = true
eks_version              = "1.35"
eks_admin_principal_arns = ["arn:aws:iam::074235798563:user/Saurabh_Sawarkar", "arn:aws:iam::074235798563:user/Tejas_Dane"]
eks_node_group_name      = "eks-node-group"
eks_node_instance_types  = ["t3.medium"]
eks_node_capacity_type   = "ON_DEMAND"
eks_node_disk_size       = 80

# Initial capacity. Cluster Autoscaler will manage desired capacity later.
eks_node_min_size     = 1
eks_node_desired_size = 1
eks_node_max_size     = 3

eks_addons = {
  "vpc-cni"                = {}
  "coredns"                = {}
  "kube-proxy"             = {}
  "aws-ebs-csi-driver"     = {}
  "eks-pod-identity-agent" = {}
  "metrics-server"         = {}

  "fluent-bit" = {
    addon_version = "v5.2.1-eksbuild.1"

    configuration_values = <<-EOT
      kind: DaemonSet
      logLevel: info

      rbac:
        nodeAccess: true
        eventsAccess: false

      resources:
        requests:
          cpu: 100m
          memory: 128Mi
        limits:
          memory: 512Mi

      config:
        service: |
          [SERVICE]
              Flush                     1
              Daemon                    Off
              Log_Level                 info
              Parsers_File              /fluent-bit/etc/parsers.conf
              HTTP_Server               On
              HTTP_Listen               0.0.0.0
              HTTP_PORT                 2020
              storage.path              /var/lib/fluent-bit/storage
              storage.sync              normal
              storage.checksum          off
              storage.backlog.mem_limit 50M

        inputs: |
          [INPUT]
              Name                tail
              Tag                 kube.*
              Path                /var/log/containers/*.log
              Parser              cri
              DB                  /var/lib/fluent-bit/tail/pos.db
              DB.Sync             Normal
              Read_from_Head      On
              Refresh_Interval    5
              Rotate_Wait         30
              Skip_Long_Lines     On
              storage.type        filesystem
              Mem_Buf_Limit       50MB

        filters: |
          [FILTER]
              Name                kubernetes
              Match               kube.*
              Kube_Tag_Prefix     kube.var.log.containers.
              Merge_Log           On
              Keep_Log            On
              Labels              Off
              Annotations         Off

          [FILTER]
              Name                rewrite_tag
              Match               kube.*
              Rule                $kubernetes['namespace_name'] ^(.+)$ $1 false
              Emitter_Name        namespace_rewriter
              Emitter_Storage.type filesystem

        outputs: |
          [OUTPUT]
              Name                    s3
              Match                   *
              bucket                  ndia5-dr-opensearch-logs-backup
              region                  ap-south-2
              total_file_size         50M
              upload_timeout          5m
              use_put_object          On
              compression             gzip
              format                  json_lines
              content_type            application/json
              retry_limit             5
              retry_exhausted_action  quarantine
              preserve_data_ordering  On
              store_dir               /var/lib/fluent-bit/s3
              store_dir_limit_size    5G
              s3_key_format           /eks-logs/cluster=Ndia5-DR-eks/region=ap-south-2/namespace=$TAG/year=%Y/month=%m/day=%d/hour=%H/%M-%S-$UUID.json.gz

      extraVolumes:
        - name: fluent-bit-tail
          hostPath:
            path: /var/lib/fluent-bit/tail
            type: DirectoryOrCreate
        
        - name: fluent-bit-storage
          hostPath:
            path: /var/lib/fluent-bit/storage
            type: DirectoryOrCreate

        - name: fluent-bit-s3
          hostPath:
            path: /var/lib/fluent-bit/s3
            type: DirectoryOrCreate

      extraVolumeMounts:
        - name: fluent-bit-tail
          mountPath: /var/lib/fluent-bit/tail

        - name: fluent-bit-storage
          mountPath: /var/lib/fluent-bit/storage

        - name: fluent-bit-s3
          mountPath: /var/lib/fluent-bit/s3
    EOT
  }
}

nlb_subnet_mappings = [
  {
    subnet_id     = "subnet-0921a69d79f3c5adf"
    allocation_id = "eipalloc-0d5cf3ee825c6d1a8"
  },
  {
    subnet_id     = "subnet-07f68f15052acf0eb"
    allocation_id = "eipalloc-05718f7309bc6b729"
  }
]

############################################
# Application Service Account Configurations
############################################
application_irsa_roles = {
  backend-s3 = {
    namespace       = "ndia5"
    service_account = "eks-s3-access-sa"

    policy_arns = [
      "arn:aws:iam::aws:policy/AmazonS3FullAccess"
    ]
  }
}

# # ---------- OpenSearch DR ----------

# # Existing private OpenSearch subnet in ap-south-2a.
# opensearch_subnet_id = "subnet-07ff45d4e387a3e2e"

# opensearch_master_user_name = "ndia5admin"

# opensearch_snapshot_bucket_name = "ndia5-dr-opensearch-logs-backup"

############################################
# Amazon ElastiCache Serverless - Valkey
############################################

valkey_name = "ndia5-dr-valkey"

valkey_engine_version = "9"

valkey_user_name = "ndia5-dr-admin"

valkey_user_group_id = "ndia5-dr-valkey-app-users"

valkey_access_string = "on ~* resetchannels &* -@all +@read +@write +@connection +@keyspace -@admin -@dangerous +subscribe +psubscribe +unsubscribe +punsubscribe +publish +ssubscribe +sunsubscribe +spublish"

valkey_user_password_version = 1

# Serverless capacity limits
valkey_max_storage_gb      = 10
valkey_max_ecpu_per_second = 5000

# Backup configuration
valkey_snapshot_retention_days = 7
valkey_daily_snapshot_time     = "01:00"
