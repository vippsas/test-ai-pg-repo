# vippsi-ai-playground

## playground-cli

Scaffold a new Vipps frontend project (React + Vite + TypeScript + Tailwind + IndexedDB + VippsService):

```bash
./playground-cli.sh init my-app-name
```

This creates `./my-app-name/` with the full stack configured and ready to develop.

### What you get

- **React 18 + Vite** (TypeScript strict mode)
- **Tailwind CSS** configured
- **IndexedDB** schema helper (`src/db/schema.ts`)
- **Vitest + React Testing Library** set up
- **Dockerfile** — multi-stage build, nginx on port 8080
- **VippsService CRD** + Kustomize overlays (uat / mt / prod)
- **GitHub Actions** — build + publish to ACR, infrastructure deploy
- **Kong API gateway** config skeleton
- **Bicep** infrastructure template
- **Backstage** `catalog-info.yaml`

### Next steps after scaffold

```bash
cd my-app-name
npm run dev
```
