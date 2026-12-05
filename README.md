# MorselFinds 
Wasilat Ayinla(wasilat.ayinla@mail.utoronto.ca) - 1013902948

Siddharth Joshi (sid.joshi@mail.utoronto.ca) - 1012878986

Sree Mukund Vegi (sree.vegi@mail.utoronto.ca) - 1006832741

Jeslyn Wang (jeslyn.wang@mail.utoronto.ca) - 1007915838

# Video Demo
[video link!](https://www.youtube.com/watch?v=owbESBRcae0)

# 1. Motivation
## 1.1 The Problem
Discovering and keeping track of restaurants can be overwhelming, especially in Toronto where there is seemingly a different restaurant around every corner. While existing platforms have taken their own approaches to addressing this issue, they leave a gap for a socially-driven and personalized experience. 

For example, Google Maps provides extensive information about restaurants including ratings, reviews, photos, etc., but its approach to restaurant discovery primarily uses a location-based search and doesn’t take into account personal taste or shared interest with a user’s social circle. Another example is Beli, which uses a much more personalized experience through user rankings and social recommendations but it uses an ELO-style ranking to compare restaurants even if they are from different cuisines and price ranges. 

Given the current climate of the restaurant discovery problem, the team believes there is an opportunity to develop a service that addresses this through a social-first lens, allowing people to engage with the rest of their community while finding where to eat next. 

## 1.2 Intended Users
Our primary target users are Toronto residents who enjoy exploring new restaurants, sharing dining experiences, and discovering places through recommendations from people with similar interests.

## 1.3 Significance
Eating is inherently a social activity. From sitting down with your family at dinner to going to a restaurant to celebrate a milestone, the act of eating good food encompasses a large part of our social experiences. However, opportunities to share these experiences and discover new places together are increasingly mediated by fragmented online platforms. 

We believe restaurant discovery can be more engaging when it is treated as a social experience rather than simply a search for the highest-rated establishment. By making it easier to document dining experiences, share opinions with friends, and discover restaurants through community recommendations, our platform aims to extend the social aspect of dining beyond the restaurant itself.

Additionally, a community-driven discovery platform can help increase visibility for local Toronto restaurants and help users make more informed dining decisions.

# 2. Objectives
The main objective of this project was to design, develop, and deploy a cloud-hosted food discovery and rating website. The goal of the application was to be able to support:

- User registration, login, and basic profile management.
- Restaurant listings and detail pages.
- Search or filtering by attributes such as restaurant name, cuisine, or location.
- User-submitted ratings and written reviews.
- Display of restaurant rating summaries and community feedback.

The team also had the objective to have the project demonstrate containerization, persistent storage, cloud deployment, orchestration, automated delivery, scaling, and monitoring.

# 3. Technical Stack 
## 3.1 Overview
Our application is a cloud-native restaurant rating and review platform for Toronto. Users can browse restaurants, post ratings and reviews, follow other users, and see a feed of reviews from people they follow. We built it as containerized services on DigitalOcean Kubernetes (DOKS), with automated delivery, persistent storage, nightly backups, and basic monitoring. The goal was a system that is reproducible locally, deployed consistently to the cloud, and recoverable from failure.

## 3.2 Application Architecture
The system has three tiers, each packaged as its own Docker image:
- Frontend: a React (Vite) single-page app served by Nginx.
- Backend: a Node.js and Express REST API. It validates requests, enforces business rules, and verifies Firebase ID tokens on protected routes.
- Database: PostgreSQL stores users, restaurants, reviews, and follows. A relational model fits these related entities, and one database avoids extra operational overhead.
Firebase Authentication handles identity, so PostgreSQL never stores credentials. Only the backend talks to the database, so business rules are enforced in one place.

## 3.3 Cloud Orchestration
All workloads run in one ece1779 namespace:
- **Deployments**: frontend ×2, backend ×2, and PostgreSQL ×1. PostgreSQL uses the Recreate strategy because its ReadWriteOnce volume allows only one writer.
- **Services and Ingress**: ClusterIP Services give each tier a stable name. The NGINX Ingress Controller routes / and /api to the right Service. The database is reachable only inside the cluster.
- **Self-healing and updates**: probes keep traffic away from unready Pods and restart hung ones. Rolling updates keep old Pods serving until new ones are Ready. Every Pod has CPU and memory requests and limits.
- **Configuration**: a ConfigMap holds non-sensitive settings, and Kubernetes Secrets hold the database password.
- **Jobs**: a db-migrate Job applies the schema and loads restaurant data on each deploy, and the backup CronJob runs nightly.

The system diagram illustrates the deployment of a containerized, full-stack restaurant rating application on a DigitalOcean Kubernetes cluster, comprising React frontend replicas, Node.js backend replicas, and PostgreSQL for persistent data storage.

![Logo](https://github.com/jeslyn-wang/ECE1779_Final_Project/blob/main/Architecture.jpg)

## 3.4 Advanced Features
### 3.4.1 CI/CD with GitHub Actions
GitHub Actions automates testing, building, and deployment. Workflows run on designated pushes and pull requests, build and tag the frontend and backend Docker images, and push them to DOCR. When all checks pass, the workflow deploys to Kubernetes and verifies the rollout. This makes deployments more consistent, reduces manual work, and supports version tracking and rollbacks. Credentials are stored as GitHub Actions secrets.

### 3.4.2 Authentication with Firebase Authentication
Firebase Authentication handles user registration and login, so we did not have to build our own authentication system. The React frontend uses the Firebase SDK, and the Express backend verifies Firebase ID tokens before allowing access to protected features such as submitting reviews and ratings and following other users. PostgreSQL stores only application-specific user and activity data, not authentication credentials.

### 3.4.3 External API Integration
We populated the restaurant catalogue with 300 Toronto venues queried from OpenStreetMap through the Overpass API. A repeatable importer loads them only into an empty database, so deployments never overwrite live data.

## 3.5 Course Requirements
**Docker and Docker Compose**: The frontend and backend each have a Dockerfile. Docker Compose runs the frontend, backend, PostgreSQL, and a one-shot restaurant import job locally, with a named volume for database data. The same images are deployed to the cluster, so local behaviour matches production. We also ran the Kubernetes manifests on minikube through a Kustomize overlay.

**PostgreSQL and persistent storage**: In production, PostgreSQL uses a PersistentVolumeClaim on DigitalOcean's do-block-storage class, which provisions a block volume. We demonstrated persistence by deleting the database Pod and confirming the data survived. A nightly CronJob runs pg_dump onto a separate volume and keeps 7 days of dumps. A documented restore procedure exists but has not been tested.

**Deployment provider**: We chose DigitalOcean over Fly.io for greater infrastructure control and an integrated service set: managed Kubernetes, Block Storage, Container Registry, and Load Balancers. The cluster runs in Toronto (tor1) on two s-2vcpu-4gb nodes.

**Orchestration**: We chose Kubernetes over Docker Swarm for self-healing, rolling updates, service discovery, and richer workload management. DOKS manages the control plane, so we operate only our workloads.

**Monitoring and observability**: DigitalOcean alert policies email the team when node CPU exceeds 80%, memory exceeds 85%, or disk exceeds 80%. kubectl top and DigitalOcean Insights show resource usage. Readiness and liveness probes, kubectl logs, and cluster events help diagnose unhealthy workloads. We did not implement application-level metrics.

# 4. Features 
Our application is a social restaurant review platform for Toronto. Its features are designed to exercise the cloud technologies in the course requirements, not just to deliver user functionality.

## 4.1 Core application features
**Restaurant Discovery**: Users can browse a catalogue of 300 Toronto restaurants, cafes, and bars. They can search by name, cuisine, neighbourhood, or address, filter by cuisine, sort by rating, review count, or name, and page through results. Each restaurant has a detail page showing its information and reviews.

**Ratings and reviews**: Authenticated users can post a 1–5 star rating and a written review for any restaurant, and later edit or delete their own reviews. The backend enforces one review per user per restaurant and validates all input. Restaurant ratings are aggregated from user reviews.

**Social following and feed**: Users can follow and unfollow others, browse suggested users, and view profiles with their review history. A personalized feed shows the latest reviews from people they follow.

**Taste match**: When two users have reviewed the same restaurants, the app computes a 0–100 compatibility score from the gap between their ratings. This gives users a reason to follow others and makes the social graph more useful.

**Authentication**: Users register and sign in through Firebase Authentication. Protected actions such as reviewing and following require a valid ID token, which the backend verifies on every request.

## 4.2 How the features meet the course requirements
**Stateful, relational data (PostgreSQL and persistent storage)**: Users, restaurants, reviews, and follows form a relational model. Reviews reference users and restaurants, and follows link users to users. These records must survive restarts, so they exercise persistent block storage, nightly backups, and the Pod-deletion persistence test.

**Multi-tier, independently deployable services (Docker, Docker Compose, Kubernetes)**: The React frontend, Express API, and database map directly to separate containers and Deployments. Search, review, and feed traffic hits the API, so the API tier benefits most from replicas, probes, and rolling updates.
Cloud deployment and orchestration (DigitalOcean, Kubernetes):  All features are served through a load balancer and path-based ingress on a managed cluster. This shows end-to-end operation on real cloud infrastructure, not only locally.

**Monitoring and observability**: Resource alerts, probes, logs, and cluster events let us check the health of the system that serves these features.

## 4.3 How the features achieve our objectives
Our objectives were a reproducible, recoverable, cloud-hosted system. Features that read and write relational data demonstrate data durability. The authenticated social features demonstrate secure integration with an external identity provider. Every feature ships through the automated CI/CD pipeline, so each change is tested, containerized, deployed, and verified without manual steps.

# 5. User Guide 
MorselFinds is a restaurant rating and review app for Toronto. The steps below walk through each main feature. Browsing needs no account, but reviewing, following, and the feed do. It is publicly accessible through: [http://146.190.190.85](http://146.190.190.85)

**1. Create an account and log in**
  1. Click 'Sign up' in the top-right corner.
  2. Enter your name (2–50 characters), a valid email, and a password. The password needs at least 8 characters, including a letter and a number.
  3. Click 'Create account'.
  4. To return later, click Log in and enter your email and password. Click 'Log out' in the top bar to sign out.

![sign_up](https://github.com/jeslyn-wang/ECE1779_Final_Project/blob/main/sign_up.png)

If you click a protected action while logged out, you are sent to the login page and returned afterwards.

**2. Discover restaurants**
  1. The home page lists Toronto restaurants as cards.
  2. Type in the search box to search by name, cuisine, or neighbourhood.
  3. Click a cuisine chip to filter. Click it again to clear the filter.
  4. Use the sort menu to order results by 'Top rated', 'Most reviewed', or 'A to Z'.
  6. Use the pager at the bottom to move between pages.
  7. If nothing matches, an empty-results message appears with a button to clear your filters.

![discover](https://github.com/jeslyn-wang/ECE1779_Final_Project/blob/main/discover_page.png)

**3. View a restaurant**
Click any card to open its page. It shows the restaurant's details, its average rating with a ratings breakdown, and a What people are saying section listing every review.

![restaurant](https://github.com/jeslyn-wang/ECE1779_Final_Project/blob/main/restaurant.png)

**4. Write, edit, and delete a review**
  1. Open a restaurant page while logged in. If you are logged out, click Log in to review.
  2. Under Write a review, click the stars to choose a rating from 1 to 5. A rating is required.
  3. Optionally, add a comment of up to 2,000 characters.
  4. Click 'Post review'. You can have one review per restaurant.
  5. Your review now appears under Your review. Click 'Edit' to change it, then save. Click 'Delete' and confirm to remove it.

![review](https://github.com/jeslyn-wang/ECE1779_Final_Project/blob/main/review.png)

**5. Follow other people**
  1. Click a reviewer's name to open their profile. It shows their reviews and follower counts.
  2. Click 'Follow'. The button changes to Following. Click it again to unfollow.
  3. On your own profile (click your name in the top bar), you can click 'Edit name' to change your display name. The page also lists your reviews.

![follow](https://github.com/jeslyn-wang/ECE1779_Final_Project/blob/main/user.png)

**6. Use your feed and taste match**
  1. Click 'Feed' in the top bar. It shows the latest reviews from people you follow.
  2. A new feed is empty. Use the 'People' with your taste suggestions to find people to follow.
  3. A taste match percentage appears on suggested users and profiles, for example "92% taste match · 3 places in common". It measures how closely your ratings agree on restaurants you have both reviewed. 100% means identical ratings, and lower scores mean bigger differences. It only appears once you share at least one restaurant with that person.

![feed](https://github.com/jeslyn-wang/ECE1779_Final_Project/blob/main/feed.png)

# 6. Development Guide 
This guide covers how to set up, run, and verify MorselFinds locally. Docker Compose is the primary path, because it matches what we deploy. Every command is run from the repo root unless stated.

## 6.1 Prerequisites

| **Tool**                     |                **Used For**              |
|------------------------------|------------------------------------------|
| Docker and Docker Compose v2 | Full local stack (required)              |
| Node.js                      | Frontend tests, mock mode                |
| curl                         | Verification                             |
| minikube and kubectl         | Running the Kubernetes manifests locally |

## 6.2 Environment and configuration
Run the following command to clone the repository:
`git clone https://github.com/jeslyn-wang/ECE1779_Final_Project.git && cd ECE1779_Final_Project`

Copy example values to own .env file:
`cp .env.example .env`

Edit `.env`. The defaults work as-is, so the only value you must change is `POSTGRES_PASSWORD`.
| **Variable** | **Purpose** |
|---|---|
| `POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_PORT` | Database name, credentials, and host port |
| `BACKEND_PORT` (default: `3000`), `FRONTEND_PORT` (default: `8080`) | Host ports for the API and UI |
| `FIREBASE_PROJECT_ID` | Allows the backend to verify real Firebase ID tokens |
| `AUTH_DEV_BYPASS` | Local development only. When set to `true`, a token in the format `Bearer dev:<firebase_uid>` signs you in as the specified user. This setting is ignored when `NODE_ENV=production`, which is configured in Kubernetes. |
| `VITE_FIREBASE_API_KEY`, `VITE_FIREBASE_AUTH_DOMAIN`, `VITE_FIREBASE_PROJECT_ID`, `VITE_FIREBASE_APP_ID` | Firebase web app configuration, embedded in the frontend at build time |

The `VITE_FIREBASE_*` values are stored securely in the Firebase project and the teaching team will be sent an email with those values to copy over to their local root .env file. 

Real Firebase sign-in is optional for local development. If Firebase configuration is unavailable, you can still:

- Verify backend authentication using `AUTH_DEV_BYPASS=true`.
- Run and test the full UI in mock mode (see Section 6.5.4).

## 6.3 Database initialization and storage

`docker compose up -d --build --wait`
This starts four services:
1. `db` runs PostgreSQL 16. On first start, it executes the SQL files in database/ in order: `001_initial_schema.sql`, `002_api_contract_updates.sql`, then `seed.sql`. The seed loads mock users, reviews, and follows.
2. `import` is a one-shot job. It loads the 300 OpenStreetMap restaurants from `database/restaurant-data-osm.json`. It uses `--if-empty`, so it runs only when the table holds nothing but mock seed rows, and it never overwrites real data.
3. `backend` starts after the database is healthy and the import has finished.
4. `frontend` is the Nginx-served React app.
Database files live in the named volume `postgres_data`, so they survive docker compose down and container recreation. The init scripts run only on an empty volume. To reset to a clean state, use:

## 6.4 Access the application
UI: http://localhost:8080

API health: http://localhost:3000/api/health

Logs: `docker compose logs -f backend`

## 6.5 Verification
### 6.5.1 Infrastructure health
```
docker compose ps                                  # db, backend, frontend healthy/running; import exited 0
curl -f http://localhost:3000/api/health           # backend and database reachable
curl -f http://localhost:8080/                     # frontend served
curl -s "http://localhost:8080/api/restaurants?pageSize=1"   # Nginx proxies /api to the backend 
```

### 6.5.2 Data initialization
```
docker compose exec db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "SELECT COUNT(*) FROM restaurants"'
```
Expect about 300 restaurants. Re-run docker compose up -d and confirm the count doesn't change, which shows the import is idempotent.

### 6.5.3 Key workflows through the API
With `AUTH_DEV_BYPASS=true` in `.env` (restart the backend after changing it):
```
TOKEN="Bearer dev:mock-alice"

# Protected route without a token is rejected
curl -s -o /dev/null -w "%{http_code}\n" http://localhost:3000/api/feed          # expect 401

# Browse, search, filter
curl -s "http://localhost:3000/api/restaurants?q=pizza&sort=rating&pageSize=3"

# Take the first restaurant id from a search (9021 on the seeded data)
ID=$(curl -s "http://localhost:3000/api/restaurants?q=pizza&pageSize=1" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)

# Post a review (201 on first run; 409 if this user already reviewed it)
curl -s -X POST http://localhost:3000/api/restaurants/$ID/reviews \
  -H "Authorization: $TOKEN" -H "Content-Type: application/json" \
  -d '{"rating":5,"body":"Local test"}'

# Follow, then read the personalised feed
curl -s -X POST http://localhost:3000/api/users/9002/follow -H "Authorization: $TOKEN"
curl -s http://localhost:3000/api/feed -H "Authorization: $TOKEN"
```

### 6.5.4 Key workflows in the UI
- Mock mode (no backend, database, or Firebase): `cd frontend && npm install && npm run dev:mock`, then open the printed URL. All features run on in-browser demo data.
- Full stack: with the `VITE_FIREBASE_*` values set, rebuild the frontend (`docker compose up -d --build frontend`) and follow the steps in the User Guide: sign up, search, review, follow, and open the feed.

### 6.5.5 Persistence
After posting a review in 6.5.3, destroy and recreate the database container, then re-query it:
```
docker compose rm -sf db && docker compose up -d --wait
curl -s "http://localhost:3000/api/restaurants?q=pizza&sort=rating&pageSize=3"    # the review is still there 
```

The review survives because the data lives in the postgres_data volume, not the container. Running docker compose down -v instead deletes the volume and the data, which confirms the volume is what holds it.

### 6.5.6 Automated tests
```
(cd frontend && npm ci && npm test && npm run build:mock)   # install locked deps, run tests, check build compiles

(cd backend && npm ci && find src scripts -name '*.js' -print0 | xargs -0 -n1 node --check)   # install locked deps, syntax-check every file
```

The backend has only a syntax check and no test suite. GitHub Actions runs all of the above on every pull request. It also runs `docker compose up --build --wait` and curls both health endpoints, so a green CI run covers the 6.5.1 checks.

## 6.6 Run the Kubernetes manifests locally
```
minikube start && eval $(minikube docker-env)
docker build -t ece1779-backend:local backend && docker build -t ece1779-frontend:local frontend
minikube addons enable ingress
kubectl kustomize --load-restrictor=LoadRestrictionsNone infrastructure/minikube | kubectl apply -f -
kubectl -n ece1779 get pods         # wait for Running; the db-migrate Job should show Completed 
```

Re-run the Pod-deletion persistence test from 6.5.5 by deleting the Postgres Pod (`kubectl -n ece1779 delete pod -l app=postgres`) and confirming that the data remains. The overlay changes only the storage class, image source, and local database password, so the production manifests are exercised as written.

## 6.7 Troubleshooting
- Schema or seed changes don't appear: the init scripts run only on an empty volume. Run `docker compose down -v` and start again.
- Port already in use: change `POSTGRES_PORT`, `BACKEND_PORT`, or `FRONTEND_PORT` in `.env`.
- 401 on every protected call: set `AUTH_DEV_BYPASS=true` or `FIREBASE_PROJECT_ID`, then restart the backend.
- Login page says sign-in isn't configured: the frontend was built without `VITE_FIREBASE_*`. Set them and rebuild the frontend image.

# 7. Deployment Information
The live web application can be accessed through this URL: [http://146.190.190.85](http://146.190.190.85)

# 8. AI Assistance & Verification

## 8.1 Where AI contributed

We used Claude mainly as a debugging and configuration aid for the deployment side of the project: GitHub Actions CD failures, Kubernetes behaviour, Docker Compose setup, and DigitalOcean registry access. We pasted in real errors and logs and treated the answers as hypotheses to test. Two examples are recorded in [`ai-session.md`](ai-session.md):

- **Deploy debugging:** diagnosing `ImagePullBackOff` (401) after a deploy.
- **Automation:** making the restaurant dataset load automatically in Compose and CD, but only when no real data exists.
- **API contract and mock data**: helped draft the endpoint list, JSON shapes and error conventions in API_CONTRACT.md, and the matching mock API and sample data.

In both cases the AI helped us find where to look and drafted changes. We still tested them and decided what to keep.

## 8.2 Representative mistakes

The AI's output was useful but not reliable on its first attempt:

- **Wrong diagnosis.** It first guessed that the DigitalOcean registry credential had expired. DigitalOcean's docs say the credentials don't expire by default, so this was wrong. Its real value was explaining that Kubernetes copies `imagePullSecrets` into a Pod only at creation, which is why regenerating the secret didn't fix existing Pods. We confirmed the fix, then made CD refresh the credential on every deploy.
- **Unsafe suggestion.** It proposed an automatic `rollout undo` on failure. That rolled the Deployments back to a placeholder image, so we replaced it with a diagnostics step that prints Pods, events, and logs.
- **Logic and integration errors.** Its first "table is empty" check (`id < 9000`) did nothing, because the seed data moves ids past 9000, so a second run re-imported all 300 rows. Its Compose setup also made `docker compose up --wait` fail, because the one-shot import container exits, which would have broken the CI smoke test.

## 8.3 How we verified correctness

We checked every change against the running system:

- **Cluster behaviour:** we fixed the pull-secret problem by hand first, re-ran CD, and confirmed that the Pods came up.
- **Repeat-run testing:** we ran the importer and Compose changes on throwaway ports and confirmed that a second `up` skips the import and exits 0. This exposed both bugs above.
- **Pipeline checks:** the CD workflow runs `kubectl rollout status` on every deploy, and CI runs Docker builds and a Compose smoke test against both health endpoints.
- **Persistence and recovery:** we deleted the Postgres Pod and confirmed the data survived.

Prompts, responses, and our corrections are in [`ai-session.md`](https://github.com/jeslyn-wang/ECE1779_Final_Project/blob/main/ai-session.md).

# 9.Individual Contributions

## Jeslyn
### Backend and database foundation
- initial code scaffolding
- restaurants backend API calls

### Authentication
- Created the Firebase project and account, and set up the Firebase environment variables, wiring them into Docker Compose, the CD pipeline's build secrets, and production.

### CI/CD
- Built the GitHub Actions CI pipeline (frontend tests and build, backend check, Docker builds, Compose smoke test) and the CD pipeline that builds, pushes and deploys on merge to main.
- Fixed pipeline problems: Node version for tests, smoke-test retries, the single-repository registry limit, and the doctl flag.
- Added a database migration Job to CD.

### Cloud infrastructure and orchestration
- Provisioned the DigitalOcean Kubernetes cluster, container registry, ingress and block storage.
- Created the Kubernetes manifests (Deployments, Services, PVC, ConfigMap, Secrets).
- Hardened the deployment: 2 replicas, readiness and liveness probes, resource limits, Recreate strategy for Postgres, and the registry pull-secret refresh.
- Added the nightly Postgres backup CronJob and the backup and restore documentation.
- Added the minikube overlay for running the stack locally.
- Set up monitoring: metrics-server and DigitalOcean CPU, memory and disk alert policies with email, then demonstrated an alert firing.
- Added auto-loading of the 300-restaurant dataset in Compose and the migration Job, and aligned Compose with production (Firebase config).

## Joshi
### Architecture design 
- Drafted the architecture section of the project proposal and the system architecture diagram.

### Backend REST API
- Implemented every endpoint in the frontend API contract (`frontend/API_CONTRACT.md`), so the React app could switch from mock data to the real backend.
- Reworked the restaurant endpoints to match the contract: camelCase fields, search across name, cuisine, neighbourhood and address, sorting by rating, review count or name, paging with a total count, and a per-star rating breakdown.
- Built review creation, editing and deletion, with input validation (whole-star ratings 1–5, text up to 2,000 characters), one review per user per restaurant (409 on duplicates), and author-only edits and deletes (403 otherwise).
- Built user profiles, follow and unfollow, suggested users, and the personalised feed (latest 50 reviews from followed users).
- Implemented taste match on the backend using the same formula as the frontend, so scores always agree.
- Added shared helpers so restaurants and reviews return the same JSON shape on every route, plus a catch-all error handler that returns clean JSON errors.
- Used parameterised SQL queries throughout, and an allow-list for sort options, to prevent SQL injection.

### Authentication
- Wrote the Firebase authentication middleware (`requireAuth` and `optionalAuth`), which verifies Firebase ID tokens with `firebase-admin` using only the project ID (no service account key), and creates the user's database row on first sign-in.
- Added `GET /api/me` and `PATCH /api/me` for sign-up and profile edits.
- Added the `AUTH_DEV_BYPASS` local testing mode, which lets seed users sign in without Firebase and is disabled automatically when `NODE_ENV=production`.

### Database
- Wrote `002_api_contract_updates.sql`: user email; restaurant neighbourhood, price level, image and Google Place ID; review `updated_at`; the one-review-per-restaurant constraint; the 1–5 rating check; and indexes for the API's most frequent queries. It is idempotent, so the migration Job can safely re-run it on every deploy.
- Fixed a Docker Compose bug where the database init scripts never ran (wrong mount path), and a mismatched default password between the database and backend.

### Testing and integration
- Tested every endpoint, including the error cases (401, 403, 404, 409, 400), with curl against the seed data, then merged the backend into `main` through a reviewed pull request.

### Presentation
- Prepared the slide content and presented the project overview, problem, features and cloud architecture.

## Sree
### Restaurant data and import tooling
- Created an initial 35-record Toronto restaurant dataset, then expanded it to 300 named food-service listings from OpenStreetMap using the Overpass API, without requiring a Google Places key.
- Built `backend/scripts/build_restaurants_osm.js` to query restaurants, cafés, fast-food venues, bars, and pubs in Toronto; normalize available cuisine/address/neighbourhood tags; deduplicate by name, address, and neighbourhood; and generate `database/restaurant-data-osm.json`. Each record retains its OpenStreetMap type and ID for traceability.
- Prepared an initial PostgreSQL import utility that checks which optional restaurant columns exist and matches existing records by Google Place ID when available, or case-insensitive name and address otherwise. The team later integrated and extended the import into its guarded initialization workflow.
- Audited the generated dataset and documented its limitations: it has 237 unique names, 54 cuisine labels, and 97 records without street addresses. It is a food-service starting dataset, not a verified list of 300 currently operating restaurants.
- Documented the source, generation and import steps, OpenStreetMap attribution/licensing considerations, data-quality caveats, and the frontend API fields to preserve in `database/OSM_DATA_SOURCE.md`, `database/RESTAURANT_DATA_README.md`, and the integration checklist.

## Wasilat
### Frontend

- Built the whole React frontend with Vite: the Discover, Restaurant, Feed, Profile, Auth and Not Found pages, plus shared components (restaurant and review cards, review form, star rating and rating input, follow button, taste match badge, loading/empty/error states).
- Wrote the frontend API contract (frontend/API_CONTRACT.md). It defines every endpoint, the shared JSON shapes, error formats and status codes, so the backend could be built to match.
- Built a mock API (npm run dev:mock) that returns exactly the shapes in the contract. This let the frontend be built and demoed before the backend existed, and switch to the real API without code changes.
- Wrote the HTTP client. It attaches the Firebase ID token to every request and turns 401, 403, 404 and 5xx responses into clear messages, with per-field errors for forms.
- Defined the taste match formula (100 × (1 − average rating gap / 4)) and documented it so the backend would use the same formula.
- Added unit tests for the formatting helpers and the taste match calculation.

## Authentication (Frontend)
-Integrated Firebase Authentication: email/password sign-up and sign-in, an AuthContext that tracks the signed-in user, and a RequireAuth wrapper that protects pages for signed-in users only.
- Kept Firebase settings in VITE_* environment variables (.env.example) rather than in the code.


# 10. Lessons Learned and Concluding Remarks

## 10.1 Lessons learned

**Automate the deploy path early.** Our CD pipeline failed in several small ways before it worked: a wrong `doctl` flag, a free-tier limit of one registry repository, a Node version mismatch, and a flaky smoke test. Each fix was small, but we found them one failed run at a time. Setting up CI/CD first, with a trivial app, would have surfaced these problems before we had features depending on them.

**Cloud problems are usually about state and context, not code.** Our hardest bug was `ImagePullBackOff` (401). The registry credential was fine for new Pods, but existing Pods had copied a stale `imagePullSecrets` at creation. Understanding when Kubernetes reads configuration mattered more than the YAML itself. We now regenerate the credential on every deploy.

**Stateful services need deliberate design.** PostgreSQL on a ReadWriteOnce block volume forced us to run a single replica with the `Recreate` strategy, because a rolling update would run two database processes against the same data. Persistence, backups, and restore were separate concerns, and each needed its own test.

**Make automation safe to repeat.** Our migration and restaurant-import steps run on every deploy, so they had to be idempotent: schema files can re-run, and seed or import steps run only on an empty database. This took several tries to get right, and we found the bugs only by running the steps twice.

**Be careful with automatic recovery.** We dropped an automatic `rollout undo`, because it could roll back to a revision that was itself broken. Rolling updates with readiness probes already keep the old Pods serving. Good automation includes knowing what not to automate.

**Verify AI suggestions in the real system.** AI sped up debugging, but its first answers were sometimes wrong. Running each change against the cluster or the Compose stack is what caught the errors (see the AI section).

## 10.2 What we would do differently

- **Scope and plan.** Our proposal included email notifications (SendGrid with DigitalOcean Functions) and Google Places seeding. We did not build them and used OpenStreetMap data instead. We should have sized the plan against the time available, and cut features early.
- **High availability and security.** PostgreSQL is a single point of failure, backups live in the same cluster as the database, and the site runs over plain HTTP. Next steps would be a managed database or replication, off-cluster backups (for example DigitalOcean Spaces), and a domain with TLS through cert-manager.
- **Observability and testing.** We have resource alerts and probes, but no application metrics or crash alerts, and the backend has only a syntax check. Adding an HPA, request metrics, and backend tests would make the system easier to trust.

## 10.3 Concluding remarks

In this project, we learned about all of the complicated steps that are to get a local app running in the cloud. This application code itself was similar to previous work we've done before, although we did learn more about database design, working with external APIs and the process of wiring frontend and backend. Most of the learning came from containers, orchestration, persistent storage, and pipeline behaviour, and from testing them under failure. We ended with a deployed, automated, observable system that we understand, along with a clear list of its limits.
