## Session Title: Debugging `ImagePullBackOff` (401 Unauthorized) in the CD pipeline

### Prompt

We pasted the failing GitHub Actions output (`rollout status` timed out) and the `kubectl get pods` output showing `ImagePullBackOff`. Then we asked: "So where is the issue coming from exactly?"

### AI Response

The AI read the pod events, saw the registry returning `401 Unauthorized`, and diagnosed a bad pull credential for DigitalOcean Container Registry (DOCR). It first guessed the credential had expired. It had us regenerate the `registry-pull` secret and patch the default ServiceAccount. It then proposed adding a CD step that refreshes the credential on every deploy.

### What the Team Did With It

- **Useful:** It located the problem in the registry credential, not in the manifests or the image. It also explained that Kubernetes copies `imagePullSecrets` into a pod only when the pod is created, which is why regenerating the secret alone didn't fix the existing pods and they had to be recreated.
- **Incorrect:** The "expired" theory was wrong. DigitalOcean's docs say the credentials don't expire by default, so the more likely cause is a revoked or replaced API token. We never confirmed the exact trigger.
- **Verified and changed:** We fixed it by hand, re-ran CD, and confirmed the pods came up. We then added a "Refresh registry pull credential" step to `cd.yml` so every deploy mints a fresh credential. We also replaced an earlier AI-suggested automatic `rollout undo`, which rolled the Deployments back to a placeholder image, with a diagnostics step that prints pods, events, and logs.

---

## Session Title: Auto-loading the restaurant dataset only when no real data exists

### Prompt

We asked: "Can I just automatically load it in compose and CD?", then asked for the pros and cons, and then said: "Load it only if the table is empty, in compose and CD."

### AI Response

The AI added an `--if-empty` flag to `backend/scripts/import_restaurants.js`. It also added an `import` service to `docker-compose.yaml`, and an import container plus a `db-import` ConfigMap to the Kubernetes migration Job, wired into `cd.yml`. It warned that re-importing would overwrite edited rows, which is why the load is conditional.

### What the Team Did With It

- **Useful:** The AI read the importer and told us exactly what a re-import overwrites (name, address, cuisine, etc., but never reviews or users). It also reused the existing "only seed if empty" pattern from the migration Job instead of inventing a new one.
- **Incorrect, caught by testing:** Its first "empty" check (`id < 9000`) did nothing, because the seed data moves the id sequence past 9000, so imported rows were miscounted and a second run re-imported all 300 rows. Its compose setup also made `docker compose up --wait` exit with an error, because the one-shot import container exits, which would have failed the CI smoke test.
- **Verified and changed:** The AI ran the stack on throwaway ports and fixed both problems. The check now excludes only the seed's own ids (9001–9015), and the backend waits for the import with `service_completed_successfully`. We then confirmed that a second `up` skips the import and exits 0. The CD and minikube versions of the import are still unverified until the first deploy.
  
## Session Title: Building the frontend against a mock API before the backend existed

### Prompt

The backend endpoints weren't ready yet, so we asked the AI how to build and test the React pages without waiting for them, and how to make sure the frontend and backend would agree on the data once they were connected.

### AI Response

The AI suggested writing the API contract first (`frontend/API_CONTRACT.md`) and building an in-browser mock API (`src/api/mockApi.js`) that returns exactly the shapes in the contract. A single build-time switch (`VITE_API_MODE=mock`, run with `npm run dev:mock`) picks either the mock or the real backend, so no page code has to change. It also wrote a shared HTTP client that attaches the Firebase ID token to every request and turns 401, 403, 404 and 5xx responses into user-friendly messages, with per-field errors for forms.

### What the Team Did With It

- **Useful:** The frontend could be built, demoed and tested with no backend or Firebase project. The contract gave the backend a precise target: camelCase fields, one error shape (`{ "error": ..., "errors": {...} }`), the status codes to use, and route-order notes (register `/restaurants/cuisines` before `/restaurants/:id`, and `/users/suggested` before `/users/:id`). It also documented the taste match formula so the backend would compute the same scores.
- **Limitations:** The mock only imitates the real system. Mock sign-in skips Firebase entirely and stores demo accounts in `localStorage`, so mock mode can't catch token or authentication problems. Those could only be tested against the real backend.
- **Verified and changed:** We ran every page in mock mode, then pointed the frontend at the real Express API through the Vite `/api` proxy. The backend endpoints were reworked to match the contract, so the switch from mock data to the real API needed no frontend code changes. We added unit tests for the taste match and formatting helpers.

---

## Session Title: Configuring Firebase for the Dockerised frontend

### Prompt

We asked the AI how to give the React frontend its Firebase settings when it runs in Docker and Kubernetes, and how its `/api` calls should reach the backend in both local development and production.

### AI Response

The AI explained that Vite builds `VITE_*` variables into the JavaScript bundle at build time, so setting them when the container starts has no effect. It wrote a multi-stage Dockerfile (Node 20 builds the app, Nginx serves it) that takes the Firebase settings as build arguments, and an `.env.example` listing the variables. It also set up a Vite dev proxy so `/api` calls reach the Express backend on the same origin, matching how Nginx and the Kubernetes Ingress route traffic in production.

### What the Team Did With It

- **Useful:** It explained why runtime environment variables wouldn't work for a Vite build. It also confirmed that the Firebase web config is designed to be public and safe to include in the browser bundle, unlike backend secrets, which stay in Kubernetes Secrets.
- **Incorrect:** The first version of `src/lib/firebase.js` treated Firebase as configured once the API key, auth domain and project ID were set, without checking `VITE_FIREBASE_APP_ID`. It also pinned an older Firebase SDK (`^11.1.0`).
- **Verified and changed:** We caught both during the Firebase integration with the real backend. We made the app ID a required setting and upgraded the SDK to `^11.10.0`. We then confirmed that sign-up and sign-in worked against the real Firebase project.
