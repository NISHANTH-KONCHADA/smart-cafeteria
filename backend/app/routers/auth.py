import hmac
import random
import re
from datetime import datetime, timedelta

from fastapi import APIRouter, Depends, HTTPException, status, BackgroundTasks
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, and_

from app.database import get_db
from app.models.models import Student, OTP, ContactQuery
from app.schemas.auth import (
    LoginRequest, 
    LoginResponse, 
    SendOtpRequest,
    VerifyOtpRequest,
    RegisterCompleteRequest,
    ResetPasswordCompleteRequest,
    AdminLoginResponse,
    QRLoginRequest,
    QRLoginResponse,
    StudentUpdate,
    StudentProfileResponse,
    ContactQueryCreate
)
from app.config import settings
from app.utils.security import verify_password, get_password_hash, create_access_token
from app.utils.email import send_otp_email
from app.dependencies.auth import get_current_student # Correct dependency

router = APIRouter(
    prefix="/auth",
    tags=["auth"],
)

@router.put("/profile", response_model=LoginResponse)
async def update_profile(
    data: StudentUpdate,
    db: AsyncSession = Depends(get_db),
    current_student: Student = Depends(get_current_student)
):
    """
    Update the logged-in student's profile.
    Supports updating profile_image, name, phone, course, batch.
    """
    if data.profile_image is not None:
        current_student.profile_image = data.profile_image
    if data.name is not None:
        current_student.name = data.name
    if data.phone is not None:
        current_student.phone = data.phone
    if data.course is not None:
        current_student.course = data.course
    if data.batch is not None:
        current_student.batch = data.batch

    await db.commit()
    await db.refresh(current_student)

    reg_no = current_student.register_no if current_student.register_no else extract_register_no(current_student.email)
    new_token = create_access_token({"sub": current_student.email, "student_id": current_student.id})

    return {
        "access_token": new_token,
        "token_type": "bearer",
        "student_name": current_student.name,
        "register_no": reg_no,
        "email": current_student.email,
        "profile_image": current_student.profile_image,
        "role": get_user_role(current_student.email)
    }


@router.get("/me", response_model=StudentProfileResponse)
async def get_my_profile(
    db: AsyncSession = Depends(get_db),
    current_student: Student = Depends(get_current_student)
):
    """
    Get the logged-in student's full profile from the database.

    Returns:
        StudentProfileResponse: Complete student profile data.
    """
    reg_no = current_student.register_no if current_student.register_no else extract_register_no(current_student.email)
    return {
        "id": current_student.id,
        "name": current_student.name,
        "email": current_student.email,
        "register_no": reg_no,
        "profile_image": current_student.profile_image,
        "phone": current_student.phone,
        "course": current_student.course,
        "batch": current_student.batch,
        "role": get_user_role(current_student.email)
    }


@router.post("/contact")
async def submit_contact_query(
    data: ContactQueryCreate,
    db: AsyncSession = Depends(get_db),
    current_student: Student = Depends(get_current_student)
):
    """
    Submit a contact/support query from the logged-in student.

    Returns:
        dict: Confirmation message.
    """
    query = ContactQuery(
        name=current_student.name,
        email=current_student.email,
        phone=current_student.phone or "",
        query_text=data.query_text
    )
    db.add(query)
    await db.commit()
    return {"message": "Your query has been submitted. We'll get back to you soon!"}

@router.post("/admin/login", response_model=AdminLoginResponse)
async def admin_login(data: LoginRequest):
    """
    Authenticate an admin or staff member.

    Args:
        data (LoginRequest): Login credentials.

    Returns:
        AdminLoginResponse: Access token and role details.

    Raises:
        HTTPException: If credentials are invalid.
    """
    if _credentials_match(data.email, data.password, settings.ADMIN_EMAIL, settings.ADMIN_PASSWORD):
        access_token = create_access_token(
            data={"sub": data.email, "role": "admin"}
        )
        return {
            "access_token": access_token,
            "role": "admin",
            "username": "Administrator"
        }

    if _credentials_match(data.email, data.password, settings.STAFF_EMAIL, settings.STAFF_PASSWORD):
        access_token = create_access_token(
            data={"sub": data.email, "role": "staff"}
        )
        return {
            "access_token": access_token,
            "role": "staff",
            "username": "Kitchen Staff"
        }
    raise HTTPException(status_code=401, detail="Invalid admin credentials")

def _credentials_match(email: str, password: str, expected_email: str, expected_password: str) -> bool:
    """Constant-time credential check; fails closed when env vars are unset."""
    if not expected_email or not expected_password:
        return False
    return hmac.compare_digest(email, expected_email) and hmac.compare_digest(password, expected_password)

# Relaxed regex to allow both @cb.students.amrita.edu and @cb.amrita.edu
EMAIL_REGEX = r"^[\w\.-]+@(cb\.students\.amrita\.edu|cb\.amrita\.edu)$"

def generate_otp() -> str:
    return str(random.randint(100000, 999999))

def get_user_role(email: str) -> str:
    if email.endswith("@cb.students.amrita.edu"):
        return "student"
    return "faculty"

def extract_register_no(email: str) -> str:
    parts = email.split('@')[0]
    # For faculty, we just use the name part as the ID
    if email.endswith("@cb.amrita.edu"):
        return parts.replace('.', '_')
    
    # For students, try to find the u4cse part
    subparts = parts.split('.')
    for part in subparts:
        if part.startswith('u4cse') or part.startswith('cb'):
            return part
    return parts # Fallback

@router.post("/send-otp")
async def send_otp(
    data: SendOtpRequest,
    background_tasks: BackgroundTasks,
    db: AsyncSession = Depends(get_db),
):
    """
    Send an OTP to the provided email address for registration or password reset.

    Validates email format and checks user existence based on the purpose.

    Args:
        data (SendOtpRequest): Email and purpose.
        background_tasks (BackgroundTasks): Task handler for sending email asynchronously.
        db (AsyncSession): Database session.

    Returns:
        dict: Confirmation message.

    Raises:
        HTTPException: If email format is invalid or if user existence check fails.
    """
    # 1. Validate Email Regex
    if not re.match(EMAIL_REGEX, data.email):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST, 
            detail="Invalid email format. Use college email (cb.sc.u4cseXXXXX@...)."
        )

    # 2. Check existence based on purpose
    result = await db.execute(select(Student).where(Student.email == data.email))
    student = result.scalar_one_or_none()

    if data.purpose == "REGISTER":
        if student:
            raise HTTPException(status_code=400, detail="Email already registered. Please login.")
    elif data.purpose == "RESET_PASSWORD":
        if not student:
            raise HTTPException(status_code=404, detail="Email not found. Please register.")
    
    # 3. Generate and Save OTP
    otp_code = generate_otp()
    expires_at = datetime.utcnow() + timedelta(minutes=5)
    
    # Invalidate old OTPs
    # (Optional: delete or mark used, but we just check latest valid one usually)
    
    new_otp = OTP(
        email=data.email,
        otp_code=otp_code,
        expires_at=expires_at,
        is_used=False
    )
    db.add(new_otp)
    await db.commit()
    
    # 4. Send Email
    print(f"Sending OTP to {data.email}...")
    await send_otp_email(data.email, otp_code, background_tasks)

    return {"message": "OTP sent successfully"}


async def verify_otp_logic(email: str, otp: str, db: AsyncSession):
    # Check latest valid OTP
    result = await db.execute(
        select(OTP).where(
            and_(
                OTP.email == email,
                OTP.otp_code == otp,
                OTP.is_used == False,
                OTP.expires_at > datetime.utcnow()
            )
        ).order_by(OTP.created_at.desc()) # Get latest
    )
    valid_otp = result.scalars().first()
    
    if not valid_otp:
        raise HTTPException(status_code=400, detail="Invalid or expired OTP")
    
    return valid_otp

@router.post("/verify-otp")
async def verify_otp_endpoint(
    data: VerifyOtpRequest,
    db: AsyncSession = Depends(get_db),
):
    """
    Verify the validity of an OTP.

    Args:
        data (VerifyOtpRequest): Email and OTP code.
        db (AsyncSession): Database session.

    Returns:
        dict: Confirmation message if verified.

    Raises:
        HTTPException: If OTP is invalid or expired.
    """
    await verify_otp_logic(data.email, data.otp, db)
    return {"message": "OTP verified"}

@router.post("/register/complete")
async def complete_registration(
    data: RegisterCompleteRequest,
    db: AsyncSession = Depends(get_db),
):
    """
    Complete the student registration process.

    Verifies OTP again, checks for duplicate user, marks OTP as used, hashes password, and creates student record.

    Args:
        data (RegisterCompleteRequest): Registration details including OTP and password.
        db (AsyncSession): Database session.

    Returns:
        dict: Success message.

    Raises:
        HTTPException: If user exists, passwords don't match, or OTP is invalid.
    """
    # Verify OTP again (security: ensure they can't bypass verify step)
    otp_record = await verify_otp_logic(data.email, data.otp, db)
    
    # Double check user doesn't exist
    result = await db.execute(select(Student).where(Student.email == data.email))
    if result.scalar_one_or_none():
        raise HTTPException(status_code=400, detail="User already exists")

    if data.password != data.confirm_password:
        raise HTTPException(status_code=400, detail="Passwords do not match")

    # Mark OTP as used
    otp_record.is_used = True
    
    # Create Student
    reg_no = extract_register_no(data.email)
    hashed_pwd = get_password_hash(data.password)
    
    new_student = Student(
        email=data.email,
        register_no=reg_no,
        name=data.name,
        hashed_password=hashed_pwd,
        is_active=True
    )
    db.add(new_student)
    await db.commit()
    
    return {"message": "Registration successful. Please login."}

@router.post("/login", response_model=LoginResponse)
async def login(
    data: LoginRequest,
    db: AsyncSession = Depends(get_db),
):
    """
    Authenticate a student with secure credential validation.

    Performs a lookup for the student by email, verifies the hashed password
    using bcrypt, and checks account activity status effectively.

    Args:
        data (LoginRequest): Login credentials containing email and password.
        db (AsyncSession): Database session for user lookup.

    Returns:
        LoginResponse: Access token (JWT) and essential student details.

    Raises:
        HTTPException: 
            - 401: If credentials are invalid.
            - 403: If the account is marked inactive.
    """
    result = await db.execute(
        select(Student).where(Student.email == data.email)
    )
    student = result.scalar_one_or_none()

    if not student:
        raise HTTPException(status_code=401, detail="Invalid credentials")
        
    if not verify_password(data.password, student.hashed_password):
        raise HTTPException(status_code=401, detail="Invalid credentials")
    
    if not student.is_active:
        raise HTTPException(status_code=403, detail="Account inactive")

    token = create_access_token({"sub": student.email, "student_id": student.id})

    # Ensure register_no is populated for response if it was null (e.g. old data)
    reg_no = student.register_no if student.register_no else extract_register_no(student.email)

    return {
        "access_token": token,
        "token_type": "bearer",
        "student_name": student.name,
        "register_no": reg_no,
        "email": student.email,
        "profile_image": student.profile_image,
        "role": get_user_role(student.email)
    }

@router.post("/reset-password/complete")
async def reset_password_complete(
    data: ResetPasswordCompleteRequest,
    db: AsyncSession = Depends(get_db),
):
    """
    Complete the password reset process.

    Args:
        data (ResetPasswordCompleteRequest): details including OTP and new password.
        db (AsyncSession): Database session.

    Returns:
        dict: Success message.

    Raises:
        HTTPException: If passwords don't match or student not found.
    """
    # Verify OTP
    otp_record = await verify_otp_logic(data.email, data.otp, db)
    
    if data.new_password != data.confirm_password:
         raise HTTPException(status_code=400, detail="Passwords do not match")

    result = await db.execute(
        select(Student).where(Student.email == data.email)
    )
    student = result.scalar_one_or_none()
    
    if not student:
        raise HTTPException(status_code=404, detail="Student not found")

    otp_record.is_used = True
    student.hashed_password = get_password_hash(data.new_password)
    await db.commit()

    return {"message": "Password updated successfully"}


@router.post("/qr-login", response_model=QRLoginResponse)
async def qr_login(
    data: QRLoginRequest,
    background_tasks: BackgroundTasks,
    db: AsyncSession = Depends(get_db),
):
    """
    Authenticate or Register using a specific QR code format (Amrita ID Card).

    - If user exists, logs them in directly.
    - If user does not exist, triggers registration flow by sending an OTP.

    Args:
        data (QRLoginRequest): QR code data.
        background_tasks (BackgroundTasks): Task handler.
        db (AsyncSession): Database session.

    Returns:
        QRLoginResponse: Status of login or registration prompt.

    Raises:
        HTTPException: If QR format is invalid.
    """
    # 1. Parse QR Code (Format: CB.SC.U4CSE23523)
    # We expect format like "CB.SC.XXXXX..."
    # Convert to email: cb.sc.u4cse23523@cb.students.amrita.edu
    
    raw_id = data.qr_code.strip()
    
    # Basic Validation: Must contain dots, usually starts with CB
    if not (raw_id.lower().startswith("cb.") and "." in raw_id):
        raise HTTPException(status_code=400, detail="Invalid ID Card QR Format")
        
    normalized_id = raw_id.lower()
    email = f"{normalized_id}@cb.students.amrita.edu"
    
    # 2. Check if user exists
    result = await db.execute(select(Student).where(Student.email == email))
    student = result.scalar_one_or_none()
    
    if student and student.is_active:
        # ✅ CASE A: USER EXISTS -> DIRECT LOGIN (Bypass Password as requested)
        token = create_access_token({"sub": student.email, "student_id": student.id})
        return {
            "status": "LOGIN_SUCCESS",
            "access_token": token,
            "email": student.email,
            "student_name": student.name,
            "register_no": student.register_no,
            "message": "Login Successful",
            "role": get_user_role(student.email),
            "username": student.name
        }
        
    else:
        # ⚠️ CASE B: USER DOES NOT EXIST -> REGISTER FLOW (Send OTP)
        # Verify it's a valid format for our regex if needed, or just trust the QR + Email domain
        
        # Trigger OTP logic
        otp_code = generate_otp()
        expires_at = datetime.utcnow() + timedelta(minutes=5)
        
        new_otp = OTP(
            email=email,
            otp_code=otp_code,
            expires_at=expires_at,
            is_used=False
        )
        db.add(new_otp)
        await db.commit()
        
        print(f"Sending OTP to {email} (QR Flow)...")
        await send_otp_email(email, otp_code, background_tasks)
        
        return {
            "status": "OTP_SENT",
            "email": email,
            "message": f"User not found. OTP sent to {email} to register."
        }