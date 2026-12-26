/**
 * @fileoverview Admin Dashboard API Service Module.
 *
 * Provides all HTTP client functions for communicating with the Smart Cafeteria
 * FastAPI backend. Handles authentication token injection via Axios interceptors.
 *
 * @module api
 */

import axios from 'axios';
import {
    getDemoAnalyticsSummary,
    getDemoForecasting,
    getDemoDemandForecast,
    getDemoAccuracyReport,
} from './demoData';

/** Base URL for the backend API, configurable via environment variable. */
const API_BASE_URL = import.meta.env.VITE_API_BASE_URL || 'https://api.nkbuilds.live';

/** Pre-configured Axios instance with base URL for all API calls. */
const api = axios.create({
    baseURL: API_BASE_URL,
});

/**
 * Axios request interceptor that injects the admin JWT token
 * into the Authorization header of every outgoing request.
 */
api.interceptors.request.use((config) => {
    const token = localStorage.getItem('admin_token');
    if (token) {
        config.headers.Authorization = `Bearer ${token}`;
    }
    return config;
});

/**
 * Axios response interceptor that clears expired/invalid admin sessions on 401
 * and notifies App.tsx to return to the login screen.
 */
api.interceptors.response.use(
    (response) => response,
    (error) => {
        const status = error?.response?.status;
        const url: string = error?.config?.url || '';
        const isLoginRequest = url.includes('/auth/admin/login');
        if (status === 401 && !isLoginRequest && localStorage.getItem('admin_token')) {
            logout();
            window.dispatchEvent(new Event('admin-session-expired'));
        }
        return Promise.reject(error);
    }
);

/** Check whether the stored admin JWT exists and has not expired locally (or Demo Mode is active). */
export const hasValidAdminToken = (): boolean => {
    if (isDemoMode()) return true;
    const token = localStorage.getItem('admin_token');
    if (!token) return false;
    try {
        const parts = token.split('.');
        if (parts.length !== 3) return false;
        const payload = JSON.parse(atob(parts[1].replace(/-/g, '+').replace(/_/g, '/')));
        if (typeof payload.exp === 'number' && payload.exp * 1000 <= Date.now()) {
            logout();
            return false;
        }
        return true;
    } catch {
        logout();
        return false;
    }
};


/**
 * Authenticate an admin user and store credentials in localStorage.
 * @param {object} data - Login credentials with `email` and `password` fields.
 * @returns {Promise<object>} Response containing `access_token`, `role`, and `username`.
 */
export const adminLogin = async (data: any) => {
    const response = await api.post('/auth/admin/login', data);
    const { access_token, role, username } = response.data;
    localStorage.removeItem('admin_demo');
    localStorage.setItem('admin_token', access_token);
    localStorage.setItem('admin_role', role);
    localStorage.setItem('admin_user', username);
    return response.data;
};

/**
 * Log out the admin by clearing all stored credentials from localStorage.
 */
export const logout = () => {
    localStorage.removeItem('admin_token');
    localStorage.removeItem('admin_role');
    localStorage.removeItem('admin_user');
    localStorage.removeItem('admin_demo');
};

/** Returns true if the admin panel is running in read-only visitor Demo Mode. */
export const isDemoMode = () => localStorage.getItem('admin_demo') === 'true';

/** Enters read-only Demo Mode without real credentials or backend writes. */
export const enterDemoMode = () => {
    localStorage.removeItem('admin_token');
    localStorage.setItem('admin_demo', 'true');
    localStorage.setItem('admin_role', 'ADMIN');
    localStorage.setItem('admin_user', 'Demo Visitor');
};

const demoReadOnlyError = () => ({
    response: {
        data: {
            detail: 'Demo mode is read-only. Sign in with an admin account to make changes.',
        },
    },
});

const assertNotDemo = () => {
    if (isDemoMode()) {
        throw demoReadOnlyError();
    }
};

/** Retrieve the current admin's role from localStorage. */
export const getRole = () => localStorage.getItem('admin_role');

// --- ANALYTICS ---

/**
 * Fetch analytics summary data for a date range.
 * @param {string} [startDate] - ISO date string for the start of the range.
 * @param {string} [endDate] - ISO date string for the end of the range.
 * @returns {Promise<object>} Analytics summary including revenue, order counts, and trends.
 */
export const getAnalyticsSummary = async (startDate?: string, endDate?: string) => {
    if (isDemoMode()) return getDemoAnalyticsSummary();
    let url = '/analytics/summary';
    const params = [];
    if (startDate) params.push(`start_date=${startDate}`);
    if (endDate) params.push(`end_date=${endDate}`);

    if (params.length > 0) {
        url += `?${params.join('&')}`;
    }

    const response = await api.get(url);
    return response.data;
};

/**
 * Fetch ML-based demand forecasting data.
 * @returns {Promise<object>} Forecasting predictions for upcoming days.
 */
export const getForecasting = async () => {
    if (isDemoMode()) return getDemoForecasting();
    const response = await api.get('/analytics/forecasting');
    return response.data;
};

/**
 * Fetch ML demand forecast for a specific date.
 * @param {string} [targetDate] - ISO date string for the target date.
 * @returns {Promise<object>} Predicted demand data.
 */
export const getDemandForecast = async (targetDate?: string) => {
    if (isDemoMode()) return getDemoDemandForecast(targetDate);
    const url = targetDate
        ? `/analytics/demand-forecast?target_date=${targetDate}`
        : '/analytics/demand-forecast';
    const response = await api.get(url);
    return response.data;
};

/**
 * Fetch model accuracy report over a specified number of days.
 * @param {number} [days=7] - Number of historical days to evaluate.
 * @returns {Promise<object>} Accuracy metrics for the ML models.
 */
export const getAccuracyReport = async (days: number = 7) => {
    if (isDemoMode()) return getDemoAccuracyReport(days);
    const response = await api.get(`/analytics/accuracy?days=${days}`);
    return response.data;
};

/**
 * Fetch crowd density data per slot for a given date.
 * @param {string} [targetDate] - ISO date string for the target date.
 * @returns {Promise<object>} Crowd level data per slot.
 */
export const getSlotCrowd = async (targetDate?: string) => {
    const url = targetDate
        ? `/analytics/slot-crowd?target_date=${targetDate}`
        : '/analytics/slot-crowd';
    const response = await api.get(url);
    return response.data;
};


// --- QUEUE ---

/**
 * Fetch the current queue status including all active tokens.
 * @returns {Promise<object>} Queue status with token list and wait times.
 */
export const getQueueStatus = async () => {
    const response = await api.get('/queue/status');
    return response.data;
};

/**
 * Serve the next token in the global queue. (Legacy endpoint)
 * @returns {Promise<object>} Details of the served token.
 */
export const serveNext = async () => {
    assertNotDemo();
    const response = await api.post('/queue/serve-next');
    return response.data;
};

/**
 * Serve a specific token, optionally by food category.
 * @param {number} tokenId - ID of the token to mark as served.
 * @param {string} [category] - Optional food category to serve (e.g., "SNACKS").
 * @returns {Promise<object>} Updated token details.
 */
export const serveToken = async (tokenId: number, category?: string) => {
    assertNotDemo();
    const url = category ? `/queue/serve/${tokenId}?category=${category}` : `/queue/serve/${tokenId}`;
    const response = await api.post(url);
    return response.data;
};

// --- TOKENS ---

/**
 * Mark a token as arrived at the counter by token ID.
 * @param {number} tokenId - ID of the token.
 * @returns {Promise<object>} Updated token with arrival timestamp.
 */
export const markArrived = async (tokenId: number) => {
    assertNotDemo();
    const response = await api.post(`/tokens/${tokenId}/arrive`);
    return response.data;
};

/**
 * Mark a token as arrived by its display number (used by QR scanner).
 * @param {string} tokenNumber - Display token number (e.g., "A-123").
 * @returns {Promise<object>} Updated token details.
 */
export const markArrivedByNumber = async (tokenNumber: string) => {
    assertNotDemo();
    const response = await api.post(`/tokens/arrive-by-number`, { token_number: tokenNumber });
    return response.data;
};

/**
 * Fetch all tokens with PENDING status (paid but not yet arrived).
 * @returns {Promise<Array>} List of pending token objects.
 */
export const getPendingTokens = async () => {
    const response = await api.get('/queue/pending');
    return response.data;
};

/**
 * Fetch all tokens with ARRIVED status, optionally filtered by food category.
 * @param {string} [category] - Optional category filter.
 * @returns {Promise<Array>} List of arrived token objects.
 */
export const getArrivedTokens = async (category?: string) => {
    const url = category ? `/queue/arrived?category=${category}` : '/queue/arrived';
    const response = await api.get(url);
    return response.data;
};

/**
 * Fetch all tokens that have been served (historical data).
 * @returns {Promise<Array>} List of served token objects.
 */
export const getServedTokens = async () => {
    const response = await api.get('/queue/served');
    return response.data;
};

// --- MENU ---

/**
 * Fetch all menu items (including unavailable) for admin management.
 * @returns {Promise<Array>} List of all menu item objects.
 */
export const getMenu = async () => {
    // Admin Menu Manager needs ALL items (including unavailable) with no time filter
    const response = await api.get('/menu?available_only=false');
    return response.data;
};

/**
 * Fetch available menu items filtered by current time of day.
 * Used for walk-in POS to show only currently relevant items.
 * @returns {Promise<Array>} List of available menu items for the current meal period.
 */
export const getMenuForWalkIn = async () => {
    const now = new Date();
    const hh = String(now.getHours()).padStart(2, '0');
    const mm = String(now.getMinutes()).padStart(2, '0');
    const slot_time = `${hh}:${mm}`;
    const response = await api.get(`/menu?available_only=true&slot_time=${slot_time}`);
    return response.data;
};

/**
 * Create a new menu item.
 * @param {object} data - Menu item data (name, price, category, quantity, meal_types).
 * @returns {Promise<object>} The created menu item.
 */
export const createMenuItem = async (data: any) => {
    assertNotDemo();
    const response = await api.post('/menu', data);
    return response.data;
};

/**
 * Update an existing menu item.
 * @param {number} id - Menu item ID.
 * @param {object} data - Updated fields.
 * @returns {Promise<object>} The updated menu item.
 */
export const updateMenuItem = async (id: number, data: any) => {
    assertNotDemo();
    const response = await api.put(`/menu/${id}`, data);
    return response.data;
};

/**
 * Delete a menu item by ID.
 * @param {number} id - Menu item ID to delete.
 * @returns {Promise<object>} Deletion confirmation.
 */
export const deleteMenuItem = async (id: number) => {
    assertNotDemo();
    const response = await api.delete(`/menu/${id}`);
    return response.data;
};

// --- SLOTS ---

/**
 * Fetch available slots for a specific date.
 * @param {string} date - ISO date string (YYYY-MM-DD).
 * @returns {Promise<Array>} List of slot objects with remaining capacity.
 */
export const getSlots = async (date: string) => {
    const response = await api.get(`/slots/available?target_date=${date}`);
    return response.data;
};

/**
 * Create a new time slot.
 * @param {object} data - Slot data (start_time, end_time, capacity, date).
 * @returns {Promise<object>} The created slot.
 */
export const createSlot = async (data: any) => {
    assertNotDemo();
    const response = await api.post('/slots', slot_data_fix(data));
    return response.data;
};

/**
 * Update an existing time slot.
 * @param {number} id - Slot ID.
 * @param {object} data - Updated slot data.
 * @returns {Promise<object>} The updated slot.
 */
export const updateSlot = async (id: number, data: any) => {
    assertNotDemo();
    const response = await api.put(`/slots/${id}`, slot_data_fix(data));
    return response.data;
};

/**
 * Delete a time slot by ID.
 * @param {number} id - Slot ID to delete.
 * @returns {Promise<object>} Deletion confirmation.
 */
export const deleteSlot = async (id: number) => {
    assertNotDemo();
    const response = await api.delete(`/slots/${id}`);
    return response.data;
};

/**
 * Normalize slot time format by appending ":00" seconds if missing.
 * Ensures the backend receives HH:MM:SS format.
 * @param {object} data - Slot data with start_time and end_time fields.
 * @returns {object} Slot data with normalized time strings.
 */
const slot_data_fix = (data: any) => {
    return {
        ...data,
        start_time: data.start_time.length === 5 ? `${data.start_time}:00` : data.start_time,
        end_time: data.end_time.length === 5 ? `${data.end_time}:00` : data.end_time,
    };
};

// --- ORDERS ---

/**
 * Create a walk-in order (used by admin for counter sales).
 * @param {Array<{menu_item_id: number, quantity: number}>} items - List of items to order.
 * @returns {Promise<object>} The created order with token details.
 */
export const createWalkInOrder = async (items: { menu_item_id: number, quantity: number }[]) => {
    assertNotDemo();
    const response = await api.post('/orders/walk-in', { items });
    return response.data;
};

/** WebSocket URL for real-time queue updates, configurable via environment variable. */
export const WS_URL = import.meta.env.VITE_WS_URL || 'wss://api.nkbuilds.live/ws/queue';
