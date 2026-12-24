from typing import Optional
from pydantic import BaseModel, EmailStr

class SendOtpRequest(BaseModel):
    """
    Schema for requesting an OTP.

    Attributes:
        email (EmailStr): Email address to send the OTP to.
        purpose (str): Purpose of the OTP ("REGISTER" or "RESET_PASSWORD").
    """
    email: EmailStr
    purpose: str = "REGISTER"  # REGISTER or RESET_PASSWORD

class VerifyOtpRequest(BaseModel):
    """
    Schema for verifying an OTP.

    Attributes:
        email (EmailStr): Email address associated with the OTP.
        otp (str): The OTP code to verify.
    """
    email: EmailStr
    otp: str

class RegisterCompleteRequest(BaseModel):
    """
    Schema for completing user registration.

    Attributes:
        email (EmailStr): User's email address.
        otp (str): Verified OTP code.
        name (str): User's full name.
        password (str): New password.
        confirm_password (str): Confirmation of the new password.
    """
    email: EmailStr
    otp: str
    name: str # Added name
    password: str
    confirm_password: str

class ResetPasswordCompleteRequest(BaseModel):
    """
    Schema for completing password reset.

    Attributes:
        email (EmailStr): User's email address.
        otp (str): Verified OTP code.
        new_password (str): New password.
        confirm_password (str): Confirmation of the new password.
    """
    email: EmailStr
    otp: str
    new_password: str
    confirm_password: str

class LoginRequest(BaseModel):
    """
    Schema for user login.

    Attributes:
        email (EmailStr): User's email address.
        password (str): User's password.
    """
    email: EmailStr
    password: str

class LoginResponse(BaseModel):
    """
    Schema for login response.

    Attributes:
        access_token (str): JWT access token.
        token_type (str): Type of token (default "bearer").
        student_name (str): Name of the logged-in student.
        register_no (str): Registration number (derived from email).
        email (str): User's email address.
        role (str): User role ("student" or "faculty").
    """
    access_token: str
    token_type: str = "bearer"
    student_name: str
    register_no: str # Derived from email
    email: str
    profile_image: Optional[str] = None
    role: str = "student"

class StudentUpdate(BaseModel):
    """
    Schema for updating student profile.

    Attributes:
        profile_image (Optional[str]): New profile image URL.
        name (Optional[str]): Updated name.
        phone (Optional[str]): Phone number.
        course (Optional[str]): Course name.
        batch (Optional[str]): Batch/year.
    """
    profile_image: Optional[str] = None
    name: Optional[str] = None
    phone: Optional[str] = None
    course: Optional[str] = None
    batch: Optional[str] = None


class StudentProfileResponse(BaseModel):
    """
    Schema for student profile response from GET /auth/me.
    """
    id: int
    name: str
    email: str
    register_no: Optional[str] = None
    profile_image: Optional[str] = None
    phone: Optional[str] = None
    course: Optional[str] = None
    batch: Optional[str] = None
    role: str = "student"

    class Config:
        from_attributes = True


class ContactQueryCreate(BaseModel):
    """
    Schema for submitting a contact/support query.

    Attributes:
        query_text (str): The support message.
    """
    query_text: str

class ResetPasswordRequest(BaseModel):
    """
    Schema for initializing password reset.

    Attributes:
        email (EmailStr): Email address to reset password for.
    """
    email: EmailStr

class AdminLoginResponse(BaseModel):
    """
    Schema for admin login response.

    Attributes:
        access_token (str): JWT access token.
        token_type (str): Type of token (default "bearer").
        role (str): User role (e.g., "admin").
        username (str): Admin username.
    """
    access_token: str
    token_type: str = "bearer"
    role: str
    username: str

class QRLoginRequest(BaseModel):
    """
    Schema for QR code based login.

    Attributes:
        qr_code (str): The scanned QR code string.
    """
    qr_code: str

class QRLoginResponse(BaseModel):
    """
    Schema for QR login response.

    Attributes:
        status (str): Login status ("LOGIN_SUCCESS" or "OTP_SENT").
        access_token (Optional[str]): JWT access token if success.
        email (Optional[str]): Email address if OTP sent.
        message (str): Status message.
        student_name (Optional[str]): Student name if success.
        register_no (Optional[str]): Register number if success.
        token_type (str): Token type.
        role (str): User role ("student" or "faculty").
        username (Optional[str]): Username if success.
    """
    status: str  # "LOGIN_SUCCESS" or "OTP_SENT"
    access_token: Optional[str] = None
    email: Optional[str] = None
    message: str
    student_name: Optional[str] = None
    register_no: Optional[str] = None
    token_type: str = "bearer"
    role: str = "student"
    username: Optional[str] = None