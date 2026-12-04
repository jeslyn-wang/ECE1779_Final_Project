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
