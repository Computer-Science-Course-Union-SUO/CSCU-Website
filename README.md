# CSCU Website

The website of the **Computer Science Course Union (CSCU)** at UBC Okanagan: a department-backed hub for Computer Science and Data Science students, run by students.

The site has two parts:

- **Club homepage** (`/`): who CSCU is, its history and direction, events, and how to get involved.
- **Resource Hub** (`/resourcehub`, `/resources`): a central place for COSC, MATH, PHYS, and STAT course resources such as past exams and student-made worksheets.

The project is built by CSCU members as a collaborative software engineering initiative, giving students experience with a real full-stack codebase while building tools for the university community.

CSCU is being restructured as a department-backed initiative in partnership with the UBC Okanagan Department of Computer Science. That work is still in progress.

---

## Features

- Club homepage with first-visit animations, About, Get Involved, Team and Events pages (calendar plus a seasonal archive timeline).
- Centralized repository for COSC, MATH, PHYS, and STAT course resources.
- Light and dark mode.
- Authentication for CSCU members (login page is still in development).

---

## Tech Stack

| Layer | Technology |
| --- | --- |
| Frontend | Next.js (App Router), React, TypeScript |
| Backend | Spring Boot, Java 25, Gradle |
| Database | PostgreSQL (Flyway migrations) |
| Cache | Redis (shared Next.js page cache) |
| File storage | SeaweedFS (S3 API) |
| Containers | Docker, Docker Compose |

```
Browser -> Frontend (Next.js) -> Backend API (Spring Boot) -> PostgreSQL / Redis / SeaweedFS
```

---

## Project Structure

```
CC-Website/
├── .github/workflows/        # CI: docker, gradle, node
├── backend/                  # Spring Boot API
│   ├── src/main/java/com/example/app
│   ├── src/main/resources/   # application.properties, application-prod.properties, db/migrations
│   ├── Dockerfile            # dev and prod targets
│   └── build.gradle
├── frontend/                 # Next.js app
│   ├── src/app/              # Routes (/, /resourcehub, /resources, /events, /about/*, /login)
│   ├── src/views/
│   │   ├── homepage/         # CSCU club homepage
│   │   ├── resourcehub/      # Resource Hub landing page
│   │   ├── resourcepage/     # Course resources list
│   │   ├── eventspage/       # Calendar and archive
│   │   └── aboutpage/        # About, Get Involved, Team
│   ├── src/content/          # Site copy, links, events (placeholder data)
│   ├── src/components/       # Navbar, Footer, theme toggle
│   └── Dockerfile            # dev and prod targets
├── infrastructure/           # PostgreSQL seed, SeaweedFS config
├── docker-compose.yml        # Development stack (live reload)
├── docker-compose.prod.yml   # Production overrides
└── .env.example
```

---

## Getting Started

There are three ways to run the project. All of them only need Docker; the dev container also needs VS Code or Cursor (or a browser, with Codespaces).

| Option | Use it for | Command |
| --- | --- | --- |
| **Dev container** | Day-to-day development with no local Java/Node installs | "Reopen in Container" |
| **Docker Compose (dev)** | Running the whole stack with live reload | `docker compose up --build` |
| **Docker Compose (prod mirror)** | Checking the app the way it will be deployed | `docker compose -f docker-compose.yml -f docker-compose.prod.yml up --build` |

### Setup

```bash
git clone https://github.com/Computer-Science-Course-Union-SUO/CSCU-Website.git
cd CSCU-Website
cp .env.example .env     # optional for local dev: compose falls back to .env.example
```

`.env.example` holds working **local-dev** defaults, and every compose service reads it before your `.env`, so a fresh clone starts as-is. Put your own values (and any real secrets) in `.env`, which is gitignored. Secrets are never written into `application.properties`; it reads them from the environment.

The `main` branch is protected. Push to a separate branch and open a pull request; it must be approved before merging.

---

## Dev Container (VS Code, Cursor, Codespaces)

The dev container gives everyone the same toolchain: **Java 25** (Temurin, used through the Gradle wrapper), **Node 20** (same as the Dockerfiles), the Docker CLI and `gh`. Postgres, Redis and SeaweedFS start next to it automatically, and the recommended extensions (Java, Spring Boot, Gradle, ESLint, Prettier, Docker, Python) are installed. On first start it creates `.env`, runs `npm ci` in `frontend/` and downloads the backend's Gradle dependencies.

**VS Code / Cursor:** install Docker (Docker Desktop on Windows/macOS) and the *Dev Containers* extension, open the repo, then run **Dev Containers: Reopen in Container** (F1 / Ctrl+Shift+P). The first build takes a few minutes.

**GitHub Codespaces:** on GitHub, click **Code → Codespaces → Create codespace on <branch>**.

Then, in the container's terminal:

```bash
cd backend && ./gradlew bootRun     # API at http://localhost:8000
cd frontend && npm run dev          # site at http://localhost:3000 (second terminal)
```

(If `./gradlew` says permission denied, which can happen on a Windows checkout, use `bash ./gradlew bootRun`.)

Ports 3000 and 8000 are forwarded to your machine. Inside the container the services are reached by name (`postgres`, `redis`, `seaweedfs-s3`), and they don't take any host ports, so they won't clash with anything already running on your machine. Config lives in `.devcontainer/` (`devcontainer.json`, `docker-compose.devcontainer.yml`, `setup.sh`).

---

## Development (Docker Compose)

Development images watch for file changes: the source folders are mounted into the containers.

```bash
docker compose up --build
```

- **Frontend** (`cscu-frontend:dev`): `next dev` with hot reload, at <http://localhost:3000> (`NEXT_PORT`).
- **Backend** (`cscu-backend:dev`): Gradle recompiles on save and Spring Boot DevTools restarts the app, at <http://localhost:8000> (`SPRING_PORT`). It waits until Postgres, Redis and SeaweedFS are healthy; the first start takes a minute or two while Gradle compiles.
- **ML service** (`cscu-ml-service:dev`): FastAPI with reload, at <http://localhost:8001> (`ML_PORT`).
- Redis, PostgreSQL and SeaweedFS start alongside. Postgres data is kept in the `pg_data` volume between runs; `docker compose down -v` resets it (and re-runs the seed scripts in `infrastructure/postgreSQL/seed`).
- If a port is already taken on your machine, change it in `.env` (`NEXT_PORT`, `SPRING_PORT`, `ML_PORT`, `POSTGRES_HOST_PORT`, `REDIS_HOST_PORT`, `S3_HOST_PORT`).

If you change dependencies, rebuild with `docker compose up --build -V` so the frontend `node_modules` volume is refreshed.

### Without Docker

```bash
cd backend && ./gradlew bootRun     # API (needs Postgres, Redis, SeaweedFS running)
cd frontend && npm install && npm run dev
cd backend && ./gradlew build       # build and run backend tests
cd frontend && npm run lint
```

The frontend depends on the backend; run both together. The backend reads its passwords and secrets from the environment, so load them first, e.g. `set -a; source ../.env; set +a` with `DB_HOST`, `REDIS_HOST` and `S3_PUBLIC_ENDPOINT` pointed at `localhost`.

---

## Production mirror (Docker Compose)

Production images do not watch files, contain no dev tooling, and run as a non-root user. This stack mirrors how the app will be deployed:

```bash
docker compose -f docker-compose.yml -f docker-compose.prod.yml up --build -d
```

- **Frontend** (`cscu-frontend:prod`): compiled Next.js standalone server with a healthcheck. Starts once the backend is healthy.
- **Backend** (`cscu-backend:prod`): JRE plus the built JAR, always running with `JAVA_ENV=prod` (see `application-prod.properties`: SQL logging off, sample data seeding off, so `/api/v1/resources` starts empty; graceful shutdown). Requests use virtual threads, so one instance serves many concurrent users.
- **Postgres, Redis and SeaweedFS are not published** on host ports in this mode; only the frontend (3000), backend (8000) and ML service (8001) are.
- **Multiple users / scaling:** run more copies, e.g. `--scale frontend=3`, behind a load balancer. Frontend replicas share the rendered-page cache through Redis. Remove the fixed host port mapping when scaling.
- **Redis is required** by the frontend; pages fail without it.

Build the images individually:

```bash
docker build --target dev  -t cscu-frontend:dev  ./frontend
docker build --target prod -t cscu-frontend:prod ./frontend
docker build --target dev  -t cscu-backend:dev   ./backend
docker build --target prod -t cscu-backend:prod  ./backend
```

Before a real deployment, set every secret in `.env` to a real value (see `.env.example`) and set `S3_PUBLIC_ENDPOINT` to a URL browsers can reach.

---

## Useful Docker Commands

```bash
docker compose up -d                 # run in the background
docker compose down                  # stop everything
docker compose down -v               # stop and delete data volumes (deletes your data!)
docker compose logs -f backend       # follow backend logs
docker compose logs -f frontend      # follow frontend logs
docker compose restart backend       # restart one service
```

## License

See [LICENSE](LICENSE).
