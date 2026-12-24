# Sprint 1 Walkthrough - Smart Cafeteria

## Overview
This walkthrough details the work completed to prepare the **Smart Cafeteria** project for Sprint 1 delivery. The focus was on enabling testing, generating required documentation, and verifying the system's readiness without altering the core application logic.

## 1. Testing Setup (Requirement: One Testing Tool)
We implementing **pytest** as the testing framework for the backend.

### Changes Made
- **Dependencies**: Added `pytest`, `pytest-asyncio`, `httpx`, `asyncpg`, `aiosqlite`, `greenlet` to `requirements.txt`.
- **Configuration**: Created `tests/conftest.py` for async database fixtures and `pytest.ini` for environment setup.
- **Test Suite**: Created `tests/test_auth.py` covering:
    - Root Endpoint Availability
    - Admin Login Success
    - OTP Validation Error Handling

### 3. Admin Panel UI Refinements
- **Station Queue**: 
    - Full-width cards with horizontal layout.
    - **Serve Button** anchored to the far right.
    - **Expandable Details**: Downward arrow reveals a spacious grid of order items.
- **Pending Orders**:
    - **Split View**: Orders are now separated into **Today** and **Tomorrow** columns for better organization.
    - **Token Details Modal**: Shows detailed slot info.
- **Kitchen View**:
    - **Dedicated Tab**: "Kitchen View" tab added to the sidebar.
    - **Split Prep List**: Automatically splits prep items into **Today** and **Tomorrow** columns.
- **Error Handling**: Displays specific backend error messages (e.g., "Slot not started yet").

## 4. Testing
### 4.1 Backend Tests
```bash
cd smart-cafeteria-backend
source venv/bin/activate
pytest
```
*Expected Output:*
```
tests/test_auth.py::test_root_endpoint PASSED
tests/test_auth.py::test_send_otp_invalid_email PASSED
tests/test_auth.py::test_admin_login_success PASSED
tests/test_slots.py::test_slot_buffer_logic PASSED
tests/test_scheduler.py::test_slot_generation_logic PASSED
tests/test_arrival.py::test_mark_arrived_window_logic PASSED
```

## 2. Feature Implementation
### 2.1 Slot Buffer
- **Logic**: Slots starting in < 20 mins are hidden.

### 2.2 Automatic Slot Creation
- **Solution**: Implemented `app/utils/scheduler.py` using `apscheduler`.
- **Schedule**: Runs daily at **12:00 AM** to generate slots for the **next day**.
- **Startup Check**: Runs automatically on server startup to ensure slots exist (idempotent).
- **Verification**: `tests/test_scheduler.py` verifies correct slot generation and prevents duplicates.

### 2.3 Slot Arrival Window
- **Logic**: 
    - **Early**: Check-in allowed up to **10 minutes before** Slot Start. (Rejected if > 10 mins early).
    - **Late**: Check-in rejected and marked `NO_SHOW` if `Current Time > Slot End + 60 mins`.
- **Verification**: `tests/test_arrival.py` mocks time to verify strict enforcement.

## 3. Documentation & UML
We generated comprehensive documentation in `project_docs.md`.

### Artifacts Created
- **Class Diagram**: Detailing the relationships between `Student`, `Order`, `Token`, and `Slot`.
- **Use Case Diagram**: Showing interactions for Students, Staff, and Admin.
- **Sequence Diagram**: Visualizing the complete Order -> Pay -> Token flow.
- **Activity Diagram**: Tracking the lifecycle of a Token (Pending -> Arrived -> Served).
- **Design Thinking**: Added a section applying "The Design of Everyday Things" principles to the project.

## 3. Project Assessment
- **Backend**: Fully functional Auth, Order, and Queue modules. Connectivity verified.
- **Frontend (Flutter)**: `ApiService` is robust and ready.
- **Admin (React)**: Feature-complete for queue management.

## Conclusion
The project is **Ready for Sprint 1**. All code requirements are met, testing is enabled, and documentation is complete.
