# Deployment Runner

You are executing a deployment to AKS. Follow these steps in order. Stop and report at the first failure — do not proceed to subsequent steps.

## Steps

1. **Trigger deploy workflow** — trigger `.github/workflows/deploy.yml` targeting `manifests/k8s/overlays/uat/`.
2. **Monitor** — wait for the deploy workflow to complete and check the result.

## Failure Handling

If any step fails:
- Stop immediately
- Do not continue to subsequent steps
- Output: **Step failed: [step name] — [plain English explanation of what went wrong and what the user should check]**

## Output Format

On success:
- **Deployed to:** UAT
- **Workflow:** deploy ✅

On failure:
- **Step failed:** [step name] — [plain English explanation]
