import os
from fastapi import FastAPI

app = FastAPI(
    title="CI/CD API",
    version="1.0.0"
)


@app.get("/")
def root():
    return {
        "message": "CI/CD application",
        "version": app.version,
        "environment": os.getenv("APP_ENV", "development")
    }


@app.get("/health")
def health_check():
    return {"status": "unhealthy"}
