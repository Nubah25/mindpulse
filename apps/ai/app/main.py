"""MindPulse AI service. Text/voice features and the ML risk model arrive in Phases 3–4."""
from fastapi import FastAPI

app = FastAPI(title="MindPulse AI", version="0.1.0")


@app.get("/health")
def health() -> dict:
    return {"ok": True}
