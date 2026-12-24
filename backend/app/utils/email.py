from fastapi import BackgroundTasks
from fastapi_mail import FastMail, MessageSchema, ConnectionConfig, MessageType
from app.config import settings

# Configuration
conf = ConnectionConfig(
    MAIL_USERNAME=settings.MAIL_USERNAME,
    MAIL_PASSWORD=settings.MAIL_PASSWORD,
    MAIL_FROM=settings.MAIL_FROM,
    MAIL_PORT=settings.MAIL_PORT,
    MAIL_SERVER=settings.MAIL_SERVER,
    MAIL_STARTTLS=True,
    MAIL_SSL_TLS=False,
    USE_CREDENTIALS=True,
    VALIDATE_CERTS=True
)

async def send_otp_email(email: str, otp: str, background_tasks: BackgroundTasks):
    """
    Send an OTP email asynchronously using background tasks.

    Constructs an HTML email with the OTP and queues it for sending.

    Args:
        email (str): Recipient email address.
        otp (str): The One-Time Password to send.
        background_tasks (BackgroundTasks): FastAPI background task handler.
    """
    html = f"""
    <html>
        <body>
            <div style="font-family: Arial, sans-serif; padding: 20px; color: #333;">
                <h2 style="color: #8B0037;">Smart Cafeteria Verification</h2>
                <p>Hello,</p>
                <p>Your OTP for verification is:</p>
                <h1 style="color: #8B0037; letter-spacing: 5px;">{otp}</h1>
                <p>This OTP will expire in 5 minutes.</p>
                <p>If you did not request this, please ignore this email.</p>
                <br/>
                <p>Regards,<br/>Smart Canteen Team</p>
            </div>
        </body>
    </html>
    """

    message = MessageSchema(
        subject="Your OTP for Smart Cafeteria",
        recipients=[email],
        body=html,
        subtype=MessageType.html
    )

    fm = FastMail(conf)
    # Using background tasks to not block the request
    background_tasks.add_task(fm.send_message, message)
