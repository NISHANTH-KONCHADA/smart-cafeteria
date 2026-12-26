/**
 * @fileoverview Sidebar Navigation Component.
 *
 * Renders the left-hand navigation panel with role-based menu items.
 * Admin users see all tabs; staff users see only queue-related tabs.
 * Includes a slim collapsible icon rail with hover-to-expand and pin support.
 *
 * @module Sidebar
 */
import React, { useState, useEffect } from 'react';
import {
    UtensilsCrossed, CalendarClock, User, Camera,
    ClipboardList, Pizza, Utensils, Coffee, History, TrendingUp,
    PanelLeft
} from 'lucide-react';
import * as api from '../api';

interface SidebarProps {
    activeTab: string;
    setActiveTab: (tab: string) => void;
    mobileOpen?: boolean;
    onCloseMobile?: () => void;
}

interface NavItemDef {
    id: string;
    icon: React.ComponentType<{ size?: number; strokeWidth?: number }>;
    label: string;
    adminOnly?: boolean;
}

const Sidebar: React.FC<SidebarProps> = ({
    activeTab: activeTabProp,
    setActiveTab,
    mobileOpen = false,
    onCloseMobile,
}) => {
    const role = api.getRole();
    const isAdmin = role?.toUpperCase() === 'ADMIN';

    const [activeTabInternal, setActiveTabInternal] = useState(activeTabProp);
    const [pinned, setPinned] = useState(false);
    const [hovered, setHovered] = useState(false);

    const collapsed = !pinned && !hovered;

    useEffect(() => {
        setActiveTabInternal(activeTabProp);
    }, [activeTabProp]);

    const handleTabClick = (id: string) => {
        setActiveTabInternal(id);
        setActiveTab(id);
        onCloseMobile?.();
    };

    const navGroups: NavItemDef[][] = [
        [
            { id: 'pending', icon: ClipboardList, label: 'Pending Orders' },
            { id: 'prep', icon: UtensilsCrossed, label: 'Kitchen View' },
            { id: 'snacks', icon: Pizza, label: 'Snacks Station' },
            { id: 'main', icon: Utensils, label: 'Main Station' },
            { id: 'bev', icon: Coffee, label: 'Drinks Station' },
            { id: 'served', icon: History, label: 'Served History' },
        ],
        [
            { id: 'scanner', icon: Camera, label: 'QR Scanner' },
            { id: 'walkin', icon: User, label: 'Walk-in POS' },
        ],
        [
            { id: 'analytics', icon: TrendingUp, label: 'Analytics', adminOnly: true },
            { id: 'menu', icon: UtensilsCrossed, label: 'Menu Manager', adminOnly: true },
            { id: 'slots', icon: CalendarClock, label: 'Slot Manager', adminOnly: true },
        ],
    ];

    return (
        <>
            {mobileOpen && (
                <div
                    className="sidebar-backdrop"
                    onClick={onCloseMobile}
                    aria-hidden="true"
                />
            )}
            <div className={`sidebar-slot ${pinned ? 'pinned' : ''} ${mobileOpen ? 'mobile-open' : ''}`}>
                <aside
                    className={`sidebar ${collapsed && !mobileOpen ? 'collapsed' : 'expanded'} ${hovered && !pinned && !mobileOpen ? 'hover-open' : ''}`}
                    onMouseEnter={() => setHovered(true)}
                    onMouseLeave={() => setHovered(false)}
                >
                    <nav className="sidebar-nav">
                        {navGroups.map((group, groupIdx) => {
                            const visible = group.filter(item => !item.adminOnly || isAdmin);
                            if (visible.length === 0) return null;

                            return (
                                <React.Fragment key={groupIdx}>
                                    {groupIdx > 0 && <div className="sidebar-divider" />}
                                    <div className="sidebar-group">
                                        {visible.map(item => {
                                            const isActive = activeTabInternal === item.id;
                                            const Icon = item.icon;
                                            return (
                                                <button
                                                    key={item.id}
                                                    className={`nav-item ${isActive ? 'active' : ''}`}
                                                    onClick={() => handleTabClick(item.id)}
                                                    title={collapsed && !mobileOpen ? item.label : undefined}
                                                    aria-label={item.label}
                                                >
                                                    <Icon size={18} strokeWidth={isActive ? 2 : 1.65} />
                                                    {(!collapsed || mobileOpen) && <span className="nav-label">{item.label}</span>}
                                                </button>
                                            );
                                        })}
                                    </div>
                                </React.Fragment>
                            );
                        })}
                    </nav>

                    <div className="sidebar-footer">
                        <button
                            className={`nav-item sidebar-toggle ${pinned ? 'active' : ''}`}
                            onClick={() => {
                                if (mobileOpen) {
                                    onCloseMobile?.();
                                } else {
                                    setPinned(prev => !prev);
                                }
                            }}
                            title={mobileOpen ? 'Close menu' : pinned ? 'Unpin sidebar' : 'Pin sidebar open'}
                            aria-label={mobileOpen ? 'Close menu' : pinned ? 'Unpin sidebar' : 'Pin sidebar open'}
                        >
                            <PanelLeft size={18} strokeWidth={1.65} />
                            {(!collapsed || mobileOpen) && (
                                <span className="nav-label">
                                    {mobileOpen ? 'Close' : pinned ? 'Unpin' : 'Pin open'}
                                </span>
                            )}
                        </button>
                    </div>
                </aside>
            </div>
        </>
    );
};

export default Sidebar;
