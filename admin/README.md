# Smart Cafeteria Admin Dashboard

A comprehensive administrative interface for the Smart Cafeteria management system. This dashboard enables canteen staff to manage orders, menus, time slots, and verify customer tokens in real-time.

![Smart Cafeteria Admin Interface](https://via.placeholder.com/800x400?text=Smart+Cafeteria+Admin+Dashboard)

## Table of Contents

| #   | Section                                                      |
| --- | ------------------------------------------------------------ |
| 1   | [Overview](#overview)                                        |
| 2   | [Problem & Solution](#problem--solution)                     |
| 3   | [Technology Stack](#technology-stack)                        |
| 4   | [System Architecture](#system-architecture)                  |
| 5   | [Key Features](#key-features)                                |
| 6   | [Quick Start](#quick-start)                                  |
| 7   | [Development Setup](#development-setup)                      |
| 8   | [Project Structure](#project-structure)                      |
| 9   | [API Integration](#api-integration)                          |

## Overview

The Smart Cafeteria Admin Dashboard is a modern, responsive web application designed regarding the administrative needs of a university or corporate cafeteria. It acts as the command center for canteen staff, providing tools to monitor order queues, update menu availability instantly, manage booking slots to prevent overcrowding, and verify digital meal tokens via QR scanning.

## Problem & Solution

### The Challenge
Managing a busy cafeteria involves multiple moving parts:
*   **Long Queues:** Customers waiting indefinitely without knowing their status.
*   **Menu Chaos:** Difficulty in updating daily specials or marking items as "sold out" instantly.
*   **Crowd Control:** Unregulated influx of students/staff during peak hours.
*   **Manual Verification:** Slow and error-prone process of verifying paper tokens or receipts.

### The Solution
This admin dashboard solves these issues by providing:
*   **Real-Time Queue Monitoring:** A live view of the queue with estimated wait times and "serve next" functionality.
*   **Digital Menu Management:** Instant updates to the menu visible to end-users.
*   **Slot Booking System:** Capability to define and manage time slots with capacity limits.
*   **QR Token Verification:** Fast and secure redemption of orders using a built-in QR scanner.

## Technology Stack

| Component | Technology | Purpose |
|-----------|------------|---------|
| **Frontend Framework** | React 19 + Vite | High-performance user interface |
| **Language** | TypeScript | Type-safe development |
| **Styling** | Custom CSS + Lucide Icons | Responsive and modern design |
| **Animations** | Framer Motion | Smooth UI transitions and interactions |
| **HTTP Client** | Axios | REST API communication |
| **Real-Time** | WebSocket | Live queue updates |
| **Hardware Integration** | @yudiel/react-qr-scanner | Camera access for QR token scanning |

## System Architecture

The application follows a modular component-based architecture integrated with a backend service.

```
┌─────────────────┐       REST API / WebSocket       ┌──────────────────┐
│  Admin React    │ <=============================>  │  Backend Server  │
│  Application    │          (FastAPI)               │  (Python/DB)     │
└────────┬────────┘                                  └──────────────────┘
         │
    ┌────┴────┐
    │ Modules │
    ├─────────┴──────┬──────────────────┬─────────────────┬────────────────┐
    │                │                  │                 │                │
┌───▼───┐        ┌───▼───┐          ┌───▼───┐         ┌───▼───┐        ┌───▼───┐
│ Login │        │ Queue │          │ Menu  │         │ Slots │        │ QR    │
│ Auth  │        │ Monitor          │ Manager         │ Manager        │ Scan  │
└───────┘        └───────┘          └───────┘         └───────┘        └───────┘
```

## Key Features

### 1. Live Queue Monitor
*   **Real-time Stats:** View total customers in queue and estimated wait time.
*   **WebSocket Integration:** Updates instantly without page refreshes.
*   **Order Processing:** "Serve Next" button to advance the queue and notify customers.

### 2. Menu Management
*   **CRUD Operations:** Add, edit, delete, and list menu items.
*   **Availability Toggle:** Instantly mark items as available or out of stock.
*   **Price & Description:** Manage pricing and detailed descriptions.

### 3. Slot Management
*   **Capacity Control:** Create time slots with specific user limits.
*   **Date Selection:** Plan slots for future dates.
*   **Efficiency:** Prevent overcrowding by regulating entry times.

### 4. QR Token Scanner
*   **Digital Verification:** Scan customer QR codes to verify orders.
*   **Status Updates:** Automatically marks tokens as "Arrived" or "Served".
*   **Error Handling:** Detects invalid or already used tokens.

## Quick Start

### Prerequisites
*   Node.js (v18 or higher)
*   npm or yarn
*   Running backend server (defaults to `http://127.0.0.1:8000`)

### Installation

1.  **Clone the repository**
    ```bash
    git clone https://github.com/NISHANTH-KONCHADA/smart-cafeteria-admin.git
    cd smart-cafeteria-admin
    ```

2.  **Install dependencies**
    ```bash
    npm install
    ```

3.  **Start the development server**
    ```bash
    npm run dev
    ```

4.  **Build for production**
    ```bash
    npm run build
    ```

## Development Setup

The application uses Vite for a fast development experience.

*   **Dev Server:** `npm run dev` - Starts local server at `http://localhost:5173`
*   **Linting:** `npm run lint` - Checks code quality using ESLint
*   **Type Check:** The build script includes a TypeScript check (`tsc -b`).

### Configuration
The API configuration is located in `src/api.ts`.
By default, it connects to:
*   **API URL:** `http://127.0.0.1:8000`
*   **WebSocket:** `ws://127.0.0.1:8000/ws/queue`

To change this, update the constants in `src/api.ts`.

## Project Structure

```
smart-cafeteria-admin/
├── public/                 # Static assets
├── src/
│   ├── assets/            # Images and icons
│   ├── components/        # React Components
│   │   ├── Login.tsx      # Authentication screen
│   │   ├── MenuManager.tsx# Menu CRUD interface
│   │   ├── QRScanner.tsx  # QR Code reader
│   │   ├── QueueMonitor.tsx # Live dashboard
│   │   ├── Sidebar.tsx    # Navigation
│   │   └── SlotManager.tsx# Time slot management
│   ├── api.ts             # API definitions and Axios setup
│   ├── App.tsx            # Main application logic & Routing
│   ├── main.tsx           # Entry point
│   ├── index.css          # Global styles
│   └── App.css            # Component styles
├── index.html             # HTML template
├── package.json           # Dependencies and scripts
├── tsconfig.json          # TypeScript configuration
└── vite.config.ts         # Vite configuration
```

## API Integration

The application expects a backend service with the following endpoints:

| Method | Endpoint | Description |
|--------|----------|-------------|
| **POST** | `/auth/admin/login` | Admin authentication |
| **GET** | `/queue/status` | Get current queue statistics |
| **POST** | `/queue/serve-next` | Advance the queue |
| **GET** | `/menu` | Fetch all menu items |
| **POST** | `/menu` | Create new menu item |
| **GET** | `/slots/available` | Get slots for a specific date |
| **POST** | `/tokens/{id}/arrive` | Mark a token as arrived (QR Scan) |

---

**Developed for Amrita Canteen Administration System**
