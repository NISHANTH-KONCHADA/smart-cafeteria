# Smart Cafeteria - Sprint 1 Documentation

## 1. Project Overview
Smart Cafeteria is a comprehensive system designed to streamline cafeteria operations through digital ordering, payment processing, and real-time queue management.

## 2. UML Diagrams (Mermaid.js)

### 2.1 Class Diagram (Data Model)
Represents the core database entities and their relationships.

```mermaid
classDiagram
    class Student {
        +int id
        +String email
        +String name
        +String register_no
        +String hashed_password
        +List~Order~ orders
    }

    class Order {
        +int id
        +int student_id
        +int slot_id
        +Decimal total_amount
        +OrderStatus status
        +String payment_id
        +List~OrderItem~ order_items
        +Token token
    }

    class MenuItem {
        +int id
        +String name
        +Decimal price
        +Boolean is_available
        +MenuCategory category
    }

    class Slot {
        +int id
        +Time start_time
        +Time end_time
        +int capacity
        +Date date
    }

    class Token {
        +int id
        +String token_number
        +TokenStatus status
        +DateTime arrival_time
    }

    Student "1" -- "*" Order : places
    Slot "1" -- "*" Order : allocated_to
    Order "1" -- "*" MenuItem : contains (via OrderItem)
    Order "1" -- "1" Token : generates
```

### 2.2 Use Case Diagram
Validates the functional requirements for Students and Admin/Staff.

```mermaid
usecaseDiagram
    actor Student
    actor "Kitchen Staff" as Staff
    actor Admin

    package "Smart Cafeteria System" {
        usecase "Login / Register (OTP)" as UC1
        usecase "View Menu" as UC2
        usecase "Book Time Slot" as UC3
        usecase "Place Order" as UC4
        usecase "Pay Online" as UC5
        usecase "Receive Token" as UC6
        usecase "Check-in (Arrive)" as UC7
        usecase "View Queue Position" as UC8
        
        usecase "Manage Menu" as UC9
        usecase "Manage Slots" as UC10
        usecase "Serve Order" as UC11
    }

    Student --> UC1
    Student --> UC2
    Student --> UC3
    Student --> UC4
    Student --> UC5
    Student --> UC6
    Student --> UC7
    Student --> UC8

    Admin --> UC9
    Admin --> UC10
    
    Staff --> UC11
```

### 2.3 Sequence Diagram (Ordering Flow)
Visualizes the interaction between the Student, System, and Database during an order.

```mermaid
sequenceDiagram
    participant Student
    participant API
    participant Database

    Student->>API: POST /orders (Select Items + Slot)
    API->>Database: Check Slot Capacity & Item Stock
    Database-->>API: OK
    API->>Database: Create Order (PENDING)
    Database-->>API: Order ID Created
    API-->>Student: Return Order Details (Payment Pending)

    Student->>API: POST /orders/{id}/pay (Payment ID)
    API->>Database: Update Order Status -> PAID
    API->>Database: Generate Token (TOK-123)
    Database-->>API: Token Details
    API-->>Student: Return Token + Receipt
```

### 2.4 Activity Diagram (Queue Lifecycle)
Shows the flow of a Token from creation to completion.

```mermaid
stateDiagram-v2
    [*] --> Pending: Order Paid
    Pending --> Arrived: Student Scans QR / Clicks "Arrive"
    Arrived --> Waiting: Added to Active Queue
    Waiting --> Served: Kitchen Staff marks "Serve Next"
    Served --> [*]: Order Completed
```

## 3. Testing Strategy
- **Tool Used**: `pytest` (Backend Unit/Integration Testing)
- **Scope**: Authentication, Order Creation, and API responsiveness.
- **Mocking**: Database sessions are mocked using `sqlite+aiosqlite` in memory for safe, fast testing.

## 4. Design Thinking (User-Centric Approach)
Based on "The Design of Everyday Things" principles:

### 4.1 Empathize (The User Problem)
- **Students**: Frustrated by long queues, missing classes, and uncertain wait times.
- **Kitchen Staff**: Overwhelmed by unpredictable bursts of orders and chaotic token calling.

### 4.2 Define (The Core Need)
We need a system that:
- **Decouples ordering from pickup** (Pre-ordering).
- **Provides visibility** (Real-time queue status).
- **Regulates flow** (Time slots).

### 4.3 Ideate (The Solution)
- **Slot-Based System**: Limits capacity per 30-min window to match kitchen throughput.
- **Digital Token**: Replaces shouting names with a clear, trackable number.
- **Live Updates**: Users can wait in class/library until their token is "Arrived" or "Ready".

  
### 4.4 Prototype & Test
- **MVP**: Authentication -> Order -> Token -> Serve.
- **Feedback Loop**: Admin dashboard shows peak times, allowing slot capacity adjustments.

