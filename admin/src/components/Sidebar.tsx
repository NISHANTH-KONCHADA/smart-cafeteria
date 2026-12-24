/**
 * @fileoverview Sidebar Navigation Component.
 *
 * Renders the left-hand navigation panel with role-based menu items.
 * Admin users see all tabs; staff users see only queue-related tabs.
 * Includes a live canteen crowd counter that polls every 15 seconds.
 *
 * @module Sidebar
 */
import React, { useState, useEffect } from 'react';
import {
    UtensilsCrossed, CalendarClock, LogOut, User, Camera,
    ClipboardList, Pizza, Utensils, Coffee, History, TrendingUp // Added TrendingUp
} from 'lucide-react';
import * as api from '../api';

interface SidebarProps {
    activeTab: string;
    setActiveTab: (tab: string) => void;
    onLogout: () => void;
}

const Sidebar: React.FC<SidebarProps> = ({ activeTab: activeTabProp, setActiveTab, onLogout }) => {
    const role = api.getRole();
    const username = localStorage.getItem('admin_user') || 'Staff';

    // Internal state to track active tab visually immediately
    const [activeTabInternal, setActiveTabInternal] = useState(activeTabProp);
    const [liveCount, setLiveCount] = useState<number | null>(null);

    // Sync if prop changes externally
    useEffect(() => {
        setActiveTabInternal(activeTabProp);
    }, [activeTabProp]);

    // Live Count Polling
    useEffect(() => {
        const fetchCount = async () => {
            try {
                const status = await api.getQueueStatus();
                setLiveCount(status.total_in_queue);
            } catch (e) {
                console.error("Status fetch failed", e);
            }
        };

        fetchCount();
        const interval = setInterval(fetchCount, 15000); // Poll every 15s
        return () => clearInterval(interval);
    }, []);

    const handleTabClick = (id: string) => {
        setActiveTabInternal(id);
        setActiveTab(id);
    };

    const menuItems = [
        { id: 'pending', icon: ClipboardList, label: 'Pending Orders' },
        { id: 'prep', icon: UtensilsCrossed, label: 'Kitchen View' },
        { id: 'snacks', icon: Pizza, label: 'Snacks Station' },
        { id: 'main', icon: Utensils, label: 'Main Station' },
        { id: 'bev', icon: Coffee, label: 'Drinks Station' },
        { id: 'served', icon: History, label: 'Served History' },

        { id: 'scanner', icon: Camera, label: 'QR Scanner' },
        { id: 'walkin', icon: User, label: 'Walk-in POS' },
        { id: 'analytics', icon: TrendingUp, label: 'Analytics', adminOnly: true },
        { id: 'menu', icon: UtensilsCrossed, label: 'Menu Manager', adminOnly: true },
        { id: 'slots', icon: CalendarClock, label: 'Slot Manager', adminOnly: true },
    ];

    return (
        <aside className="sidebar glass-card">
            <div className="sidebar-header">
                <div className="logo-container">
                    <div className="logo-icon">SC</div>
                    <span className="logo-text">Admin Panel</span>
                </div>
            </div>

            <nav className="sidebar-nav">
                {menuItems.map(item => {
                    if (item.adminOnly && role?.toUpperCase() !== 'ADMIN') return null;
                    const isActive = activeTabInternal === item.id;

                    return (
                        <button
                            key={item.id}
                            className={`nav-item ${isActive ? 'active' : ''}`}
                            onClick={() => handleTabClick(item.id)}
                        >
                            <item.icon size={20} />
                            <span>{item.label}</span>
                            {isActive && <div className="active-indicator" />}
                        </button>
                    )
                })}
            </nav>

            {/* LIVE CROWD STATUS */}
            <div className="sidebar-status-card" style={{
                margin: '15px 15px',
                padding: '12px',
                background: 'var(--surface-alt)',
                borderRadius: '12px',
                border: '1px solid var(--surface-border)'
            }}>
                <p style={{ fontSize: '0.7rem', color: 'var(--text-muted)', marginBottom: '6px', textTransform: 'uppercase', letterSpacing: '0.5px' }}>Live Canteen</p>
                <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                    <div style={{
                        width: '8px', height: '8px',
                        borderRadius: '50%', backgroundColor: '#22c55e',
                        boxShadow: '0 0 8px rgba(34, 197, 94, 0.6)'
                    }}></div>
                    <span style={{ fontSize: '1.2rem', fontWeight: 'bold', color: 'var(--text)', lineHeight: 1 }}>
                        {liveCount !== null ? liveCount : '-'}
                        <span style={{ fontSize: '0.8rem', fontWeight: 'normal', color: 'var(--text-faint)', marginLeft: '6px' }}>waiting</span>
                    </span>
                </div>
            </div>

            <div className="sidebar-footer">
                <div className="user-info">
                    <div className="user-badge" style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <div className="avatar-small" style={{ width: '30px', height: '30px', borderRadius: '50%', background: '#8B0037', color: 'white', display: 'flex', alignItems: 'center', justifyContent: 'center', fontWeight: 'bold' }}>
                            {username.charAt(0).toUpperCase()}
                        </div>
                        <div style={{ display: 'flex', flexDirection: 'column' }}>
                            <span className="username" style={{ fontSize: '0.9rem', fontWeight: 'bold' }}>{username}</span>
                            <span className="role" style={{ fontSize: '0.7rem', color: 'var(--text-muted)' }}>{role}</span>
                        </div>
                    </div>
                </div>
                <button className="nav-item logout" onClick={onLogout} style={{ marginTop: '10px' }}>
                    <LogOut size={20} />
                    <span style={{ marginLeft: '10px' }}>Logout</span>
                </button>
            </div>
        </aside>
    );
};

export default Sidebar;
