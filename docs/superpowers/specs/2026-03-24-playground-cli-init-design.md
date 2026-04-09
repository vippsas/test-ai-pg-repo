# playground-cli init — Design Spec

**Date:** 2026-03-24
**Status:** Approved

## Overview

A shell script (`playground-cli.sh`) that scaffolds a new Vipps frontend project in one command. Running `./playground-cli.sh init --<app-name>` produces a fully working project combining the official Vite/React/TypeScript/Tailwind stack with Vipps-specific infrastructure (VippsService CRD, Kustomize overlays, GitHub Actions, Kong, Bicep).

The `skeleton/` directory lives in this repo alongside `playground-cli.sh`. It is created as part of this implementation and contains all Vipps-specific template files. It is the source the script copies from.

## Usage

```bash
# With argument
./playground-cli.sh init my-app-name

# Without argument — prompts for app name
./playground-cli.sh init
> App name: my-app-name
```

Scaffolds into `./my-app-name/` relative to the current working directory.

## What the Script Does

1. Validates `APP_NAME` is provided or prompts for it
2. Runs `npm create vite@6.3.1 <app-name> -- --template react-ts` (pinned version)
3. `cd` into the new directory
4. Installs and configures Tailwind CSS via official commands:
   - `npm install -D tailwindcss postcss autoprefixer`
   - `npx tailwindcss init -p`
   - Patches `tailwind.config.ts` content array to: `["./index.html", "./src/**/*.{ts,tsx}"]`
   - Adds Tailwind directives to `src/index.css` (prepend `@tailwind base; @tailwind components; @tailwind utilities;`)
5. Installs test dependencies: `npm install -D vitest @testing-library/react @testing-library/jest-dom jsdom`
6. Copies Vipps-specific skeleton files from `$(dirname "$0")/skeleton/` into the new project
7. Renames directories containing `__APP_NAME__` (e.g. `manifests/api/kong/__APP_NAME__/` → `manifests/api/kong/my-app-name/`)
8. Renames files containing `__APP_NAME__` in their filename
9. Substitutes `__APP_NAME__` in all copied file contents using `perl -pi -e` (macOS + Linux compatible)
10. Prints completion message with next steps

## Pinned Versions

| Dependency | Pinned Version | Last Verified |
|---|---|---|
| `npm create vite` | `6.3.1` | 2026-03-24 |
| Node (Dockerfile) | `20.19.0-alpine` | 2026-03-24 |

When upgrading, bump the version, test a fresh scaffold, and update the "Last Verified" date.

## Repository Structure

```
playground-cli.sh
skeleton/
  src/
    db/
      schema.ts                        # IndexedDB schema + openDB helper (strict TypeScript)
    test/
      setup.ts                         # @testing-library/jest-dom import
  Dockerfile                           # multi-stage: node:20.19.0-alpine build → nginx:alpine serve
  nginx.conf                           # nginx config: listen on port 8080 (matches VippsService CRD)
  catalog-info.yaml                    # Backstage component registration
  mkdocs.yml                           # MkDocs documentation config
  CODEOWNERS                           # GitHub CODEOWNERS
  manifests/
    k8s/
      base/
        __APP_NAME__-service.yaml      # VippsService CRD manifest
        kustomization.yaml             # references __APP_NAME__ in namespace, commonLabels, resources
        kustomizeconfig/
          vippsservice-image.yaml
          apim-configuration.yaml
        openApiSwagger/
          kustomization.yaml
          swagger.json
      overlays/
        uat/
          kustomization.yaml
          patches.yaml
        mt/
          kustomization.yaml
          patches.yaml
        prod/
          kustomization.yaml
          patches.yaml
    api/
      kong/
        __APP_NAME__/                  # directory renamed during scaffold
          openapi.json
          patches/
            upstream.yaml
          plugins/
            basepath.yaml
  .github/
    workflows/
      build-and-publish.yml            # Docker build → ACR push → deploy to AKS
      infrastructure-deploy.yml        # Bicep deployment to Azure
  infrastructure/
    main.bicep
```

## Skeleton File Details

### `Dockerfile`

Multi-stage build. nginx is configured to listen on port 8080 (to match the VippsService CRD `containerPort: 8080`):

```dockerfile
# Last verified: 2026-03-24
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

### `nginx.conf`

Custom nginx config to serve on port 8080 (required to match VippsService CRD `containerPort: 8080`):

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

This file lives in `skeleton/nginx.conf` and is copied to the project root by the script.

### `src/db/schema.ts`

Typed IndexedDB helper using native browser APIs — no Dexie, no wrappers:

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

### `src/test/setup.ts`

```typescript
import '@testing-library/jest-dom';
```

### VippsService CRD (`__APP_NAME__-service.yaml`)

Uses `kind: VippsService` (Vipps CRD). Probes target `/` on port 80 (nginx, not ASP.NET):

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

Overlays set replicas: uat=1, mt=2, prod=3.

### `manifests/k8s/base/kustomization.yaml`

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

### `catalog-info.yaml`

The following fields use `__APP_NAME__` substitution:
- `metadata.name`
- `metadata.description`
- `metadata.annotations["github.com/project-slug"]` → `vippsas/__APP_NAME__`
- `metadata.annotations["backstage.io/kubernetes-label-selector"]` → `app=__APP_NAME__`
- `spec.system`

The following fields are left as fixed defaults (editable after scaffold):
- `spec.owner` → `team-devex-and-ai-lab`
- `spec.type` → `service`
- `spec.lifecycle` → `experimental`

### `mkdocs.yml`

The following fields use `__APP_NAME__` substitution:
- `site_name` → `__APP_NAME__ documentation`
- `repo_url` → `https://github.com/vippsas/__APP_NAME__/`

### GitHub Actions Workflows

Both workflow files use `__APP_NAME__` substitution for:
- `repo-and-image: vippsas/__APP_NAME__`
- `namespace: __APP_NAME__`
- `service-name: __APP_NAME__`

## Variable Substitution

The script uses `perl -pi -e` for substitution (compatible with both macOS and Linux, unlike `sed -i`):

```bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKELETON_DIR="$SCRIPT_DIR/skeleton"

# Copy skeleton
cp -r "$SKELETON_DIR/." "$TARGET_DIR/"

# Rename __APP_NAME__ directories (deepest first to avoid path issues)
find "$TARGET_DIR" -depth -type d -name "*__APP_NAME__*" | while read -r dir; do
  mv "$dir" "${dir//__APP_NAME__/$APP_NAME}"
done

# Rename __APP_NAME__ files
find "$TARGET_DIR" -type f -name "*__APP_NAME__*" | while read -r f; do
  mv "$f" "${f//__APP_NAME__/$APP_NAME}"
done

# Substitute __APP_NAME__ in file contents
find "$TARGET_DIR" -type f | xargs perl -pi -e "s/__APP_NAME__/$APP_NAME/g"
```

## What Is NOT in the Skeleton

These are generated by official tools and must not be hand-maintained:
- `vite.config.ts` — generated by `npm create vite`
- `tsconfig.json` — generated by `npm create vite`
- `postcss.config.js` — generated by `npx tailwindcss init -p`
- `tailwind.config.ts` — generated by `npx tailwindcss init -p` (content array patched by script)
- `package.json` — generated by `npm create vite`
- `src/main.tsx`, `src/App.tsx` — generated by `npm create vite`
- `index.html` — generated by `npm create vite`

## Success Criteria

- `./playground-cli.sh init my-app` runs without errors in an empty directory
- The scaffolded project runs `npm run dev` successfully
- The scaffolded project runs `npm run build` successfully
- No `__APP_NAME__` strings remain in any file content or filename
- K8s manifests reference the correct app name in all fields
- `kustomize build manifests/k8s/overlays/uat` succeeds on the scaffolded project
- GitHub Actions workflows reference the correct app name
