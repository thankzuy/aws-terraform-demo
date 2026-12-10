# AWS + Terraform demo: a containerized app on ECS Fargate, built entirely as code

[![Deploy](https://github.com/thankzuy/aws-terraform-demo/actions/workflows/deploy.yml/badge.svg)](https://github.com/thankzuy/aws-terraform-demo/actions/workflows/deploy.yml)

A small web app with a PostgreSQL database, running on AWS. Every piece of
infrastructure is written in Terraform and deployed by GitHub Actions: pull
requests show a plan of what would change, merging deploys to staging, and
production follows after an approval.

It's the same app as [deploy-demo](https://github.com/thankzuy/deploy-demo),
which runs it on a single small server. Together they cover both ends: a
cheap VPS and a scalable AWS setup.

## What it shows

| Area | What's included |
|---|---|
| Infrastructure as code | All of it in Terraform: reusable modules, one stack for staging and production, state in S3 with locking |
| Containers | ECS Fargate on ARM64 (Graviton), rolling deploys with automatic rollback, CPU-based auto scaling |
| Networking | VPC across two availability zones, private database subnets, load balancer, optional HTTPS with a free certificate |
| Database | RDS PostgreSQL: encrypted, TLS-only, daily backups, password never stored in Terraform state |
| CI/CD | Tests, format and validity checks and a security scan on every pull request; plans posted as comments; staging → approval → production |
| Security | No AWS keys in GitHub (OIDC); read-only role for pull requests; a deploy role that can't create roles beyond a permissions boundary |
| Operations | CloudWatch alarms by email, an account budget alarm, one-click destroy |

## How it fits together

```mermaid
flowchart LR
    subgraph gh [GitHub Actions]
        direction TB
        pr[Pull request:<br/>tests, scan, plan]
        build[Merge to main:<br/>build image] --> stg[Staging:<br/>apply + smoke test] --> approve{{Approval}} --> prod[Production:<br/>apply + smoke test]
    end
    gh -->|OIDC: short-lived credentials| aws
    subgraph aws [AWS account]
        ecr[(ECR:<br/>app images)]
        subgraph vpc [VPC in two availability zones]
            alb[Load balancer] --> ecs[ECS Fargate tasks] --> rds[(RDS PostgreSQL)]
        end
        secret[Secrets Manager:<br/>database password] -.-> ecs
        alarms[CloudWatch alarms] -.-> email[Email]
    end
    visitors[Visitors] --> alb
```

## Repository layout

```
app/, tests/, Dockerfile     The app (reads PostgreSQL's standard PG* variables)
infra/bootstrap/             One-time account setup, run in AWS CloudShell
infra/modules/network/       VPC, subnets and routing
infra/modules/database/      RDS PostgreSQL and its password
infra/modules/service/       Load balancer, ECS, HTTPS, IAM roles, auto scaling
infra/stack/                 One environment: the three modules plus alarms
infra/envs/                  Sizes for staging and production
.github/workflows/           ci, plan, deploy, deploy-environment, destroy
```

## What it costs

Approximate on-demand prices in us-east-1. You pay only while an environment
exists.

| Part | Per hour | Per month, left running |
|---|---|---|
| Load balancer, including its two public IPs | $0.033 | $24 |
| RDS PostgreSQL db.t4g.micro with 20 GB | $0.019 | $14 |
| One app task (0.25 vCPU, 0.5 GB, ARM64) with its public IP | $0.015 | $11 |
| Secret, alarms, logs, image registry | | $2 |

Staging comes to about **$50 a month** and production, with two tasks, about
$62. Running staging for a three-hour demo costs about 20 cents. Create an
environment, take your screenshots, then destroy it.

## Set it up in your own AWS account

**1. Bootstrap the account** (once, about 5 minutes). In the AWS Console, pick
your region, open **CloudShell** (the `>_` icon), and run:

```bash
git clone https://github.com/YOUR-USER/aws-terraform-demo.git
cd aws-terraform-demo
bash infra/bootstrap/bootstrap.sh YOUR-USER/aws-terraform-demo you@example.com
```

It installs Terraform, creates the state bucket, shows a plan and asks for
`yes`. Then it creates the GitHub login, two roles, the image registry, an
alerts topic and a $20 monthly budget alarm, and prints the values for the
next step. Click the link in the "AWS Notification - Subscription
Confirmation" email to get alarm emails.

**2. Configure GitHub** (repository → Settings):
- **Secrets and variables → Actions → Variables:** add `AWS_REGION`,
  `TF_STATE_BUCKET`, `AWS_PLAN_ROLE_ARN` and `AWS_DEPLOY_ROLE_ARN` with the
  printed values.
- **Environments:** create `staging` and `production`. On `production`, add
  yourself as a required reviewer.

**3. Deploy.** Add the variable `AWS_ENABLED` = `true`, then run **Actions →
Deploy → Run workflow**. The first deploy takes about 15 minutes, most of it
creating the database. The run summary links to the live app.

**4. Destroy when you're done.** Run **Actions → Destroy → Run workflow**,
choose the environment and type its name again. Set `AWS_ENABLED` to `false`
so the next push doesn't create it again.

**Another region:** the subnets go in the region's zones a and b. If your
account lacks one of them, the plan says so; set `availability_zones` in
`infra/envs/*.tfvars` to two zones it has.

**Optional HTTPS:** if you have a domain in a Route 53 hosted zone, uncomment
`domain_name` and `route53_zone_name` in `infra/envs/*.tfvars`. Terraform then
requests a free certificate, redirects HTTP to HTTPS and points the domain at
the load balancer.

## How a change reaches production

1. **Pull request:** CI runs the app tests, `terraform fmt` and `validate`,
   and a Checkov security scan. Terraform plans for both environments are
   posted as comments, made with the read-only role.
2. **Merge to main:** the image is built for ARM64, tagged with the commit
   (`sha-1a2b3c4`) and pushed to ECR. Terraform applies staging, and a smoke
   test checks that `/health` reports the new version.
3. **Approval:** after you approve the `production` deployment in GitHub,
   production gets the same image.
4. **If a release is broken:** ECS sees the new tasks failing their health
   checks and rolls back to the previous version. The smoke test then finds
   the old version, so the run fails and you know.

## Design decisions

- **One stack, two settings files.** Staging and production run the same code
  and differ only in `envs/*.tfvars`, so they can't drift apart.
- **No secrets in Terraform state.** The database password is generated during
  apply and written straight to RDS and Secrets Manager, using ephemeral values
  and write-only arguments (Terraform 1.11+). Anyone who can read the state
  still can't read the password.
- **No AWS keys in GitHub.** GitHub Actions gets short-lived credentials through
  OIDC. Pull requests can only use a read-only role. The deploy role accepts
  only the main branch and the two environments.
- **Your email address stays out of GitHub.** Alarms go to an SNS topic made
  by the bootstrap, so the address isn't in the code, the repository settings
  or the public Actions logs.
- **The pipeline can't escalate its own access.** The deploy role can create IAM
  roles only if they carry a permissions boundary that allows pulling the image,
  writing logs and reading the app's secrets, nothing more.
- **No NAT gateway.** It would cost about $32 a month. The containers get
  public IPs instead, and their security group accepts traffic only from the
  load balancer. Private subnets with a NAT gateway or VPC endpoints are the
  production upgrade.
- **ARM64 everywhere.** Graviton Fargate is about 20% cheaper. The image is
  built on GitHub's ARM runners, without emulation.
- **Immutable image tags.** Each commit's image keeps its tag forever, so a
  version name always means the same code.
- **Security findings are fixed or explained.** Each `#checkov:skip` comment
  says why that check doesn't apply to a demo, and what production would do.

## Remove everything

Destroy both environments with the Destroy workflow first. Then, in CloudShell:

```bash
export PATH="$HOME/bin:$PATH"
cd aws-terraform-demo/infra/bootstrap
terraform destroy -var region=$AWS_REGION -var github_repository=YOUR-USER/aws-terraform-demo -var alert_email=you@example.com
```

The state bucket stays; it costs a few cents a month. Delete it from the S3
console if you no longer need it.

## Possible next steps

- Private subnets for the containers, with VPC endpoints
- Multi-AZ database and deletion protection in production
- AWS WAF, load balancer access logs and VPC flow logs
- Database migrations as a one-off ECS task before each deploy
- Separate AWS accounts for staging and production
