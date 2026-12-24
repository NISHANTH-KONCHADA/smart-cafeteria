# Testing Instructions

This project uses `pytest` for automated testing of the Backend API.

## Prerequisites
- Python 3.10+
- Virtual Environment (Recommended)

## Setup
1. Navigate to the backend directory:
   ```bash
   cd smart-cafeteria-backend
   ```

2. Create and activate a virtual environment:
   ```bash
   python3 -m venv venv
   source venv/bin/activate  # macOS/Linux
   # venv\Scripts\activate   # Windows
   ```

3. Install dependencies (including testing tools):
   ```bash
   pip install -r requirements.txt
   ```

## Running Tests
To run all tests:
```bash
pytest
```

To run specific tests:
```bash
pytest tests/test_auth.py
```

## Test Scope
- **Auth Module**: Verifies Login, Registration (OTP), and Admin Access.
- **Database**: Uses an in-memory SQLite database for safe testing without affecting real data.
