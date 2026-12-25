/**
 * @fileoverview Canteen Monitor Menu Display Preview.
 *
 * Renders a standalone digital signage preview mimicking how the live menu
 * appears on the canteen TV/monitor. Opened in a new tab via `/?view=menu-display`
 * from the Menu Management tab. Supports meal-period filtering, dark/light board
 * themes, sold-out visibility toggle, live 10s polling, and true fullscreen mode.
 *
 * @module MenuDisplayPreview
 */
import React, { useEffect, useMemo, useRef, useState } from 'react';
import {
    Maximize2, Minimize2, RefreshCw, Sun, Moon, Eye, EyeOff, Radio
} from 'lucide-react';
import * as api from '../api';

type MealFilter = 'ALL' | 'BREAKFAST' | 'LUNCH' | 'DINNER';
type BoardTheme = 'dark' | 'light';

const DISPLAY_CATEGORIES: { key: string; label: string }[] = [
    { key: 'MAIN_COURSE', label: 'Main Course' },
    { key: 'SNACKS', label: 'Snacks' },
    { key: 'BEVERAGES', label: 'Beverages' },
];

const MEAL_FILTER_OPTIONS: { key: MealFilter; label: string }[] = [
    { key: 'ALL', label: 'All Items' },
    { key: 'BREAKFAST', label: 'Breakfast' },
    { key: 'LUNCH', label: 'Lunch' },
    { key: 'DINNER', label: 'Dinner' },
];

const detectCurrentMeal = (): MealFilter => {
    const hour = new Date().getHours();
    if (hour >= 7 && hour < 11) return 'BREAKFAST';
    if (hour >= 11 && hour < 16) return 'LUNCH';
    if (hour >= 17 && hour < 22) return 'DINNER';
    return 'ALL';
};

const MenuDisplayPreview: React.FC = () => {
    const [items, setItems] = useState<any[]>([]);
    const [loading, setLoading] = useState(true);
    const [error, setError] = useState<string | null>(null);
    const [lastUpdated, setLastUpdated] = useState<Date | null>(null);
    const [now, setNow] = useState<Date>(new Date());

    const [mealFilter, setMealFilter] = useState<MealFilter>(detectCurrentMeal);
    const [theme, setTheme] = useState<BoardTheme>('dark');
    const [showSoldOut, setShowSoldOut] = useState(true);
    const [isFullscreen, setIsFullscreen] = useState(false);

    const boardRef = useRef<HTMLDivElement | null>(null);

    const fetchMenu = async () => {
        try {
            const data = await api.getMenu();
            setItems(Array.isArray(data) ? data : []);
            setError(null);
            setLastUpdated(new Date());
        } catch (err) {
            console.error('Menu display fetch failed', err);
            setError('Unable to reach menu service');
        } finally {
            setLoading(false);
        }
    };

    useEffect(() => {
        fetchMenu();
        const pollId = setInterval(fetchMenu, 10000);
        const clockId = setInterval(() => setNow(new Date()), 1000);
        return () => {
            clearInterval(pollId);
            clearInterval(clockId);
        };
    }, []);

    useEffect(() => {
        const prevTitle = document.title;
        document.title = 'Menu Display Preview — Smart Cafeteria';
        const onFsChange = () => setIsFullscreen(!!document.fullscreenElement);
        document.addEventListener('fullscreenchange', onFsChange);
        return () => {
            document.title = prevTitle;
            document.removeEventListener('fullscreenchange', onFsChange);
        };
    }, []);

    const toggleFullscreen = async () => {
        try {
            if (!document.fullscreenElement && boardRef.current) {
                await boardRef.current.requestFullscreen();
            } else if (document.fullscreenElement) {
                await document.exitFullscreen();
            }
        } catch (err) {
            console.error('Fullscreen toggle failed', err);
        }
    };

    const filteredByMeal = useMemo(() => {
        return items.filter((item) => {
            const qty = Number(item.quantity ?? 0);
            const available = item.is_available !== false && qty > 0;
            if (!showSoldOut && !available) return false;

            if (mealFilter === 'ALL') return true;
            const mealTypes: string[] = item.meal_types || ['ALL_DAY'];
            return mealTypes.includes('ALL_DAY') || mealTypes.includes(mealFilter);
        });
    }, [items, mealFilter, showSoldOut]);

    const mealLabel =
        mealFilter === 'ALL'
            ? 'Today’s Menu'
            : `${mealFilter.charAt(0) + mealFilter.slice(1).toLowerCase()} Menu`;

    const formattedTime = now.toLocaleTimeString([], {
        hour: '2-digit',
        minute: '2-digit',
    });
    const formattedDate = now.toLocaleDateString([], {
        weekday: 'short',
        day: 'numeric',
        month: 'short',
    });

    const formatPrice = (val: any) => {
        const num = Number(val);
        if (Number.isNaN(num)) return String(val ?? '');
        return Number.isInteger(num) ? `₹${num}` : `₹${num.toFixed(2)}`;
    };

    return (
        <div className="monitor-preview-page">
            {/* Compact control bar (hidden automatically when fullscreen) */}
            {!isFullscreen && (
                <div className="monitor-toolbar">
                    <div className="monitor-toolbar-left">
                        <span className="monitor-toolbar-badge">Monitor Preview</span>
                        <span className="monitor-toolbar-meta">16:9 Live Signage</span>
                    </div>

                    <div className="monitor-toolbar-controls">
                        <div className="monitor-segmented">
                            {MEAL_FILTER_OPTIONS.map((opt) => (
                                <button
                                    key={opt.key}
                                    type="button"
                                    className={mealFilter === opt.key ? 'active' : ''}
                                    onClick={() => setMealFilter(opt.key)}
                                >
                                    {opt.label}
                                </button>
                            ))}
                        </div>

                        <button
                            type="button"
                            className="monitor-ctrl-btn"
                            onClick={() => setShowSoldOut((v) => !v)}
                            title={showSoldOut ? 'Hide sold out items' : 'Show sold out items'}
                        >
                            {showSoldOut ? <Eye size={14} /> : <EyeOff size={14} />}
                            <span>{showSoldOut ? 'Sold out: On' : 'Sold out: Off'}</span>
                        </button>

                        <button
                            type="button"
                            className="monitor-ctrl-btn"
                            onClick={() => setTheme((t) => (t === 'dark' ? 'light' : 'dark'))}
                            title="Switch board theme"
                        >
                            {theme === 'dark' ? <Sun size={14} /> : <Moon size={14} />}
                            <span>{theme === 'dark' ? 'Light' : 'Dark'}</span>
                        </button>

                        <button
                            type="button"
                            className="monitor-ctrl-btn"
                            onClick={fetchMenu}
                            title="Refresh menu now"
                        >
                            <RefreshCw size={14} />
                        </button>

                        <button
                            type="button"
                            className="monitor-ctrl-btn primary"
                            onClick={toggleFullscreen}
                            title="Open true fullscreen on monitor"
                        >
                            <Maximize2 size={14} />
                            <span>Fullscreen</span>
                        </button>
                    </div>
                </div>
            )}

            {/* Monitor bezel wrapper */}
            <div className={`monitor-stage ${isFullscreen ? 'is-fullscreen' : ''}`}>
                <div
                    ref={boardRef}
                    className={`monitor-board theme-${theme} ${isFullscreen ? 'is-fullscreen' : ''}`}
                >
                    {/* Top accent bar */}
                    <div className="board-accent-line" />

                    {/* Signage header */}
                    <header className="board-header">
                        <div className="board-brand">
                            <div className="board-logo">SC</div>
                            <div>
                                <div className="board-title">Smart Cafeteria</div>
                                <div className="board-subtitle">{mealLabel}</div>
                            </div>
                        </div>

                        <div className="board-header-right">
                            <div className="board-live-pill">
                                <Radio size={13} />
                                <span>LIVE</span>
                            </div>
                            <div className="board-clock">
                                <div className="board-time">{formattedTime}</div>
                                <div className="board-date">{formattedDate}</div>
                            </div>
                            {isFullscreen && (
                                <button
                                    type="button"
                                    className="board-fs-exit"
                                    onClick={toggleFullscreen}
                                    title="Exit fullscreen"
                                >
                                    <Minimize2 size={16} />
                                </button>
                            )}
                        </div>
                    </header>

                    {/* Signage body */}
                    <div className="board-body">
                        {loading ? (
                            <div className="board-state">Loading live menu…</div>
                        ) : error ? (
                            <div className="board-state">{error}</div>
                        ) : (
                            <div className="board-columns">
                                {DISPLAY_CATEGORIES.map(({ key, label }) => {
                                    const catItems = filteredByMeal
                                        .filter((item) => (item.category || 'SNACKS') === key)
                                        .sort((a, b) => {
                                            const aAvail = a.is_available !== false && Number(a.quantity ?? 0) > 0;
                                            const bAvail = b.is_available !== false && Number(b.quantity ?? 0) > 0;
                                            if (aAvail !== bAvail) return aAvail ? -1 : 1;
                                            return String(a.name).localeCompare(String(b.name));
                                        });

                                    return (
                                        <section key={key} className="board-column">
                                            <div className="board-col-header">
                                                <h3>{label}</h3>
                                                <span className="board-col-count">{catItems.length}</span>
                                            </div>

                                            <div className="board-item-list">
                                                {catItems.length === 0 ? (
                                                    <div className="board-empty-col">No items available</div>
                                                ) : (
                                                    catItems.map((item) => {
                                                        const isAvailable =
                                                            item.is_available !== false &&
                                                            Number(item.quantity ?? 0) > 0;
                                                        return (
                                                            <div
                                                                key={item.id}
                                                                className={`board-item-row ${!isAvailable ? 'sold-out' : ''}`}
                                                            >
                                                                <div className="board-item-info">
                                                                    <div className="board-item-name-line">
                                                                        <span
                                                                            className={`board-avail-dot ${isAvailable ? 'in' : 'out'}`}
                                                                        />
                                                                        <span className="board-item-name">
                                                                            {item.name}
                                                                        </span>
                                                                        {!isAvailable && (
                                                                            <span className="board-sold-tag">
                                                                                Sold out
                                                                            </span>
                                                                        )}
                                                                    </div>
                                                                    {item.description && (
                                                                        <p className="board-item-desc">
                                                                            {item.description}
                                                                        </p>
                                                                    )}
                                                                </div>
                                                                <div className="board-item-price">
                                                                    {formatPrice(item.price)}
                                                                </div>
                                                            </div>
                                                        );
                                                    })
                                                )}
                                            </div>
                                        </section>
                                    );
                                })}
                            </div>
                        )}
                    </div>

                    {/* Signage footer */}
                    <footer className="board-footer">
                        <span>Pre-order &amp; book your slot in the Smart Cafeteria app</span>
                        <span>
                            {lastUpdated
                                ? `Updated ${lastUpdated.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', second: '2-digit' })} · Auto-refresh 10s`
                                : 'Connecting…'}
                        </span>
                    </footer>
                </div>
                {!isFullscreen && <div className="monitor-stand" />}
            </div>
        </div>
    );
};

export default MenuDisplayPreview;
