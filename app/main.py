import os
from fastapi import FastAPI

app = FastAPI(
    title="CI/CD API",
    version="1.0.2"
)


@app.get("/")
def root():
    return {
        "message": "Automatically deployed application",
        "version": app.version,
        "environment": os.getenv("APP_ENV", "development"),
        "revision": os.getenv("APP_REVISION", "unknown")
    }


@app.get("/health")
def health_check():
    return {"status": "healthy"}
