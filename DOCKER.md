Docker container notes and quick commands

Overview
--------
This repository contains a Flask-based recommendation API (`app.py`) that relies on precomputed
embeddings and a KNN model. The `Dockerfile` provided builds a Linux image with the Python
dependencies listed in `requirements.txt` and runs the app using `gunicorn` on port 8000.

Build and run locally (PowerShell)
---------------------------------

# Build the image (run from the `SHL_Final_year_project/SHL_Final_year_project` folder):
docker build -t shl-recommender:latest .

# Run a container mapping port 8000 (mount local `data/` so the container can load embeddings/metadata):
docker run --rm -p 8000:8000 -e PORT=8000 `
  -v ${PWD}:/app `
  -v ${PWD}/data:/app/data `
  --name shl-recommender shl-recommender:latest

# Or use docker-compose for a convenient local setup (recommended):
docker compose up --build

Notes and caveats
-----------------
- The image installs all Python packages from `requirements.txt`. `torch` and related
  packages are large. The build may take a long time and produce a large image. Consider using
  an official PyTorch image if you need GPU support or faster installs on CI.
- For GPU support, prefer official PyTorch CUDA images and adjust the `Dockerfile` base image.
- The `data/` directory is ignored in the image by `.dockerignore`. If you want the container
  to ship with precomputed embeddings and metadata, copy them into the image at build time or
  mount them via a volume at runtime: `-v /local/path/to/data:/app/data`.

Notes on tuning & env vars
-------------------------
- `PORT` — port the app binds to (default 8000)
- `GUNICORN_WORKERS` — number of gunicorn worker processes (default 1)
- `GUNICORN_THREADS` — threads per worker (default 4)

If you plan to run in production, tune workers/threads based on available CPU and memory. A
common starting point is `GUNICORN_WORKERS = max(1, number_of_cores // 2)`.

Building a fully self-contained image (includes `data/`)
-----------------------------------------------------
By default the repo's `.dockerignore` prevents `data/` from being copied into the image. If
you want a standalone image that contains the precomputed artifacts (so it can run anywhere
without mounting `./data`), use the included helper script which creates a temporary build
context that includes the `data/` directory and builds `Dockerfile.standalone`.

PowerShell helper (Windows):
```powershell
Set-Location -Path .\SHL_Final_year_project
.\build_standalone.ps1 -ImageName shl-recommender:standalone
```

This will produce an image `shl-recommender:standalone` that contains the `data/` folder and
can be run without mounting volumes:
```powershell
docker run --rm -p 8000:8000 --name shl-recommender-standalone shl-recommender:standalone
```

Be aware: embedding `data/` increases the image size. If the artifacts are large, prefer
mounting them at runtime instead of embedding.

Debug / local development
-------------------------
- To run without Docker for faster iteration, create a virtualenv and install `requirements.txt`.
- To shell into a running container for debugging:
  docker run --rm -it -p 8000:8000 --entrypoint /bin/bash shl-recommender:latest
