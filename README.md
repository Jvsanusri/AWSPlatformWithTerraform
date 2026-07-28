# AWS-infrastructure-with-Terraform
# Hotel Booking Infrastructure

Terraform infrastructure design + local database reliability project, built for a DevOps technical assessment.

**Stack:** Terraform · AWS (VPC, ALB, ECS/Fargate, RDS) · Docker Compose · PostgreSQL · GitHub Actions · Bash

---

## Overview

This repo has two parts:

1. **Terraform** — a standard `Internet → ALB → ECS/Fargate → RDS` architecture on AWS, split into reusable modules with separate dev and prod environments.
2. **Database** — a local PostgreSQL setup with migrations, realistic seed data, an optimized query with a supporting index, and backup/restore scripts.

No AWS account is needed to review this repo. The Terraform code is validated through `fmt`, `init`, and `plan` — it isn't deployed. The database side runs fully through Docker.

---

## Architecture

```mermaid
flowchart TB
    Internet((Internet)) --> ALB[Application Load Balancer]
    subgraph VPC
        subgraph Public Subnets
            ALB
        end
        subgraph Private Subnets
            ECS[ECS Fargate Service]
            RDS[(RDS PostgreSQL)]
        end
        NAT[NAT Gateway] --> Internet
        ECS --> NAT
    end
    ALB --> ECS
    ECS --> RDS
```

Traffic only enters through the ALB. ECS can only be reached from the ALB. RDS can only be reached from ECS. Nothing else is reachable from the internet.

---

## Folder Structure

```
hotel-booking-infra/
├── terraform/
│   ├── modules/
│   │   ├── network/     # VPC, subnets, NAT, IGW, security groups
│   │   ├── ecs/         # ALB, target group, ECS cluster/task/service, IAM, logs
│   │   └── rds/         # RDS instance + subnet group
│   └── envs/
│       ├── dev/         # smaller, cheaper, no protection
│       └── prod/        # larger, protected, longer retention
├── docker/
│   └── docker-compose.yml
├── sql/
│   ├── migrations/001_create_tables.sql
│   └── seed/001_seed_data.sql
├── scripts/
│   ├── backup.sh
│   └── restore.sh
├── docs/screenshots/
├── .github/workflows/terraform.yml
└── README.md
```

---

## Dev vs Prod

| Setting | Dev | Prod |
|---|---|---|
| RDS instance | `db.t3.micro` | `db.t3.medium` |
| Backup retention | 3 days | 30 days |
| Deletion protection | off | on |
| Multi-AZ | off | on |
| ECS task size | 256 CPU / 512 MB | 512 CPU / 1024 MB |
| Desired tasks | 1 | 2 |

---

## Terraform — Setup & Verification

```bash
cd terraform/envs/dev
terraform fmt -recursive ../../
terraform init -backend=false
terraform validate

export TF_VAR_db_password="dummy-password-for-plan-only"
terraform plan -refresh=false -input=false
```

![Terraform Validate](docs/screenshots/01-terraform-validate.png)
![Terraform Plan](docs/screenshots/02-terraform-plan.png)

Repeat inside `terraform/envs/prod` for the production environment.

---

## Database — Setup & Verification

Start the local database:

```bash
cd docker
docker compose up -d
docker compose ps
```

![Docker Compose Running](docs/screenshots/03-docker-compose.png)

Migrations run automatically on first start. Load seed data manually:

```bash
cd ..
cat sql/seed/001_seed_data.sql | docker exec -i hotel-booking-db psql -U app_admin -d hotel_bookings
```

Expected: `INSERT 0 140` (bookings) and `INSERT 0 249` (events).

---

## Query Optimization

Target query:

```sql
SELECT org_id, status, COUNT(*), SUM(amount)
FROM hotel_bookings
WHERE city = 'delhi' AND created_at >= NOW() - INTERVAL '30 days'
GROUP BY org_id, status;
```

Without an index, Postgres scans every row and checks each one against the filters. With 140 rows that's cheap — with millions of real bookings, it's a full table scan on every dashboard load.

**Fix:** a composite index on `(city, created_at)` — city leads because it's the equality filter, created_at follows as the range filter. This lets Postgres jump straight to Delhi rows, then narrow by date, in one index scan instead of reading the whole table.

```sql
CREATE INDEX idx_hotel_bookings_city_created_at
    ON hotel_bookings (city, created_at);
```

![Query Optimization - Index Scan](docs/screenshots/04-query-optimization.png)

---

## Backup & Restore

```bash
./scripts/backup.sh
```
![Backup Script](docs/screenshots/05-backup.png)

```bash
./scripts/restore.sh backups/<your-backup-file>.sql.gz
```
![Restore Script](docs/screenshots/06-restore.png)

`restore.sh` verifies the row counts after loading the dump, so you can confirm the restore actually worked — no guessing.

---

## GitHub Actions

`.github/workflows/terraform.yml` runs `fmt`, `init -backend=false`, `validate`, and `plan` on every PR touching `terraform/**`, and posts the results as a PR comment. It never needs real AWS credentials — `plan` is allowed to fail without blocking the PR, since actual deployment isn't part of this assessment.

---

## Verification Checklist

| Requirement | Verified |
|---|---|
| VPC, public/private subnets, 3 security groups | ✅ `terraform plan` |
| ECS cluster, task, service | ✅ `terraform plan` |
| RDS, private only | ✅ `publicly_accessible = false` |
| Dev/prod environments | ✅ separate `envs/` folders |
| Docker Compose local DB | ✅ container healthy |
| Migrations + 100+ seed rows | ✅ 140 bookings, 249 events |
| Query optimization + index | ✅ `EXPLAIN ANALYZE` shows index scan |
| Backup / restore scripts | ✅ tested end-to-end |
| GitHub Actions (optional) | ✅ workflow included |

---

## Limitations & Future Improvements

- Single NAT Gateway (not one per AZ) — fine at this scale, would need adjusting for high availability
- No ECS autoscaling configured yet
- Placeholder app container (Nginx) — swap for a real backend image when deploying
- Real deployment would pull `db_password` from AWS Secrets Manager instead of a Terraform variable
