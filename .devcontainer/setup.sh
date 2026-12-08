#!/usr/bin/env bash
# postCreateCommand for the dev container: installs project dependencies.
set -euo pipefail

cd "$(dirname "$0")/.."
echo "Setting up project dependencies..."

# Local env file (gitignored). Compose already falls back to .env.example.
if [ ! -f .env ]; then
  cp .env.example .env
  echo "Created .env from .env.example"
fi

# Dependency volumes are created by Docker as root; hand them to this user.
# Also fixes backend/.gradle and backend/build if an older compose run left
# them owned by root.
for dir in frontend/node_modules "$HOME/.gradle" backend/.gradle backend/build frontend/.next; do
  mkdir -p "$dir" 2>/dev/null || sudo mkdir -p "$dir"
  if [ "$(stat -c '%U' "$dir")" != "$(id -un)" ]; then
    sudo chown -R "$(id -u):$(id -g)" "$dir"
  fi
done

# Frontend dependencies
if [ -d frontend ]; then
  echo "Installing frontend dependencies (npm ci)..."
  (cd frontend && npm ci --no-audit --no-fund)
fi

# Backend dependencies
if [ -d backend ] && [ -f backend/gradlew ]; then
  echo "Resolving backend dependencies (Gradle)..."
  # chmod can fail on Windows bind mounts, so call the wrapper through bash.
  chmod +x backend/gradlew 2>/dev/null || true
  (cd backend && bash ./gradlew dependencies --no-daemon -q > /dev/null)
fi

# The checkout is bind-mounted from the host, so git sees a different owner.
git config --global --add safe.directory "$PWD"

# Install the secret-scrubbing git filter for application.properties.
if [ -f backend/setup-git.sh ]; then
  bash backend/setup-git.sh || true
fi

cat <<'EOF'

Dev container setup complete!
  Backend:  cd backend && bash ./gradlew bootRun  -> http://localhost:8000
  Frontend: cd frontend && npm run dev          -> http://localhost:3000
Postgres, Redis and SeaweedFS are already running as compose services.
EOF
