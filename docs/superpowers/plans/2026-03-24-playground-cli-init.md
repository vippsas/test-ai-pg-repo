# playground-cli init Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build `playground-cli.sh` + `skeleton/` directory so that `./playground-cli.sh init my-app` scaffolds a complete React/Vite/TypeScript/Tailwind/IndexedDB + VippsService project.

**Architecture:** A bash script that calls `npm create vite` for the React/TS base, then adds Tailwind via official commands, then copies Vipps-specific skeleton files with `__APP_NAME__` variable substitution. The skeleton directory lives alongside the script in this repo.

**Tech Stack:** bash, npm/vite@6.3.1, Tailwind CSS, VippsService CRD (vops.vipps.io/v1), Kustomize, GitHub Actions, nginx, Bicep

---

## File Map

**New files — script:**
- `playground-cli.sh` — main CLI script

**New files — skeleton (templates copied by the script):**
- `skeleton/src/db/schema.ts` — IndexedDB openDB helper
- `skeleton/src/test/setup.ts` — jest-dom import
- `skeleton/Dockerfile` — multi-stage node→nginx build
- `skeleton/nginx.conf` — nginx on port 8080
- `skeleton/catalog-info.yaml` — Backstage component
- `skeleton/mkdocs.yml` — MkDocs config
- `skeleton/CODEOWNERS` — GitHub CODEOWNERS
- `skeleton/manifests/k8s/base/__APP_NAME__-service.yaml` — VippsService CRD
- `skeleton/manifests/k8s/base/kustomization.yaml`
- `skeleton/manifests/k8s/base/kustomizeconfig/vippsservice-image.yaml`
- `skeleton/manifests/k8s/base/kustomizeconfig/apim-configuration.yaml`
- `skeleton/manifests/k8s/base/openApiSwagger/kustomization.yaml`
- `skeleton/manifests/k8s/base/openApiSwagger/swagger.json`
- `skeleton/manifests/k8s/overlays/uat/kustomization.yaml`
- `skeleton/manifests/k8s/overlays/uat/patches.yaml`
- `skeleton/manifests/k8s/overlays/mt/kustomization.yaml`
- `skeleton/manifests/k8s/overlays/mt/patches.yaml`
- `skeleton/manifests/k8s/overlays/prod/kustomization.yaml`
- `skeleton/manifests/k8s/overlays/prod/patches.yaml`
- `skeleton/manifests/api/kong/__APP_NAME__/openapi.json`
- `skeleton/manifests/api/kong/__APP_NAME__/patches/upstream.yaml`
- `skeleton/manifests/api/kong/__APP_NAME__/plugins/basepath.yaml`
- `skeleton/.github/workflows/build-and-publish.yml`
- `skeleton/.github/workflows/infrastructure-deploy.yml`
- `skeleton/infrastructure/main.bicep`

---

## Task 1: Create skeleton source files

**Files:**
- Create: all `skeleton/` files listed above

### Step 1: Create skeleton directory structure

```bash
mkdir -p skeleton/src/db
mkdir -p skeleton/src/test
mkdir -p skeleton/manifests/k8s/base/kustomizeconfig
mkdir -p skeleton/manifests/k8s/base/openApiSwagger
mkdir -p skeleton/manifests/k8s/overlays/uat
mkdir -p skeleton/manifests/k8s/overlays/mt
mkdir -p skeleton/manifests/k8s/overlays/prod
mkdir -p "skeleton/manifests/api/kong/__APP_NAME__/patches"
mkdir -p "skeleton/manifests/api/kong/__APP_NAME__/plugins"
mkdir -p skeleton/.github/workflows
mkdir -p skeleton/infrastructure
```

### Step 2: Create `skeleton/src/db/schema.ts`

```typescript
export interface AppDB extends IDBDatabase {}

export function openDB(name: string, version: number): Promise<IDBDatabase> {
  return new Promise((resolve, reject) => {
    const request = indexedDB.open(name, version);
    request.onupgradeneeded = (_event) => {
      // Define object stores here
    };
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error);
  });
}
```

### Step 3: Create `skeleton/src/test/setup.ts`

```typescript
import '@testing-library/jest-dom';
```

### Step 4: Create `skeleton/Dockerfile`

```dockerfile
# Last verified: 2026-03-24. Bump node version here AND in pinned versions comment in playground-cli.sh when upgrading.
FROM node:20.19.0-alpine AS build
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build

FROM nginx:alpine AS serve
COPY --from=build /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 8080
CMD ["nginx", "-g", "daemon off;"]
```

### Step 5: Create `skeleton/nginx.conf`

```nginx
server {
    listen 8080;
    server_name _;
    root /usr/share/nginx/html;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }
}
```

### Step 6: Create `skeleton/catalog-info.yaml`

```yaml
# Visit the docs for a full walkthrough of this file
# https://vippstech.no/docs/default/component/vipps-backstage
apiVersion: backstage.io/v1alpha1
kind: Component
metadata:
  name: __APP_NAME__
  description: this is __APP_NAME__
  annotations:
    backstage.io/techdocs-ref: dir:.
    backstage.io/kubernetes-label-selector: 'app=__APP_NAME__'
    github.com/project-slug: 'vippsas/__APP_NAME__'
spec:
  type: service
  lifecycle: experimental
  owner: team-devex-and-ai-lab  # update to your team
  system: __APP_NAME__
```

### Step 7: Create `skeleton/mkdocs.yml`

```yaml
site_name: "__APP_NAME__ documentation"
repo_url: https://github.com/vippsas/__APP_NAME__/
edit_uri: edit/main/docs/
nav:
  - 'Home': ./
plugins:
  - techdocs-core
markdown_extensions:
  - pymdownx.emoji:
      emoji_index: !!python/name:materialx.emoji.twemoji
      emoji_generator: !!python/name:materialx.emoji.to_svg
```

### Step 8: Create `skeleton/CODEOWNERS`

```
* @vippsas/team-devex-and-ai-lab  # update to your team
```

### Step 9: Create `skeleton/manifests/k8s/base/__APP_NAME__-service.yaml`

```yaml
apiVersion: vops.vipps.io/v1
kind: VippsService
metadata:
  name: __APP_NAME__
spec:
  aadpodidbinding: __APP_NAME__
  container:
    image: patched-by:kustomize
    ports:
      - name: application
        containerPort: 8080
    resources:
      requests:
        cpu: "200m"
        memory: "60Mi"
      limits:
        cpu: "300m"
        memory: "60Mi"
    securityContext:
      runAsUser: 65534
    livenessProbe:
      httpGet:
        path: /
        port: 8080
      initialDelaySeconds: 5
      timeoutSeconds: 5
      periodSeconds: 5
    readinessProbe:
      httpGet:
        path: /
        port: 8080
      initialDelaySeconds: 5
      timeoutSeconds: 5
      periodSeconds: 30
  service:
    port: 80
    targetPort: application
```

### Step 10: Create `skeleton/manifests/k8s/base/kustomization.yaml`

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

namespace: __APP_NAME__

commonLabels:
  aadpodidbinding: __APP_NAME__

resources:
  - __APP_NAME__-service.yaml
  # - openApiSwagger/

configurations:
  - kustomizeconfig/vippsservice-image.yaml
  # - kustomizeconfig/apim-configuration.yaml
```

### Step 11: Create kustomizeconfig files

`skeleton/manifests/k8s/base/kustomizeconfig/vippsservice-image.yaml`:
```yaml
# Kustomize needs information about how to search for
# and replace the image value for a VippsService.
images:
  - path: spec/container/image
    kind: VippsService
```

`skeleton/manifests/k8s/base/kustomizeconfig/apim-configuration.yaml`:
```yaml
# Kustomize needs information about how to search for
# and replace the config map containing your open api configuration.
nameReference:
  - kind: ConfigMap
    fieldSpecs:
      - kind: VippsService
        path: spec/ingress/apim/apiConfig
```

### Step 12: Create openApiSwagger files

`skeleton/manifests/k8s/base/openApiSwagger/kustomization.yaml`:
```yaml
configMapGenerator:
  - name: __APP_NAME__
    files:
      - swagger.json
```

`skeleton/manifests/k8s/base/openApiSwagger/swagger.json`:
```json
{
  "openapi": "3.0.1",
  "info": {
    "title": "__APP_NAME__",
    "version": "1.0"
  },
  "paths": {
    "/": {
      "get": {
        "tags": ["__APP_NAME__"],
        "operationId": "Hello",
        "responses": {
          "200": {
            "description": "Success",
            "content": {
              "text/plain": {
                "schema": { "type": "string" }
              }
            }
          }
        }
      }
    }
  },
  "components": {}
}
```

### Step 13: Create overlay files

`skeleton/manifests/k8s/overlays/uat/kustomization.yaml` (identical for mt and prod — only resources path differs, but all three point to `../../base`):
```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - ../../base

patchesStrategicMerge:
  - patches.yaml
```

`skeleton/manifests/k8s/overlays/uat/patches.yaml`:
```yaml
apiVersion: vops.vipps.io/v1
kind: VippsService
metadata:
  name: __APP_NAME__
spec:
  replicas: 1
  container:
    env:
      - name: LOG_LEVEL
        value: "Debug"
```

`skeleton/manifests/k8s/overlays/mt/patches.yaml`:
```yaml
apiVersion: vops.vipps.io/v1
kind: VippsService
metadata:
  name: __APP_NAME__
spec:
  replicas: 2
  container:
    env:
      - name: LOG_LEVEL
        value: "Information"
```

`skeleton/manifests/k8s/overlays/prod/patches.yaml`:
```yaml
apiVersion: vops.vipps.io/v1
kind: VippsService
metadata:
  name: __APP_NAME__
spec:
  replicas: 3
  container:
    env:
      - name: LOG_LEVEL
        value: "Warning"
```

`skeleton/manifests/k8s/overlays/mt/kustomization.yaml` (identical to uat):
```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - ../../base

patchesStrategicMerge:
  - patches.yaml
```

`skeleton/manifests/k8s/overlays/prod/kustomization.yaml` (identical to uat):
```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - ../../base

patchesStrategicMerge:
  - patches.yaml
```

### Step 14: Create Kong config files

`skeleton/manifests/api/kong/__APP_NAME__/openapi.json`:
```json
{
  "openapi": "3.0.1",
  "info": {
    "title": "__APP_NAME__",
    "version": "1.0"
  },
  "paths": {
    "/": {
      "get": {
        "tags": ["__APP_NAME__"],
        "operationId": "Hello",
        "responses": {
          "200": {
            "description": "Success",
            "content": {
              "text/plain": {
                "schema": { "type": "string" }
              }
            }
          }
        }
      }
    }
  },
  "components": {}
}
```

`skeleton/manifests/api/kong/__APP_NAME__/patches/upstream.yaml`:
```yaml
_format_version: "3.0"
patches:
  - selectors:
      - $.services[*]
    values:
      host: __APP_NAME__.__APP_NAME__.svc.cluster.local
      port: 80
      protocol: http
```

`skeleton/manifests/api/kong/__APP_NAME__/plugins/basepath.yaml`:
```yaml
add-plugins:
  - selectors:
      - $.services[*]
    overwrite: false
    plugins:
      - name: request-transformer-advanced
        config:
          replace:
            uri: /$(uri_captures['route'])
        enabled: true
        protocols:
          - http
          - https
```

### Step 15: Create GitHub Actions workflows

`skeleton/.github/workflows/build-and-publish.yml`:
```yaml
name: Build and publish VippsService

on:
  # push:
  #   branches:
  #     - main
  workflow_dispatch:

permissions:
  contents: read
  id-token: write

jobs:
  build-and-push-to-acr:
    name: Build and push to ACR
    runs-on: ubuntu-22.04
    environment: push-to-acr
    steps:
      - name: Checkout repository
        uses: actions/checkout@v5

      - name: Build and push Docker image to ACR
        uses: vippsas/vce-actions/build-push@v1
        id: push
        with:
          azure-client-id: ${{ vars.BUILD_WORKFLOW_CLIENT_ID }}
          repo-and-image: vippsas/__APP_NAME__
          push: true

      - name: Generate VippsService manifest
        run: |
          cd manifests/k8s/base && kustomize edit set image patched-by="${{ steps.push.outputs.recommended_tag }}"

      - name: Upload manifest artifact
        uses: actions/upload-artifact@v4
        with:
          name: kustomization
          path: ./manifests/k8s
          if-no-files-found: error

  deploy-vippsservice:
    name: Deploy VippsService
    uses: vippsas/vce-deploy-service/.github/workflows/deploy-service.yml@v5
    needs: build-and-push-to-acr
    secrets: inherit
    with:
      namespace: __APP_NAME__
      service-name: __APP_NAME__
      environments: 'uat'
```

`skeleton/.github/workflows/infrastructure-deploy.yml`:
```yaml
name: 'Infrastructure deploy'

on:
  workflow_dispatch:
  # push:
  #   branches:
  #     - main

permissions:
  contents: read
  id-token: write

jobs:
  deploy-to-uat:
    runs-on: ubuntu-latest
    name: 'Deploy UAT infrastructure'
    env:
      resourceGroupName: rg-__APP_NAME__-uat
    environment: uat
    steps:
      - name: Checkout repository
        uses: actions/checkout@v5

      - name: Azure login
        uses: azure/login@v2
        with:
          client-id: ${{ vars.WORKFLOW_CLIENT_ID }}
          tenant-id: ${{ vars.AZURE_TENANT_ID }}
          subscription-id: ${{ vars.UAT_SUBSCRIPTION_ID }}

      - name: Check that resource group exists
        uses: azure/CLI@v2
        with:
          azcliversion: latest
          inlineScript: |
            az group show --resource-group $resourceGroupName

      - name: 'Deploy Bicep to resource group'
        uses: azure/arm-deploy@v2
        with:
          deploymentName: 'deploy-uat'
          resourceGroupName: ${{ env.resourceGroupName }}
          template: 'infrastructure/main.bicep'
```

### Step 16: Create `skeleton/infrastructure/main.bicep`

```bicep
// Example Bicep file. Update or delete if you do not need Azure resources.
// See https://vippstech.no/docs/default/Component/azure-templates

param storageAccountName string = take('str${uniqueString(resourceGroup().id)}', 20)
param resourceLocation string = resourceGroup().location
param date string = utcNow('yyyy-MM-dd')

var tags = {
  owner: 'team-devex-and-ai-lab'  // update to your team
  'last-review': date
  environment: 'test'
  'personal-data': 'no'
  repo: 'https://github.com/vippsas/__APP_NAME__'
}

module myStorage 'br:acrvippsakscmn.azurecr.io/vipps/vce/modules/vipps-storage:2022-06-29' = {
  name: toLower(storageAccountName)
  params: {
    location: resourceLocation
    env: 'uat'
    tags: tags
  }
}
```

### Step 17: Verify skeleton structure

```bash
find skeleton -type f | sort
```

Expected output (25 files):
```
skeleton/.github/workflows/build-and-publish.yml
skeleton/.github/workflows/infrastructure-deploy.yml
skeleton/Dockerfile
skeleton/CODEOWNERS
skeleton/catalog-info.yaml
skeleton/infrastructure/main.bicep
skeleton/manifests/api/kong/__APP_NAME__/openapi.json
skeleton/manifests/api/kong/__APP_NAME__/patches/upstream.yaml
skeleton/manifests/api/kong/__APP_NAME__/plugins/basepath.yaml
skeleton/manifests/k8s/base/__APP_NAME__-service.yaml
skeleton/manifests/k8s/base/kustomization.yaml
skeleton/manifests/k8s/base/kustomizeconfig/apim-configuration.yaml
skeleton/manifests/k8s/base/kustomizeconfig/vippsservice-image.yaml
skeleton/manifests/k8s/base/openApiSwagger/kustomization.yaml
skeleton/manifests/k8s/base/openApiSwagger/swagger.json
skeleton/manifests/k8s/overlays/mt/kustomization.yaml
skeleton/manifests/k8s/overlays/mt/patches.yaml
skeleton/manifests/k8s/overlays/prod/kustomization.yaml
skeleton/manifests/k8s/overlays/prod/patches.yaml
skeleton/manifests/k8s/overlays/uat/kustomization.yaml
skeleton/manifests/k8s/overlays/uat/patches.yaml
skeleton/mkdocs.yml
skeleton/nginx.conf
skeleton/src/db/schema.ts
skeleton/src/test/setup.ts
```

### Step 18: Commit skeleton

```bash
git add skeleton/
git commit -m "feat: add playground-cli skeleton template files"
```

---

## Task 2: Write `playground-cli.sh`

**Files:**
- Create: `playground-cli.sh`

### Step 1: Write the script

```bash
#!/usr/bin/env bash
# playground-cli.sh — scaffold a new Vipps frontend project
# Pinned versions (last verified 2026-03-24):
#   vite: 6.3.1
#   node (Dockerfile): 20.19.0-alpine
# To upgrade: bump version, test scaffold end-to-end, update date above.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKELETON_DIR="$SCRIPT_DIR/skeleton"

usage() {
  echo "Usage: $0 init <app-name>"
  echo "       $0 init          (prompts for app name)"
  exit 1
}

cmd="${1:-}"
if [[ "$cmd" != "init" ]]; then
  usage
fi

APP_NAME="${2:-}"
if [[ -z "$APP_NAME" ]]; then
  read -r -p "App name: " APP_NAME
fi

if [[ -z "$APP_NAME" ]]; then
  echo "Error: app name is required" >&2
  exit 1
fi

if [[ ! "$APP_NAME" =~ ^[a-z][a-z0-9]*(-[a-z0-9]+)*$ ]]; then
  echo "Error: app name must be lowercase, start with a letter, and contain only letters, numbers, and hyphens (e.g. my-app)" >&2
  exit 1
fi

TARGET_DIR="$(pwd)/$APP_NAME"

if [[ -e "$TARGET_DIR" ]]; then
  echo "Error: '$TARGET_DIR' already exists" >&2
  exit 1
fi

echo "Scaffolding $APP_NAME..."

# Step 1: Vite + React + TypeScript (pinned)
npm create "vite@6.3.1" "$APP_NAME" -- --template react-ts

cd "$TARGET_DIR"

# Step 2: Tailwind CSS (official setup)
npm install -D tailwindcss postcss autoprefixer
npx tailwindcss init -p

# Patch tailwind.config.ts content array
perl -pi -e 's|content: \[\]|content: ["./index.html", "./src/**/*.{ts,tsx}"]|' tailwind.config.ts

# Add Tailwind directives to src/index.css
{
  printf '@tailwind base;\n@tailwind components;\n@tailwind utilities;\n\n'
  cat src/index.css
} > src/index.css.tmp && mv src/index.css.tmp src/index.css

# Step 3: Test dependencies
npm install -D vitest @testing-library/react @testing-library/jest-dom jsdom

# Step 4: Copy Vipps-specific skeleton files
cp -r "$SKELETON_DIR/." .

# Step 5: Rename __APP_NAME__ directories (deepest first)
find . -depth -type d -name "*__APP_NAME__*" | while read -r dir; do
  mv "$dir" "${dir//__APP_NAME__/$APP_NAME}"
done

# Step 6: Rename __APP_NAME__ files
find . -type f -name "*__APP_NAME__*" | while read -r f; do
  mv "$f" "${f//__APP_NAME__/$APP_NAME}"
done

# Step 7: Substitute __APP_NAME__ in file contents
find . -type f | xargs perl -pi -e "s/__APP_NAME__/$APP_NAME/g"

echo ""
echo "Done! Your project is ready at ./$APP_NAME"
echo ""
echo "Next steps:"
echo "  cd $APP_NAME"
echo "  npm install"
echo "  npm run dev"
```

### Step 2: Make it executable

```bash
chmod +x playground-cli.sh
```

### Step 3: Commit

```bash
git add playground-cli.sh
git commit -m "feat: add playground-cli.sh init command"
```

---

## Task 3: Smoke test the scaffold

**Goal:** Verify the scaffold produces a working project end-to-end.

### Step 1: Run the scaffold into a temp directory

```bash
cd /tmp
/path/to/vippsi-ai-playground/playground-cli.sh init smoke-test-app
```

Expected: no errors, `smoke-test-app/` directory created.

### Step 2: Verify no `__APP_NAME__` remains

```bash
grep -r '__APP_NAME__' /tmp/smoke-test-app/ && echo "FAIL: placeholder found" || echo "PASS: no placeholders"
```

Expected: `PASS: no placeholders`

### Step 3: Verify app name is substituted correctly in key files

```bash
grep 'smoke-test-app' /tmp/smoke-test-app/manifests/k8s/base/kustomization.yaml
grep 'smoke-test-app' /tmp/smoke-test-app/.github/workflows/build-and-publish.yml
grep 'smoke-test-app' /tmp/smoke-test-app/catalog-info.yaml
```

Expected: each grep returns matching lines with `smoke-test-app`.

### Step 4: Verify Vite dev server starts

```bash
cd /tmp/smoke-test-app
npm install
npm run build
```

Expected: build completes with no TypeScript errors.

### Step 5: Verify no leftover `__APP_NAME__` in any filename

```bash
find /tmp/smoke-test-app -name '*__APP_NAME__*' && echo "FAIL" || echo "PASS"
```

Expected: `PASS`

### Step 6: Verify kustomize manifests build (requires `kustomize` installed)

```bash
kustomize build /tmp/smoke-test-app/manifests/k8s/overlays/uat
```

Expected: YAML output with no errors. If kustomize is not installed: `brew install kustomize`.

### Step 7: Clean up

```bash
rm -rf /tmp/smoke-test-app
```

### Step 7: Commit smoke test passing note + update README if one exists

```bash
# No test file needed — the success criteria are manual.
# If a README.md exists at repo root, add a Usage section:
git add .
git commit -m "test: verify playground-cli scaffold smoke test passes"
```

---

## Task 4: Add usage docs to repo root

**Files:**
- Modify: existing `README.md` or note in commit message if none exists

### Step 1: Check if README exists

```bash
ls README.md 2>/dev/null && echo "exists" || echo "missing"
```

### Step 2: If no README, skip. If README exists, add a section:

```markdown
## playground-cli

Scaffold a new Vipps frontend project (React + Vite + TypeScript + Tailwind + IndexedDB + VippsService):

```bash
./playground-cli.sh init my-app-name
```

This creates `./my-app-name/` with the full stack configured and ready to develop.
```

### Step 3: Commit

```bash
git add README.md
git commit -m "docs: add playground-cli usage to README"
```
