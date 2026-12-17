from dotenv import load_dotenv
import os
import httpx
from fastapi import HTTPException
from pathlib import Path

load_dotenv(Path(__file__).with_name(".env"))

SUPABASE_URL = os.environ["SUPABASE_URL"].rstrip("/")
SUPABASE_KEY = os.environ["SUPABASE_PUBLISHABLE_KEY"]

def supabase_request(method,path,token=None,params=None,payload=None,prefer=None,):
    headers = {
        "apikey": SUPABASE_KEY
    }

    if token:
        headers['Authorization'] = f"Bearer {token}"

    if prefer:
        headers["Prefer"] = prefer

    try:
        response = httpx.request(
            method,
            f"{SUPABASE_URL}{path}",
            headers=headers,
            params=params,
            json=payload,
            timeout=15,
        )
    except httpx.RequestError:
        raise HTTPException(
            status_code=502,
            detail="Database Service Unavailable",
        )
    if response.status_code in (401,403):
        raise HTTPException(
            status_code=response.status_code,
            detail="Access denied",
        )
    if response.status_code >= 400:
        if path == "/rest/v1/rpc/place_order" and response.status_code == 400:
            try:
                message = response.json().get("message")
            except (ValueError, AttributeError):
                message = None
            if message in ("Cart is empty", "Some drinks are unavailable"):
                raise HTTPException(status_code=409, detail=message)
        raise HTTPException(
            status_code=400 if response.status_code < 500 else 502,
            detail="Database request failed",
        )
    if response.content:
        return response.json()

    return None
