from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from app.database import get_db
from app.models import User
from app.schemas import UserResponse, ThemeUpdate
from app.security import get_current_user

router = APIRouter(prefix="/users", tags=["User Profile"])

@router.get("/me", response_model=UserResponse)
def get_user_profile(current_user: User = Depends(get_current_user)):
    return UserResponse.model_validate(current_user)

@router.put("/theme", response_model=UserResponse)
def update_user_theme(
    theme_in: ThemeUpdate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    current_user.theme = theme_in.theme
    db.commit()
    db.refresh(current_user)
    return UserResponse.model_validate(current_user)
