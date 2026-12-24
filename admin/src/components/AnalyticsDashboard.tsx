/**
 * @fileoverview Analytics Dashboard Component (Admin Only).
 *
 * Provides ML-powered business intelligence with three tabbed views:
 * - **Overview**: Revenue charts, order stats, and demand projection line graphs.
 * - **Preparation Planning**: Per-slot item quantity forecasts with weather context.
 * - **Accuracy Report**: Compares predicted vs actual order quantities with
 *   item-level accuracy percentages and visual bar charts.
 *
 * Uses Recharts for data visualisation and the backend analytics API for
 * ML-generated forecasts.
 *
 * @module AnalyticsDashboard
 */

import React, { useEffect, useState } from 'react';
import {
    BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer,
    LineChart, Line
} from 'recharts';
import {
    getAnalyticsSummary, getForecasting, getDemandForecast, getAccuracyReport
} from '../api';
import {
    TrendingUp, DollarSign, ShoppingBag, BrainCircuit,
    Activity, RefreshCw, ChefHat, Target, CloudSun
} from 'lucide-react';

type ActiveTab = 'overview' | 'preparation' | 'accuracy';

const WeatherBadge: React.FC<{ weather: any }> = ({ weather }) => {
    if (!weather) return null;
    const icon = weather.is_rainy ? '🌧️' : weather.is_hot ? '☀️' : weather.is_cold ? '❄️' : '🌤️';
    const bg = weather.is_rainy
        ? 'rgba(59, 130, 246, 0.2)'
        : weather.is_hot
            ? 'rgba(251, 146, 60, 0.2)'
            : weather.is_cold
                ? 'rgba(96, 165, 250, 0.2)'
                : 'rgba(34, 197, 94, 0.2)';
    return (
        <div style={{
            display: 'flex', alignItems: 'center', gap: '8px',
            background: bg, padding: '6px 14px', borderRadius: '20px',
            fontSize: '0.85rem', fontWeight: 600,
        }}>
            <span style={{ fontSize: '1.1rem' }}>{icon}</span>
            <span>{weather.condition} · {weather.temp_c}°C</span>
        </div>
    );
};

// ── TAB 1: Overview ──────────────────────────────────────────────
const OverviewTab: React.FC<{ summary: any; forecast: any }> = ({ summary, forecast }) => {
    const avgOrderValue = summary?.total_orders > 0
        ? (summary.total_revenue / summary.total_orders).toFixed(0)
        : 0;
    return (
        <>
            <div className="stats-grid" style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))', gap: '20px' }}>
                {[
                    { icon: <ShoppingBag className="text-primary" />, label: 'Orders in Range', value: summary?.total_orders || 0, prefix: '' },
                    { icon: <DollarSign style={{ color: '#22c55e' }} />, label: 'Total Revenue', value: summary?.total_revenue?.toFixed(0) || 0, prefix: '₹' },
                    { icon: <TrendingUp style={{ color: '#3b82f6' }} />, label: 'Avg. Booking Value', value: avgOrderValue, prefix: '₹' },
                    { icon: <Activity style={{ color: 'var(--primary)' }} />, label: 'Daily Avg Orders', value: summary?.total_orders > 0 ? (summary.total_orders / 7).toFixed(1) : 0, prefix: '' },
                ].map((s, i) => (
                    <div key={i} className="glass-card" style={{ padding: '20px', display: 'flex', flexDirection: 'column', gap: '10px' }}>
                        {s.icon}
                        <p style={{ margin: 0, fontSize: '0.8rem', opacity: 0.6, textTransform: 'uppercase' }}>{s.label}</p>
                        <h3 style={{ margin: 0, fontSize: '2rem', fontWeight: 900 }}>{s.prefix}{s.value}</h3>
                    </div>
                ))}
            </div>

            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(400px, 1fr))', gap: '20px' }}>
                <div className="glass-card" style={{ padding: '20px' }}>
                    <h4 style={{ marginBottom: '20px', opacity: 0.8 }}>Daily Sales Trend</h4>
                    <ResponsiveContainer width="100%" height={280}>
                        <BarChart data={summary?.daily_revenue || []}>
                            <CartesianGrid strokeDasharray="3 3" stroke="var(--surface-border)" vertical={false} />
                            <XAxis dataKey="date" stroke="var(--text-muted)" fontSize={12} tickFormatter={(v) => v.split('-').slice(1).join('/')} />
                            <YAxis stroke="var(--text-muted)" fontSize={12} />
                            <Tooltip contentStyle={{ background: 'var(--surface)', border: '1px solid var(--surface-border)', borderRadius: '8px' }} itemStyle={{ color: 'var(--text)' }} cursor={{ fill: 'rgba(139,0,55,0.06)' }} />
                            <Bar dataKey="revenue" fill="var(--primary)" radius={[4, 4, 0, 0]} name="Revenue (₹)" />
                            <Bar dataKey="orders" fill="#38bdf8" radius={[4, 4, 0, 0]} name="Orders" />
                        </BarChart>
                    </ResponsiveContainer>
                </div>

                <div className="glass-card" style={{ padding: '20px' }}>
                    <h4 style={{ marginBottom: '20px', display: 'flex', alignItems: 'center', gap: '8px', opacity: 0.8 }}>
                        <BrainCircuit size={18} className="text-primary" />
                        Demand Projection (Trend)
                    </h4>
                    <ResponsiveContainer width="100%" height={280}>
                        <LineChart data={forecast?.forecast || []}>
                            <CartesianGrid strokeDasharray="3 3" stroke="var(--surface-border)" vertical={false} />
                            <XAxis dataKey="date" stroke="var(--text-muted)" fontSize={12} tickFormatter={(v) => v.split('-').slice(1).join('/')} />
                            <YAxis stroke="var(--text-muted)" fontSize={12} />
                            <Tooltip contentStyle={{ background: 'var(--surface)', border: '1px solid var(--surface-border)', borderRadius: '8px' }} itemStyle={{ color: 'var(--text)' }} />
                            <Line type="monotone" dataKey="predicted_orders" stroke="var(--primary)" strokeWidth={3} dot={{ fill: 'var(--primary)', r: 6 }} name="Predicted Orders" />
                        </LineChart>
                    </ResponsiveContainer>
                </div>
            </div>
        </>
    );
};

// ── TAB 2: Preparation Planning ──────────────────────────────────
const PreparationTab: React.FC<{ forecastDate: string; setForecastDate: (d: string) => void }> = ({ forecastDate, setForecastDate }) => {
    const [data, setData] = useState<any>(null);
    const [loading, setLoading] = useState(false);
    const [activeSlot, setActiveSlot] = useState<string>('LN');

    const load = async (d: string) => {
        setLoading(true);
        try {
            const result = await getDemandForecast(d);
            setData(result);
        } catch (e) {
            console.error(e);
        } finally {
            setLoading(false);
        }
    };

    useEffect(() => { load(forecastDate); }, [forecastDate]);

    const slotColors: Record<string, string> = {
        BK: '#f59e0b', LN: '#ef4444', SN: '#8b5cf6', DN: '#06b6d4'
    };

    const currentSlot = data?.slots?.find((s: any) => s.slot_key === activeSlot);

    return (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '20px' }}>
            {/* Header controls */}
            <div className="glass-card" style={{ padding: '16px 20px', display: 'flex', alignItems: 'center', gap: '16px', flexWrap: 'wrap' }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                    <CloudSun size={18} style={{ color: 'var(--primary)' }} />
                    <span style={{ fontWeight: 700 }}>Forecasting for:</span>
                </div>
                <input
                    type="date"
                    value={forecastDate}
                    onChange={e => setForecastDate(e.target.value)}
                    style={{ background: 'var(--surface-alt)', border: '1px solid var(--surface-border)', borderRadius: '8px', padding: '5px 10px', color: 'var(--text)', fontSize: '0.9rem' }}
                />
                {data?.weather && <WeatherBadge weather={data.weather} />}
                {loading && <div className="loader tiny" />}
                <div style={{ marginLeft: 'auto', background: 'var(--info-soft)', color: 'var(--info)', padding: '6px 14px', borderRadius: '20px', fontSize: '0.85rem', fontWeight: 600 }}>
                    <BrainCircuit size={14} style={{ display: 'inline', marginRight: '6px', verticalAlign: 'middle' }} />
                    Total predicted: {data?.total_predicted_orders?.toLocaleString() || '…'} units
                </div>
            </div>

            {/* Slot tabs */}
            <div style={{ display: 'flex', gap: '10px' }}>
                {(data?.slots || []).map((slot: any) => (
                    <button
                        key={slot.slot_key}
                        onClick={() => setActiveSlot(slot.slot_key)}
                        style={{
                            flex: 1, padding: '10px', borderRadius: '10px', border: 'none', cursor: 'pointer',
                            background: activeSlot === slot.slot_key
                                ? slotColors[slot.slot_key] || 'var(--primary)'
                                : 'var(--surface-alt)',
                            color: activeSlot === slot.slot_key ? 'white' : 'var(--text-muted)', fontWeight: 700, fontSize: '0.85rem',
                            transition: 'all 0.2s',
                        }}
                    >
                        {slot.slot_label}<br />
                        <span style={{ fontWeight: 400, fontSize: '0.75rem', opacity: 0.85 }}>{slot.slot_time}</span>
                    </button>
                ))}
            </div>

            {/* Items table */}
            {currentSlot && (
                <div className="glass-card" style={{ padding: '20px' }}>
                    <h4 style={{ margin: '0 0 16px' }}>
                        {currentSlot.slot_label} — Preparation Quantities
                        <span style={{ fontWeight: 400, fontSize: '0.8rem', opacity: 0.6, marginLeft: '10px' }}>{currentSlot.slot_time}</span>
                    </h4>
                    <div style={{ overflowX: 'auto' }}>
                        <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: '0.88rem' }}>
                            <thead>
                                <tr style={{ borderBottom: '1px solid var(--surface-border)' }}>
                                    {['Item', 'Category', 'Predicted', 'Buffer (+10%)', 'Prepare'].map(h => (
                                        <th key={h} style={{ padding: '10px 14px', textAlign: 'left', opacity: 0.6, fontWeight: 600, whiteSpace: 'nowrap' }}>{h}</th>
                                    ))}
                                </tr>
                            </thead>
                            <tbody>
                                {currentSlot.items.map((item: any, i: number) => (
                                    <tr
                                        key={item.item_id}
                                        style={{ borderBottom: '1px solid var(--surface-border)', background: i % 2 === 0 ? 'var(--surface-alt)' : 'transparent' }}
                                    >
                                        <td style={{ padding: '10px 14px', fontWeight: 600 }}>{item.item_name}</td>
                                        <td style={{ padding: '10px 14px' }}>
                                            <span style={{
                                                background: item.category === 'BEVERAGES' ? 'rgba(59,130,246,0.2)' : item.category === 'MAIN_COURSE' ? 'rgba(239,68,68,0.2)' : 'rgba(245,158,11,0.2)',
                                                padding: '2px 8px', borderRadius: '8px', fontSize: '0.75rem', fontWeight: 600
                                            }}>{item.category}</span>
                                        </td>
                                        <td style={{ padding: '10px 14px', textAlign: 'center' }}>{item.predicted_qty}</td>
                                        <td style={{ padding: '10px 14px', textAlign: 'center', color: 'var(--warning)', fontWeight: 600 }}>+{item.buffer_qty}</td>
                                        <td style={{ padding: '10px 14px', textAlign: 'center' }}>
                                            <span style={{ background: 'var(--info-soft)', color: 'var(--info)', padding: '3px 12px', borderRadius: '8px', fontWeight: 700, fontSize: '1rem' }}>
                                                {item.prepare_qty}
                                            </span>
                                        </td>
                                    </tr>
                                ))}
                            </tbody>
                        </table>
                    </div>
                </div>
            )}
        </div>
    );
};

// ── TAB 3: Accuracy Report ───────────────────────────────────────
const AccuracyTab: React.FC = () => {
    const [data, setData] = useState<any>(null);
    const [loading, setLoading] = useState(false);
    const [days, setDays] = useState(7);

    const load = async (d: number) => {
        setLoading(true);
        try {
            const result = await getAccuracyReport(d);
            setData(result);
        } catch (e) {
            console.error(e);
        } finally {
            setLoading(false);
        }
    };

    useEffect(() => { load(days); }, [days]);

    const chartData = (data?.items || []).slice(0, 10).map((item: any) => ({
        name: item.item_name.length > 14 ? item.item_name.slice(0, 14) + '…' : item.item_name,
        Predicted: item.predicted,
        Actual: item.actual,
        accuracy: item.accuracy_pct,
    }));

    const overallColor = (data?.overall_accuracy_pct || 0) >= 80 ? '#22c55e' : (data?.overall_accuracy_pct || 0) >= 60 ? '#f59e0b' : '#ef4444';

    return (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '20px' }}>
            <div className="glass-card" style={{ padding: '16px 20px', display: 'flex', alignItems: 'center', gap: '16px', flexWrap: 'wrap' }}>
                <Target size={18} style={{ color: 'var(--primary)' }} />
                <span style={{ fontWeight: 700 }}>Accuracy over last:</span>
                {[7, 14, 30].map(d => (
                    <button key={d} onClick={() => setDays(d)} style={{
                        padding: '5px 14px', borderRadius: '20px', border: 'none', cursor: 'pointer',
                        background: days === d ? 'var(--primary)' : 'var(--surface-alt)',
                        color: days === d ? 'white' : 'var(--text-muted)', fontWeight: 600, fontSize: '0.85rem'
                    }}>{d} days</button>
                ))}
                {loading && <div className="loader tiny" />}
                {data && (
                    <div style={{ marginLeft: 'auto', display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <span style={{ opacity: 0.7, fontSize: '0.9rem' }}>Overall Accuracy:</span>
                        <span style={{ color: overallColor, fontWeight: 900, fontSize: '1.4rem' }}>
                            {data.overall_accuracy_pct}%
                        </span>
                    </div>
                )}
            </div>

            {chartData.length > 0 && (
                <div className="glass-card" style={{ padding: '20px' }}>
                    <h4 style={{ margin: '0 0 16px', opacity: 0.8 }}>Predicted vs Actual Quantity (Top 10 Items)</h4>
                    <ResponsiveContainer width="100%" height={320}>
                        <BarChart data={chartData} layout="vertical" margin={{ left: 20, right: 30 }}>
                            <CartesianGrid strokeDasharray="3 3" stroke="var(--surface-border)" horizontal={false} />
                            <XAxis type="number" stroke="var(--text-muted)" fontSize={12} />
                            <YAxis type="category" dataKey="name" stroke="var(--text-muted)" fontSize={11} width={120} />
                            <Tooltip
                                contentStyle={{ background: 'var(--surface)', border: '1px solid var(--surface-border)', borderRadius: '8px' }}
                                itemStyle={{ color: 'var(--text)' }}
                                formatter={(val: any) => [val]}
                            />
                            <Bar dataKey="Predicted" fill="rgba(99,102,241,0.7)" radius={[0, 4, 4, 0]} />
                            <Bar dataKey="Actual" fill="rgba(34,197,94,0.7)" radius={[0, 4, 4, 0]} />
                        </BarChart>
                    </ResponsiveContainer>
                </div>
            )}

            {data?.items?.length > 0 && (
                <div className="glass-card" style={{ padding: '20px' }}>
                    <h4 style={{ margin: '0 0 16px', opacity: 0.8 }}>Item-wise Accuracy</h4>
                    <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(240px, 1fr))', gap: '12px' }}>
                        {data.items.map((item: any) => {
                            const acc = item.accuracy_pct;
                            const col = acc >= 85 ? '#22c55e' : acc >= 65 ? '#f59e0b' : '#ef4444';
                            return (
                                <div key={item.item_name} className="glass-card" style={{ padding: '14px', background: 'var(--surface-alt)' }}>
                                    <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: '8px' }}>
                                        <span style={{ fontWeight: 600, fontSize: '0.85rem' }}>{item.item_name}</span>
                                        <span style={{ color: col, fontWeight: 800 }}>{acc}%</span>
                                    </div>
                                    <div style={{ height: '4px', background: 'var(--surface-border)', borderRadius: '2px' }}>
                                        <div style={{ height: '100%', width: `${acc}%`, background: col, borderRadius: '2px', transition: 'width 0.5s' }} />
                                    </div>
                                    <div style={{ display: 'flex', justifyContent: 'space-between', marginTop: '6px', fontSize: '0.75rem', opacity: 0.6 }}>
                                        <span>Pred: {item.predicted}</span>
                                        <span>Actual: {item.actual}</span>
                                    </div>
                                </div>
                            );
                        })}
                    </div>
                </div>
            )}
        </div>
    );
};

// ── Main Component ────────────────────────────────────────────────
const AnalyticsDashboard: React.FC = () => {
    const [summary, setSummary] = useState<any>(null);
    const [forecast, setForecast] = useState<any>(null);
    const [loading, setLoading] = useState(true);
    const [activeTab, setActiveTab] = useState<ActiveTab>('overview');

    const today = new Date().toISOString().split('T')[0];
    const tomorrow = new Date(Date.now() + 86400000).toISOString().split('T')[0];
    const sevenDaysAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString().split('T')[0];

    const [startDate, setStartDate] = useState(sevenDaysAgo);
    const [endDate, setEndDate] = useState(today);
    const [forecastDate, setForecastDate] = useState(tomorrow);

    const fetchOverview = async () => {
        setLoading(true);
        try {
            const [sum, fc] = await Promise.all([
                getAnalyticsSummary(startDate, endDate),
                getForecasting(),
            ]);
            setSummary(sum);
            setForecast(fc);
        } catch (e) {
            console.error(e);
        } finally {
            setLoading(false);
        }
    };

    useEffect(() => { fetchOverview(); }, []);

    const tabs: { key: ActiveTab; label: string; icon: React.ReactNode }[] = [
        { key: 'overview', label: 'Overview', icon: <Activity size={16} /> },
        { key: 'preparation', label: 'Preparation Planning', icon: <ChefHat size={16} /> },
        { key: 'accuracy', label: 'Accuracy Report', icon: <Target size={16} /> },
    ];

    return (
        <div className="analytics-container animate-fade-in" style={{ padding: '20px', display: 'flex', flexDirection: 'column', gap: '20px' }}>
            {/* Header */}
            <header className="glass-card" style={{ padding: '20px', display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '16px' }}>
                <div>
                    <h2 style={{ margin: 0, color: 'var(--primary)', fontWeight: 900 }}>Analytics & AI Intelligence</h2>
                    <p style={{ margin: 0, fontSize: '0.9rem', opacity: 0.7 }}>ML-Powered Performance Insights</p>
                </div>

                {activeTab === 'overview' && (
                    <form onSubmit={(e) => { e.preventDefault(); fetchOverview(); }} style={{ display: 'flex', alignItems: 'center', gap: '12px', background: 'var(--surface-alt)', padding: '8px 15px', borderRadius: '12px', border: '1px solid var(--surface-border)' }}>
                        <span style={{ fontSize: '0.8rem', opacity: 0.6 }}>From</span>
                        <input type="date" value={startDate} onChange={e => setStartDate(e.target.value)} style={{ background: 'transparent', border: 'none', color: 'var(--text)', fontSize: '0.9rem', outline: 'none' }} />
                        <div style={{ width: '1px', height: '20px', background: 'var(--surface-border-strong)' }} />
                        <span style={{ fontSize: '0.8rem', opacity: 0.6 }}>To</span>
                        <input type="date" value={endDate} onChange={e => setEndDate(e.target.value)} style={{ background: 'transparent', border: 'none', color: 'var(--text)', fontSize: '0.9rem', outline: 'none' }} />
                        <button type="submit" style={{ background: 'var(--primary)', border: 'none', borderRadius: '8px', padding: '5px 10px', cursor: 'pointer', display: 'flex', alignItems: 'center', color: 'white' }} disabled={loading}>
                            {loading ? <div className="loader tiny" /> : <RefreshCw size={16} />}
                        </button>
                    </form>
                )}
            </header>

            {/* Tab bar */}
            <div style={{ display: 'flex', gap: '6px', background: 'var(--surface)', padding: '6px', borderRadius: '12px', border: '1px solid var(--surface-border)' }}>
                {tabs.map(t => (
                    <button
                        key={t.key}
                        onClick={() => setActiveTab(t.key)}
                        style={{
                            flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '7px',
                            padding: '9px 16px', borderRadius: '8px', border: 'none', cursor: 'pointer', fontWeight: 600, fontSize: '0.88rem',
                            background: activeTab === t.key ? 'var(--primary)' : 'transparent',
                            color: activeTab === t.key ? 'white' : 'var(--text-muted)',
                            transition: 'all 0.2s',
                        }}
                    >
                        {t.icon} {t.label}
                    </button>
                ))}
            </div>

            {/* Tab content */}
            {activeTab === 'overview' && (
                loading && !summary
                    ? <div className="glass-card" style={{ padding: '40px', textAlign: 'center' }}><div className="loader" /><p style={{ marginTop: '20px', opacity: 0.7 }}>Loading analytics…</p></div>
                    : <OverviewTab summary={summary} forecast={forecast} />
            )}
            {activeTab === 'preparation' && (
                <PreparationTab forecastDate={forecastDate} setForecastDate={setForecastDate} />
            )}
            {activeTab === 'accuracy' && <AccuracyTab />}
        </div>
    );
};

export default AnalyticsDashboard;
