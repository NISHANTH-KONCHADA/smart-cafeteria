"""
Student 1: Sai Charan - Authentication Testing (pytest)
Tests for app.utils.security module (password hashing, JWT tokens)
"""

import pytest
from app.utils.security import verify_password, get_password_hash, create_access_token
from jose import jwt
from datetime import timedelta

class TestAuthentication:
    """Test suite for authentication utilities"""
    
    def test_password_hashing_returns_bcrypt_hash(self):
        """Test that get_password_hash returns a valid bcrypt hash"""
        password = "test_password_123"
        hashed = get_password_hash(password)
        
        # bcrypt hashes start with $2b$ and are 60 chars
        assert hashed.startswith("$2b$")
        assert len(hashed) == 60
        assert hashed != password  # Hash should be different from plain text
    
    def test_password_verification_matches_correctly(self):
        """Test that verify_password correctly matches plain text and hash"""
        password = "my_secure_password"
        hashed = get_password_hash(password)
        
        # Correct password should verify
        assert verify_password(password, hashed) == True
        
        # Incorrect password should not verify
        assert verify_password("wrong_password", hashed) == False
    
    def test_jwt_token_creation_returns_valid_string(self):
        """Test that create_access_token returns a valid JWT string"""
        data = {"sub": "user@example.com", "role": "student"}
        token = create_access_token(data)
        
        # JWT tokens have 3 parts separated by dots
        assert isinstance(token, str)
        assert len(token.split(".")) == 3
        
        # Decode and verify payload
        from app.utils.security import SECRET_KEY, ALGORITHM
        decoded = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        assert decoded["sub"] == "user@example.com"
        assert decoded["role"] == "student"
        assert "exp" in decoded  # Expiration should be set
