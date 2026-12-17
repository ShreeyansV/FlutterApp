from uuid import UUID
from fastapi import FastAPI, Depends, HTTPException
from fastapi.security import (HTTPBearer, HTTPAuthorizationCredentials)
from pydantic import BaseModel, Field
from database import supabase_request

app = FastAPI(title="Caffeinate My Soul API")

bearer = HTTPBearer()

class CheckoutRequest(BaseModel):
    request_id: UUID

def current_user(
    credentials: HTTPAuthorizationCredentials = Depends(bearer),
):
    token = credentials.credentials
    user = supabase_request("GET","/auth/v1/user",token=token)
    if not user or not user.get("id"):
        raise HTTPException(status_code=401,detail="Invalid user session")
    return {
        "id": user["id"],
        "token": token,
    }

class CartUpdate(BaseModel):
    quantity: int = Field(ge=0,le=20)

@app.get("/health")
def health():
    return {"status":"ok"}

@app.get("/menu")
def get_menu():
    return supabase_request(
        "GET",
        "/rest/v1/drinks",
        params={
            "select":"*",
            "is_available": "eq.true",
            "order": "name.asc",
        },
    )

@app.get("/cart")
def get_cart(user=Depends(current_user)):
    return supabase_request(
        "GET",
        "/rest/v1/cart_items",
        token=user["token"],
        params={
            "user_id": f"eq.{user['id']}",
            "select": "drink_id,quantity,drinks(*)"
        }
    )

@app.put("/cart/{drink_id}")
def update_cart(
    drink_id: str,
    body: CartUpdate,
    user=Depends(current_user),
):
    if body.quantity == 0:
        supabase_request(
            "DELETE",
            "/rest/v1/cart_items",
            token=user["token"],
            params={
                "user_id": f"eq.{user['id']}",
                "drink_id": f"eq.{drink_id}",
            },
        )
    else:
        drinks = supabase_request(
            "GET",
            "/rest/v1/drinks",
            token = user["token"],
            params={
                "id":f"eq.{drink_id}",
                "is_available": "eq.true"
            }
        )
        if not drinks:
            raise HTTPException(
                status_code=404, detail="Drink unavailable",
            )
        supabase_request(
            "POST", "/rest/v1/cart_items",
            token=user["token"],
            params={"on_conflict": "user_id,drink_id"},
            payload={
                "user_id": user["id"],
                "drink_id": drink_id,
                "quantity": body.quantity,
            },
            prefer="resolution=merge-duplicates",
        )
    return {
        "drink_id": drink_id,
        "quantity": body.quantity,
    }
    
@app.post("/orders")
def place_order(
    body: CheckoutRequest,
    user=Depends(current_user),
):
    order_id = supabase_request(
        "POST",
        "/rest/v1/rpc/place_order",
        token=user["token"],
        payload={
            "p_request_id": str(body.request_id),
        },
    )
    return {
        "order_id": order_id,
        "status": "placed",
    }

@app.get("/orders")
def get_orders(user=Depends(current_user)):
    return supabase_request(
        "GET",
        "/rest/v1/orders",
        token=user["token"],
        params={
            "user_id": f"eq.{user['id']}",
            "select": "*,order_items(*)",
            "order": "created_at.desc",
        }
    )
