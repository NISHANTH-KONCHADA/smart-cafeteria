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

import React, { useState } from 'react';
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

const EmptyActionCard: React.FC<{
    icon: React.ReactNode;
    title: string;
    description: string;
    buttonLabel: string;
    loading: boolean;
    error?: string | null;
    onAction: () => void;
}> = ({ icon, title, description, buttonLabel, loading, error, onAction }) => (
    <div
        className="glass-card"
        style={{
            padding: '48px 24px',
            display: 'flex',
            flexDirection: 'column',
            alignItems: 'center',
            justifyContent: 'center',
            textAlign: 'center',
            gap: '12px',
        }}
    >
        <div
            style={{
                width: '40px',
                height: '40px',
                borderRadius: '10px',
                border: '1px solid var(--surface-border)',
                background: 'var(--surface-alt)',
                color: 'var(--text-muted)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
            }}
        >
            {icon}
        </div>
        <div>
            <h4 style={{ margin: 0, fontSize: '0.98rem', fontWeight: 600, color: 'var(--text)' }}>{title}</h4>
            <p style={{ margin: '4px 0 0', fontSize: '0.84rem', color: 'var(--text-muted)' }}>{description}</p>
        </div>
        {error && (
            <p style={{ margin: 0, fontSize: '0.8rem', color: 'var(--error)' }}>{error}</p>
        )}
        <button
            type="button"
            className="btn btn-primary"
            onClick={onAction}
            disabled={loading}
            style={{ marginTop: '4px', padding: '0.5rem 1.1rem', fontSize: '0.82rem', borderRadius: '6px' }}
        >
            {loading ? <div className="loader tiny" /> : null}
            <span>{loading ? 'Loading…' : buttonLabel}</span>
        </button>
    </div>
);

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
            <div className="stats-grid" style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))', gap: '16px', marginBottom: '16px' }}>
                {[
                    { icon: <ShoppingBag size={15} strokeWidth={1.65} />, label: 'Orders in Range', value: summary?.total_orders || 0, prefix: '' },
                    { icon: <DollarSign size={15} strokeWidth={1.65} />, label: 'Total Revenue', value: summary?.total_revenue?.toFixed(0) || 0, prefix: '₹' },
                    { icon: <TrendingUp size={15} strokeWidth={1.65} />, label: 'Avg. Booking Value', value: avgOrderValue, prefix: '₹' },
                    { icon: <Activity size={15} strokeWidth={1.65} />, label: 'Daily Avg Orders', value: summary?.total_orders > 0 ? (summary.total_orders / 7).toFixed(1) : 0, prefix: '' },
                ].map((s, i) => (
                    <div key={i} className="glass-card" style={{ padding: '18px 20px', display: 'flex', flexDirection: 'column', gap: '8px' }}>
                        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', color: 'var(--text-muted)' }}>
                            <p style={{ margin: 0, fontSize: '0.8rem', fontWeight: 500 }}>{s.label}</p>
                            {s.icon}
                        </div>
                        <h3 style={{ margin: 0, fontSize: '1.75rem', fontWeight: 700, letterSpacing: '-0.03em', color: 'var(--text)' }}>{s.prefix}{s.value}</h3>
                    </div>
                ))}
            </div>

            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(min(100%, 340px), 1fr))', gap: '20px' }}>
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
const PreparationTab: React.FC<{
    forecastDate: string;
    setForecastDate: (d: string) => void;
    data: any;
    loading: boolean;
    error: string | null;
    onFetch: () => void;
}> = ({ forecastDate, setForecastDate, data, loading, error, onFetch }) => {
    const [activeSlot, setActiveSlot] = useState<string>('LN');

    const currentSlot = data?.slots?.find((s: any) => s.slot_key === activeSlot) || data?.slots?.[0];

    return (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
            {/* Header controls */}
            <div className="glass-card" style={{ padding: '14px 18px', display: 'flex', alignItems: 'center', gap: '12px', flexWrap: 'wrap' }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: '8px', color: 'var(--text-muted)', fontSize: '0.84rem', fontWeight: 500 }}>
                    <CloudSun size={16} strokeWidth={1.65} />
                    <span>Forecast date</span>
                </div>
                <input
                    type="date"
                    value={forecastDate}
                    onChange={e => setForecastDate(e.target.value)}
                    style={{ background: 'var(--surface)', border: '1px solid var(--surface-border)', borderRadius: '6px', padding: '5px 10px', color: 'var(--text)', fontSize: '0.84rem' }}
                />
                <button
                    type="button"
                    className="btn btn-primary"
                    onClick={onFetch}
                    disabled={loading}
                    style={{ padding: '0.45rem 0.95rem', fontSize: '0.82rem', borderRadius: '6px' }}
                >
                    {loading ? <div className="loader tiny" /> : <RefreshCw size={13} />}
                    <span>{data ? 'Refresh' : 'Get Planning'}</span>
                </button>
                {data?.weather && <WeatherBadge weather={data.weather} />}
                {data && (
                    <div style={{ marginLeft: 'auto', background: 'var(--surface-alt)', border: '1px solid var(--surface-border)', color: 'var(--text)', padding: '5px 12px', borderRadius: '99px', fontSize: '0.8rem', fontWeight: 500 }}>
                        <BrainCircuit size={13} style={{ display: 'inline', marginRight: '6px', verticalAlign: 'middle', color: 'var(--text-muted)' }} />
                        Total predicted: {data.total_predicted_orders?.toLocaleString() || '0'} units
                    </div>
                )}
            </div>

            {!data ? (
                <EmptyActionCard
                    icon={<ChefHat size={20} strokeWidth={1.6} />}
                    title="Preparation planning"
                    description="Fetch per-slot item quantity forecasts with weather context for the selected date."
                    buttonLabel="Get Planning"
                    loading={loading}
                    error={error}
                    onAction={onFetch}
                />
            ) : (
                <>
                    {/* Slot tabs */}
                    <div style={{ display: 'flex', gap: '8px', flexWrap: 'wrap' }}>
                        {(data.slots || []).map((slot: any) => {
                            const active = currentSlot?.slot_key === slot.slot_key;
                            return (
                                <button
                                    key={slot.slot_key}
                                    onClick={() => setActiveSlot(slot.slot_key)}
                                    style={{
                                        flex: 1, minWidth: '130px', padding: '10px 12px', borderRadius: '8px',
                                        border: `1px solid ${active ? 'var(--text)' : 'var(--surface-border)'}`,
                                        cursor: 'pointer',
                                        background: active ? 'var(--text)' : 'var(--surface)',
                                        color: active ? '#fff' : 'var(--text-muted)',
                                        fontWeight: 600, fontSize: '0.82rem',
                                        transition: 'all 0.15s',
                                    }}
                                >
                                    {slot.slot_label}<br />
                                    <span style={{ fontWeight: 400, fontSize: '0.73rem', opacity: 0.8 }}>{slot.slot_time}</span>
                                </button>
                            );
                        })}
                    </div>

                    {/* Items table */}
                    {currentSlot && (
                        <div className="glass-card" style={{ padding: '20px' }}>
                            <h4 style={{ margin: '0 0 14px', fontSize: '0.95rem', fontWeight: 600 }}>
                                {currentSlot.slot_label} — Preparation Quantities
                                <span style={{ fontWeight: 400, fontSize: '0.8rem', color: 'var(--text-muted)', marginLeft: '10px' }}>{currentSlot.slot_time}</span>
                            </h4>
                            <div style={{ overflowX: 'auto' }}>
                                <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: '0.86rem' }}>
                                    <thead>
                                        <tr style={{ borderBottom: '1px solid var(--surface-border)' }}>
                                            {['Item', 'Category', 'Predicted', 'Buffer (+10%)', 'Prepare'].map(h => (
                                                <th key={h} style={{ padding: '9px 12px', textAlign: h === 'Item' || h === 'Category' ? 'left' : 'center', color: 'var(--text-muted)', fontWeight: 500, fontSize: '0.78rem', whiteSpace: 'nowrap' }}>{h}</th>
                                            ))}
                                        </tr>
                                    </thead>
                                    <tbody>
                                        {currentSlot.items.map((item: any) => (
                                            <tr key={item.item_id} style={{ borderBottom: '1px solid var(--surface-border)' }}>
                                                <td style={{ padding: '10px 12px', fontWeight: 500 }}>{item.item_name}</td>
                                                <td style={{ padding: '10px 12px' }}>
                                                    <span style={{
                                                        background: 'var(--surface-alt)',
                                                        border: '1px solid var(--surface-border)',
                                                        color: 'var(--text-muted)',
                                                        padding: '2px 8px', borderRadius: '99px', fontSize: '0.72rem', fontWeight: 500
                                                    }}>{item.category}</span>
                                                </td>
                                                <td style={{ padding: '10px 12px', textAlign: 'center' }}>{item.predicted_qty}</td>
                                                <td style={{ padding: '10px 12px', textAlign: 'center', color: 'var(--warning)', fontWeight: 500 }}>+{item.buffer_qty}</td>
                                                <td style={{ padding: '10px 12px', textAlign: 'center', fontWeight: 700, color: 'var(--text)' }}>
                                                    {item.prepare_qty}
                                                </td>
                                            </tr>
                                        ))}
                                    </tbody>
                                </table>
                            </div>
                        </div>
                    )}
                </>
            )}
        </div>
    );
};

// ── TAB 3: Accuracy Report ───────────────────────────────────────
const AccuracyTab: React.FC<{
    days: number;
    setDays: (d: number) => void;
    data: any;
    loading: boolean;
    error: string | null;
    onFetch: () => void;
}> = ({ days, setDays, data, loading, error, onFetch }) => {
    const chartData = (data?.items || []).slice(0, 10).map((item: any) => ({
        name: item.item_name.length > 14 ? item.item_name.slice(0, 14) + '…' : item.item_name,
        Predicted: item.predicted,
        Actual: item.actual,
        accuracy: item.accuracy_pct,
    }));

    const overallColor = (data?.overall_accuracy_pct || 0) >= 80 ? '#15803d' : (data?.overall_accuracy_pct || 0) >= 60 ? '#b45309' : '#b91c1c';

    return (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
            <div className="glass-card" style={{ padding: '14px 18px', display: 'flex', alignItems: 'center', gap: '10px', flexWrap: 'wrap' }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: '8px', color: 'var(--text-muted)', fontSize: '0.84rem', fontWeight: 500, marginRight: '4px' }}>
                    <Target size={16} strokeWidth={1.65} />
                    <span>Window</span>
                </div>
                {[7, 14, 30].map(d => (
                    <button key={d} onClick={() => setDays(d)} style={{
                        padding: '5px 12px', borderRadius: '6px', cursor: 'pointer',
                        border: `1px solid ${days === d ? 'var(--text)' : 'var(--surface-border)'}`,
                        background: days === d ? 'var(--text)' : 'var(--surface)',
                        color: days === d ? '#fff' : 'var(--text-muted)', fontWeight: 500, fontSize: '0.8rem'
                    }}>{d} days</button>
                ))}
                <button
                    type="button"
                    className="btn btn-primary"
                    onClick={onFetch}
                    disabled={loading}
                    style={{ padding: '0.45rem 0.95rem', fontSize: '0.82rem', borderRadius: '6px', marginLeft: '4px' }}
                >
                    {loading ? <div className="loader tiny" /> : <RefreshCw size={13} />}
                    <span>{data ? 'Refresh' : 'Get Report'}</span>
                </button>
                {data && (
                    <div style={{ marginLeft: 'auto', display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <span style={{ color: 'var(--text-muted)', fontSize: '0.82rem' }}>Overall accuracy</span>
                        <span style={{ color: overallColor, fontWeight: 700, fontSize: '1.25rem', letterSpacing: '-0.02em' }}>
                            {data.overall_accuracy_pct}%
                        </span>
                    </div>
                )}
            </div>

            {!data ? (
                <EmptyActionCard
                    icon={<Target size={20} strokeWidth={1.6} />}
                    title="Accuracy report"
                    description="Compare predicted vs actual order quantities for the selected lookback window."
                    buttonLabel="Get Report"
                    loading={loading}
                    error={error}
                    onAction={onFetch}
                />
            ) : (
                <>
                    {chartData.length > 0 && (
                        <div className="glass-card" style={{ padding: '20px' }}>
                            <h4 style={{ margin: '0 0 16px', fontSize: '0.95rem', fontWeight: 600 }}>Predicted vs Actual Quantity (Top 10 Items)</h4>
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
                                    <Bar dataKey="Predicted" fill="#111111" radius={[0, 4, 4, 0]} />
                                    <Bar dataKey="Actual" fill="#16a34a" radius={[0, 4, 4, 0]} />
                                </BarChart>
                            </ResponsiveContainer>
                        </div>
                    )}

                    {data.items?.length > 0 && (
                        <div className="glass-card" style={{ padding: '20px' }}>
                            <h4 style={{ margin: '0 0 16px', fontSize: '0.95rem', fontWeight: 600 }}>Item-wise Accuracy</h4>
                            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(240px, 1fr))', gap: '12px' }}>
                                {data.items.map((item: any) => {
                                    const acc = item.accuracy_pct;
                                    const col = acc >= 85 ? '#15803d' : acc >= 65 ? '#b45309' : '#b91c1c';
                                    return (
                                        <div key={item.item_name} style={{ padding: '14px', border: '1px solid var(--surface-border)', borderRadius: '8px' }}>
                                            <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: '8px' }}>
                                                <span style={{ fontWeight: 500, fontSize: '0.84rem' }}>{item.item_name}</span>
                                                <span style={{ color: col, fontWeight: 600, fontSize: '0.84rem' }}>{acc}%</span>
                                            </div>
                                            <div style={{ height: '3px', background: 'var(--surface-border)', borderRadius: '2px' }}>
                                                <div style={{ height: '100%', width: `${acc}%`, background: col, borderRadius: '2px', transition: 'width 0.4s' }} />
                                            </div>
                                            <div style={{ display: 'flex', justifyContent: 'space-between', marginTop: '6px', fontSize: '0.74rem', color: 'var(--text-muted)' }}>
                                                <span>Pred: {item.predicted}</span>
                                                <span>Actual: {item.actual}</span>
                                            </div>
                                        </div>
                                    );
                                })}
                            </div>
                        </div>
                    )}
                </>
            )}
        </div>
    );
};

// ── Main Component ────────────────────────────────────────────────
const AnalyticsDashboard: React.FC = () => {
    const [activeTab, setActiveTab] = useState<ActiveTab>('overview');

    const today = new Date().toISOString().split('T')[0];
    const tomorrow = new Date(Date.now() + 86400000).toISOString().split('T')[0];
    const sevenDaysAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString().split('T')[0];

    // Overview state
    const [startDate, setStartDate] = useState(sevenDaysAgo);
    const [endDate, setEndDate] = useState(today);
    const [summary, setSummary] = useState<any>(null);
    const [forecast, setForecast] = useState<any>(null);
    const [overviewLoading, setOverviewLoading] = useState(false);
    const [overviewError, setOverviewError] = useState<string | null>(null);

    // Preparation Planning state
    const [forecastDate, setForecastDate] = useState(tomorrow);
    const [prepData, setPrepData] = useState<any>(null);
    const [prepLoading, setPrepLoading] = useState(false);
    const [prepError, setPrepError] = useState<string | null>(null);

    // Accuracy Report state
    const [reportDays, setReportDays] = useState(7);
    const [accuracyData, setAccuracyData] = useState<any>(null);
    const [accuracyLoading, setAccuracyLoading] = useState(false);
    const [accuracyError, setAccuracyError] = useState<string | null>(null);

    const fetchOverview = async () => {
        setOverviewLoading(true);
        setOverviewError(null);
        try {
            const [sum, fc] = await Promise.all([
                getAnalyticsSummary(startDate, endDate),
                getForecasting(),
            ]);
            setSummary(sum);
            setForecast(fc);
        } catch (e: any) {
            console.error(e);
            setOverviewError(e?.response?.data?.detail || 'Failed to load analytics.');
        } finally {
            setOverviewLoading(false);
        }
    };

    const fetchPlanning = async () => {
        setPrepLoading(true);
        setPrepError(null);
        try {
            const result = await getDemandForecast(forecastDate);
            setPrepData(result);
        } catch (e: any) {
            console.error(e);
            setPrepError(e?.response?.data?.detail || 'Failed to load preparation forecast.');
        } finally {
            setPrepLoading(false);
        }
    };

    const fetchAccuracy = async () => {
        setAccuracyLoading(true);
        setAccuracyError(null);
        try {
            const result = await getAccuracyReport(reportDays);
            setAccuracyData(result);
        } catch (e: any) {
            console.error(e);
            setAccuracyError(e?.response?.data?.detail || 'Failed to load accuracy report.');
        } finally {
            setAccuracyLoading(false);
        }
    };

    const tabs: { key: ActiveTab; label: string; icon: React.ReactNode }[] = [
        { key: 'overview', label: 'Overview', icon: <Activity size={15} strokeWidth={1.7} /> },
        { key: 'preparation', label: 'Preparation Planning', icon: <ChefHat size={15} strokeWidth={1.7} /> },
        { key: 'accuracy', label: 'Accuracy Report', icon: <Target size={15} strokeWidth={1.7} /> },
    ];

    return (
        <div className="analytics-container animate-fade-in" style={{ display: 'flex', flexDirection: 'column', gap: '18px' }}>
            {/* Header */}
            <div className="queue-header" style={{ marginBottom: 0 }}>
                <h2>Analytics</h2>
                <p>On-demand revenue analytics, preparation planning, and forecast accuracy</p>
            </div>

            {/* Minimal underline tab bar */}
            <div className="analytics-tabs" style={{ display: 'flex', gap: '4px', borderBottom: '1px solid var(--surface-border)', overflowX: 'auto' }}>
                {tabs.map(t => {
                    const active = activeTab === t.key;
                    return (
                        <button
                            key={t.key}
                            onClick={() => setActiveTab(t.key)}
                            style={{
                                display: 'inline-flex', alignItems: 'center', gap: '7px',
                                padding: '9px 14px', border: 'none', background: 'transparent', cursor: 'pointer',
                                fontWeight: active ? 600 : 450, fontSize: '0.86rem',
                                color: active ? 'var(--text)' : 'var(--text-muted)',
                                borderBottom: active ? '2px solid var(--text)' : '2px solid transparent',
                                marginBottom: '-1px',
                                whiteSpace: 'nowrap',
                                flexShrink: 0,
                                transition: 'color 0.12s, border-color 0.12s',
                            }}
                        >
                            {t.icon} {t.label}
                        </button>
                    );
                })}
            </div>

            {/* Tab content */}
            {activeTab === 'overview' && (
                <div style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
                    <form
                        onSubmit={(e) => { e.preventDefault(); fetchOverview(); }}
                        className="glass-card"
                        style={{ padding: '14px 18px', display: 'flex', alignItems: 'center', gap: '12px', flexWrap: 'wrap' }}
                    >
                        <span style={{ fontSize: '0.8rem', color: 'var(--text-muted)' }}>From</span>
                        <input
                            type="date"
                            value={startDate}
                            onChange={e => setStartDate(e.target.value)}
                            style={{ background: 'var(--surface)', border: '1px solid var(--surface-border)', borderRadius: '6px', padding: '5px 10px', color: 'var(--text)', fontSize: '0.84rem' }}
                        />
                        <span style={{ fontSize: '0.8rem', color: 'var(--text-muted)' }}>To</span>
                        <input
                            type="date"
                            value={endDate}
                            onChange={e => setEndDate(e.target.value)}
                            style={{ background: 'var(--surface)', border: '1px solid var(--surface-border)', borderRadius: '6px', padding: '5px 10px', color: 'var(--text)', fontSize: '0.84rem' }}
                        />
                        <button
                            type="submit"
                            className="btn btn-primary"
                            disabled={overviewLoading}
                            style={{ padding: '0.45rem 0.95rem', fontSize: '0.82rem', borderRadius: '6px' }}
                        >
                            {overviewLoading ? <div className="loader tiny" /> : <RefreshCw size={13} />}
                            <span>{summary ? 'Refresh' : 'Get Analytics'}</span>
                        </button>
                    </form>

                    {!summary ? (
                        <EmptyActionCard
                            icon={<Activity size={20} strokeWidth={1.6} />}
                            title="Overview analytics"
                            description="Load revenue, order stats, and demand projection for the selected date range."
                            buttonLabel="Get Analytics"
                            loading={overviewLoading}
                            error={overviewError}
                            onAction={fetchOverview}
                        />
                    ) : (
                        <OverviewTab summary={summary} forecast={forecast} />
                    )}
                </div>
            )}

            {activeTab === 'preparation' && (
                <PreparationTab
                    forecastDate={forecastDate}
                    setForecastDate={setForecastDate}
                    data={prepData}
                    loading={prepLoading}
                    error={prepError}
                    onFetch={fetchPlanning}
                />
            )}

            {activeTab === 'accuracy' && (
                <AccuracyTab
                    days={reportDays}
                    setDays={setReportDays}
                    data={accuracyData}
                    loading={accuracyLoading}
                    error={accuracyError}
                    onFetch={fetchAccuracy}
                />
            )}
        </div>
    );
};

export default AnalyticsDashboard;
